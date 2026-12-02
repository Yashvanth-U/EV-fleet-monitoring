import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/charging_station.dart';
import '../models/ev_sensor_data.dart';
import '../models/vehicle_model.dart';
import '../services/charging_station_service.dart';
import '../services/ev_data_service.dart';
import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';
import 'vehicle_details_screen.dart';

// ============================================================
// GPS VALIDATION
// ============================================================

bool _hasValidEv01Gps(EvSensorData? data) {
  if (data == null ||
      data.vehicleId != 'EV-01' ||
      !data.documentExists ||
      !data.latitudeValid ||
      !data.longitudeValid) {
    return false;
  }

  final latitude = data.latitude;
  final longitude = data.longitude;

  return latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180 &&
      latitude != 0 &&
      longitude != 0;
}

// ============================================================
// TRACKING SCREEN
// ============================================================

class TrackingScreen extends StatefulWidget {
  static const String routeName = '/tracking';

  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final EvDataService _evDataService = EvDataService();

  final ChargingStationService _chargingStationService =
      ChargingStationService();

  late final Stream<EvSensorData> _sensorStream;

  final TextEditingController _searchController = TextEditingController();

  final List<VehicleModel> vehicles = const [
    VehicleModel(
      id: 'EV-01',
      status: 'Active',
      batteryPercentage: 82,
      temperature: 31,
      load: 4.2,
      locationStatus: 'Bengaluru',
    ),
    VehicleModel(
      id: 'EV-02',
      status: 'Charging',
      batteryPercentage: 36,
      temperature: 29,
      load: 0.0,
      locationStatus: 'Charging Station',
    ),
    VehicleModel(
      id: 'EV-03',
      status: 'Warning',
      batteryPercentage: 18,
      temperature: 42,
      load: 9.6,
      locationStatus: 'Chikkaballapur',
    ),
    VehicleModel(
      id: 'EV-04',
      status: 'Active',
      batteryPercentage: 74,
      temperature: 30,
      load: 6.8,
      locationStatus: 'Devanahalli',
    ),
  ];

  VehicleModel? selectedVehicle;

  List<ChargingStation> chargingStations = [];

  bool isLoadingChargingStations = false;

  // Prevent outdated requests from replacing newer results.
  int _stationRequestGeneration = 0;

  // Last location searched for EV-01.
  double? _lastStationSearchLatitude;
  double? _lastStationSearchLongitude;

  // Prevent duplicate searches during widget rebuilds.
  bool _stationSearchQueued = false;

  bool get _isEvUser => SessionService.instance.isUser;

  List<VehicleModel> get _accessibleVehicles {
    if (!_isEvUser) {
      return vehicles;
    }

    final assignedId = SessionService.instance.assignedVehicleId;

    final result = vehicles
        .where((vehicle) => vehicle.id == assignedId)
        .toList();

    if (result.isNotEmpty) {
      return result;
    }

    return [vehicles.first];
  }

  @override
  void initState() {
    super.initState();

    _sensorStream = _evDataService.getSensorStream();

    selectedVehicle = _accessibleVehicles.first;
    _searchController.text = selectedVehicle!.id;

    // EV-01 waits for real GPS data.
    // Other vehicles use their configured demo coordinates.
    if (selectedVehicle!.id != 'EV-01') {
      _loadChargingStationsForVehicle(selectedVehicle!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // STATIC VEHICLE LOCATION
  // ============================================================

  double _staticLatitude(String id) {
    switch (id) {
      case 'EV-01':
        return 12.9716;
      case 'EV-02':
        return 12.9352;
      case 'EV-03':
        return 13.4355;
      case 'EV-04':
        return 13.2477;
      default:
        return 12.9716;
    }
  }

  double _staticLongitude(String id) {
    switch (id) {
      case 'EV-01':
        return 77.5946;
      case 'EV-02':
        return 77.6245;
      case 'EV-03':
        return 77.7315;
      case 'EV-04':
        return 77.7139;
      default:
        return 77.5946;
    }
  }

  double _staticSpeed(String id) {
    switch (id) {
      case 'EV-01':
        return 42;
      case 'EV-02':
        return 0;
      case 'EV-03':
        return 35;
      case 'EV-04':
        return 46;
      default:
        return 0;
    }
  }

  double _physicalLoad(double rawLoad) {
    if (rawLoad.abs() > 10) return 0;

    return rawLoad.abs().clamp(0.0, 10.0).toDouble();
  }

  // ============================================================
  // LIVE GPS CHARGING STATION SEARCH
  // ============================================================

  void _scheduleLiveGpsStationSearch(
    VehicleModel vehicle,
    EvSensorData? liveData,
  ) {
    if (vehicle.id != 'EV-01' || !_hasValidEv01Gps(liveData)) {
      return;
    }

    final currentLatitude = liveData!.latitude;
    final currentLongitude = liveData.longitude;

    final previousLatitude = _lastStationSearchLatitude;
    final previousLongitude = _lastStationSearchLongitude;

    final movedEnough = previousLatitude == null || previousLongitude == null
        ? true
        : const Distance().as(
                LengthUnit.Kilometer,
                LatLng(previousLatitude, previousLongitude),
                LatLng(currentLatitude, currentLongitude),
              ) >=
              5.0;

    if (!movedEnough || _stationSearchQueued) {
      return;
    }

    _stationSearchQueued = true;

    // Store the location before scheduling to prevent duplicate searches.
    _lastStationSearchLatitude = currentLatitude;
    _lastStationSearchLongitude = currentLongitude;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _stationSearchQueued = false;

      if (!mounted || selectedVehicle?.id != vehicle.id) {
        return;
      }

      _loadChargingStationsForVehicle(
        vehicle,
        latitude: currentLatitude,
        longitude: currentLongitude,
      );
    });
  }

  // ============================================================
  // CHARGING STATIONS
  // ============================================================

  Future<void> _loadChargingStationsForVehicle(
    VehicleModel vehicle, {
    double? latitude,
    double? longitude,
  }) async {
    final searchLatitude = latitude ?? _staticLatitude(vehicle.id);
    final searchLongitude = longitude ?? _staticLongitude(vehicle.id);

    if (!mounted) return;

    final requestGeneration = ++_stationRequestGeneration;

    setState(() {
      // Keep existing station markers visible during refresh.
      isLoadingChargingStations = true;
    });

    try {
      final stations = await _chargingStationService
          .getNearbyStations(
            latitude: searchLatitude,
            longitude: searchLongitude,
            radiusMeters: 25000,
          )
          .timeout(const Duration(seconds: 40));

      if (!mounted ||
          selectedVehicle?.id != vehicle.id ||
          requestGeneration != _stationRequestGeneration) {
        return;
      }

      setState(() {
        // Never erase saved markers just because a refresh returned empty.
        if (stations.isNotEmpty) {
          chargingStations = stations;
        }

        isLoadingChargingStations = false;
      });

      debugPrint(
        'Charging station search for ${vehicle.id}: '
        '${stations.length} new results',
      );

      debugPrint(
        'Search coordinates: '
        '$searchLatitude, $searchLongitude',
      );

      debugPrint(
        'Charging station markers currently displayed: '
        '${chargingStations.length}',
      );

      if (stations.isEmpty && chargingStations.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No charging stations found. Check the API and internet connection.',
            ),
          ),
        );
      }
    } on TimeoutException catch (e) {
      if (!mounted ||
          selectedVehicle?.id != vehicle.id ||
          requestGeneration != _stationRequestGeneration) {
        return;
      }

      setState(() {
        isLoadingChargingStations = false;
      });

      debugPrint('Charging station request timed out: $e');
    } catch (e) {
      if (!mounted ||
          selectedVehicle?.id != vehicle.id ||
          requestGeneration != _stationRequestGeneration) {
        return;
      }

      setState(() {
        isLoadingChargingStations = false;
      });

      debugPrint('Charging station error: $e');
    }
  }

  // ============================================================
  // VEHICLE SELECTION
  // ============================================================

  void _selectVehicle(VehicleModel vehicle) {
    if (_isEvUser) {
      final assignedId = SessionService.instance.assignedVehicleId;

      if (vehicle.id != assignedId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You can access only your assigned vehicle.'),
          ),
        );

        return;
      }
    }

    if (selectedVehicle?.id == vehicle.id) {
      return;
    }

    // Invalidate outstanding requests for the previous selection.
    _stationRequestGeneration++;

    setState(() {
      selectedVehicle = vehicle;
      chargingStations = [];
      isLoadingChargingStations = false;
      _searchController.text = vehicle.id;
    });

    if (vehicle.id == 'EV-01') {
      // Wait for the current live GPS coordinates.
      _lastStationSearchLatitude = null;
      _lastStationSearchLongitude = null;
      _stationSearchQueued = false;
    } else {
      _loadChargingStationsForVehicle(vehicle);
    }
  }

  void _searchVehicle() {
    if (_isEvUser) {
      return;
    }

    final query = _searchController.text.trim().toUpperCase();

    if (query.isEmpty) {
      return;
    }

    for (final vehicle in _accessibleVehicles) {
      if (vehicle.id.toUpperCase() == query) {
        _selectVehicle(vehicle);
        return;
      }
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Vehicle not found')));
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EvSensorData>(
      stream: _sensorStream,
      builder: (context, snapshot) {
        final availableVehicles = _accessibleVehicles;

        final vehicle = _isEvUser
            ? availableVehicles.first
            : selectedVehicle ?? availableVehicles.first;

        final liveData = snapshot.data;
        final isEv01 = vehicle.id == 'EV-01';

        final useLiveData = isEv01 && liveData?.documentExists == true;

        final batteryPercentage = isEv01
            ? (liveData?.batteryPercentageValid == true
                  ? liveData!.batteryPercentage
                  : 0.0)
            : vehicle.batteryPercentage.toDouble();

        final temperature = isEv01
            ? (liveData?.temperatureValid == true ? liveData!.temperature : 0.0)
            : vehicle.temperature;

        final load = isEv01
            ? (liveData?.loadValid == true
                  ? _physicalLoad(liveData!.load)
                  : 0.0)
            : vehicle.load;

        final speed = isEv01
            ? (liveData?.speedValid == true ? liveData!.speed : 0.0)
            : _staticSpeed(vehicle.id);

        final latitude = isEv01
            ? (liveData?.latitudeValid == true ? liveData!.latitude : 0.0)
            : _staticLatitude(vehicle.id);

        final longitude = isEv01
            ? (liveData?.longitudeValid == true ? liveData!.longitude : 0.0)
            : _staticLongitude(vehicle.id);

        // Queue a search using EV-01's live GPS location.
        // A new search occurs initially and after movement of at least 5 km.
        _scheduleLiveGpsStationSearch(vehicle, liveData);

        return AppNavigationShell(
          selectedIndex: 2,
          title: _isEvUser ? 'My EV Location' : 'Live Tracking',
          subtitle: _isEvUser
              ? 'Track your vehicle and nearby charging stations'
              : 'Monitor EV movement, GPS location and nearby charging stations',
          onNavigationSelected: (_) {},
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _TrackingHeader(
                  selectedVehicle: vehicle,
                  live: useLiveData,
                  battery: batteryPercentage,
                  temperature: temperature,
                  load: load,
                ),

                const SizedBox(height: 12),

                if (_isEvUser)
                  _AssignedVehicleCard(vehicleId: vehicle.id)
                else
                  _VehicleSelector(
                    vehicles: availableVehicles,
                    selectedVehicle: vehicle,
                    searchController: _searchController,
                    onSearch: _searchVehicle,
                    onVehicleSelected: _selectVehicle,
                  ),

                const SizedBox(height: 14),

                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 950;

                      final map = _MapPanel(
                        vehicles: availableVehicles,
                        selectedVehicle: vehicle,
                        liveData: liveData,
                        batteryPercentage: batteryPercentage,
                        chargingStations: chargingStations,
                        isLoadingChargingStations: isLoadingChargingStations,
                        onVehicleSelected: _selectVehicle,
                      );

                      final details = _VehicleDetailsPanel(
                        vehicle: vehicle,
                        batteryPercentage: batteryPercentage,
                        temperature: temperature,
                        load: load,
                        speed: speed,
                        latitude: latitude,
                        longitude: longitude,
                        liveConnected: useLiveData,
                      );

                      if (isWide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 3, child: map),
                            const SizedBox(width: 14),
                            Expanded(flex: 1, child: details),
                          ],
                        );
                      }

                      return ListView(
                        children: [
                          SizedBox(height: 460, child: map),
                          const SizedBox(height: 14),
                          details,
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// TRACKING HEADER
// ============================================================

class _TrackingHeader extends StatelessWidget {
  const _TrackingHeader({
    required this.selectedVehicle,
    required this.live,
    required this.battery,
    required this.temperature,
    required this.load,
  });

  final VehicleModel selectedVehicle;
  final bool live;
  final double battery;
  final double temperature;
  final double load;

  @override
  Widget build(BuildContext context) {
    final warning = battery < 25 || temperature >= 40 || load >= 9;

    final statusColor = warning
        ? const Color(0xFFEF4444)
        : const Color(0xFF22C55E);

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 750;

            final title = Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5EEAD4).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    color: Color(0xFF5EEAD4),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${selectedVehicle.id} Location Tracking',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 3),

                      const Text(
                        'GPS position, charging stations and vehicle status',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final badges = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TrackingBadge(
                  text: live ? 'LIVE' : 'DEMO',
                  icon: live ? Icons.sensors : Icons.science_outlined,
                  color: live
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF38BDF8),
                ),

                _TrackingBadge(
                  text: '${battery.toStringAsFixed(0)}% BATTERY',
                  icon: Icons.battery_5_bar,
                  color: battery < 25
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF22C55E),
                ),

                _TrackingBadge(
                  text: '${temperature.toStringAsFixed(0)}°C',
                  icon: Icons.thermostat,
                  color: temperature >= 40
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF38BDF8),
                ),

                _TrackingBadge(
                  text: '${load.toStringAsFixed(1)} KG',
                  icon: Icons.scale,
                  color: load >= 9
                      ? const Color(0xFFEF4444)
                      : load >= 7
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF22C55E),
                ),

                _TrackingBadge(
                  text: warning ? 'ATTENTION' : 'NORMAL',
                  icon: warning
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  color: statusColor,
                ),
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 12), badges],
              );
            }

            return Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 16),
                badges,
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// ASSIGNED VEHICLE CARD
// ============================================================

class _AssignedVehicleCard extends StatelessWidget {
  const _AssignedVehicleCard({required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF111C2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF14B8A6).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF14B8A6).withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.electric_car_rounded,
              color: Color(0xFF5EEAD4),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assigned Vehicle',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),

                const SizedBox(height: 3),

                Text(
                  vehicleId,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const _TrackingBadge(
            text: 'USER ACCESS',
            icon: Icons.lock_outline,
            color: Color(0xFF22C55E),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// VEHICLE SELECTOR
// ============================================================

class _VehicleSelector extends StatelessWidget {
  const _VehicleSelector({
    required this.vehicles,
    required this.selectedVehicle,
    required this.searchController,
    required this.onSearch,
    required this.onVehicleSelected,
  });

  final List<VehicleModel> vehicles;
  final VehicleModel selectedVehicle;
  final TextEditingController searchController;
  final VoidCallback onSearch;
  final ValueChanged<VehicleModel> onVehicleSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final search = TextField(
              controller: searchController,
              onSubmitted: (_) => onSearch(),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search EV-01, EV-02...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF5EEAD4)),
                suffixIcon: IconButton(
                  onPressed: onSearch,
                  icon: const Icon(Icons.arrow_forward),
                ),
                filled: true,
                fillColor: const Color(0xFF0F172A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            );

            final dropdown = SizedBox(
              width: 160,
              child: DropdownButtonFormField<String>(
                initialValue: selectedVehicle.id,
                dropdownColor: const Color(0xFF111C2E),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Vehicle',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: vehicles.map((vehicle) {
                  return DropdownMenuItem<String>(
                    value: vehicle.id,
                    child: Text(vehicle.id),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;

                  for (final vehicle in vehicles) {
                    if (vehicle.id == value) {
                      onVehicleSelected(vehicle);
                      return;
                    }
                  }
                },
              ),
            );

            if (constraints.maxWidth >= 600) {
              return Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 12),
                  dropdown,
                ],
              );
            }

            return Column(
              children: [
                search,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: dropdown),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// MAP PANEL
// ============================================================

class _MapPanel extends StatefulWidget {
  const _MapPanel({
    required this.vehicles,
    required this.selectedVehicle,
    required this.liveData,
    required this.batteryPercentage,
    required this.chargingStations,
    required this.isLoadingChargingStations,
    required this.onVehicleSelected,
  });

  final List<VehicleModel> vehicles;
  final VehicleModel selectedVehicle;
  final EvSensorData? liveData;
  final double batteryPercentage;
  final List<ChargingStation> chargingStations;
  final bool isLoadingChargingStations;
  final ValueChanged<VehicleModel> onVehicleSelected;

  @override
  State<_MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<_MapPanel> {
  final MapController _mapController = MapController();

  bool _mapReady = false;

  static const double lowBatteryThreshold = 25;

  bool get _isLowBattery => widget.batteryPercentage < lowBatteryThreshold;

  LatLng _staticPosition(String id) {
    switch (id) {
      case 'EV-01':
        return const LatLng(12.9716, 77.5946);
      case 'EV-02':
        return const LatLng(12.9352, 77.6245);
      case 'EV-03':
        return const LatLng(13.4355, 77.7315);
      case 'EV-04':
        return const LatLng(13.2477, 77.7139);
      default:
        return const LatLng(12.9716, 77.5946);
    }
  }

  LatLng get _ev01Position {
    if (_hasValidEv01Gps(widget.liveData)) {
      return LatLng(widget.liveData!.latitude, widget.liveData!.longitude);
    }

    return _staticPosition('EV-01');
  }

  LatLng get _selectedPosition {
    if (widget.selectedVehicle.id == 'EV-01') {
      return _ev01Position;
    }

    return _staticPosition(widget.selectedVehicle.id);
  }

  @override
  void didUpdateWidget(covariant _MapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);

    final vehicleChanged =
        oldWidget.selectedVehicle.id != widget.selectedVehicle.id;

    final oldGpsValid = _hasValidEv01Gps(oldWidget.liveData);
    final newGpsValid = _hasValidEv01Gps(widget.liveData);

    final gpsBecameAvailable = !oldGpsValid && newGpsValid;

    final gpsMovedFar =
        oldGpsValid &&
        newGpsValid &&
        const Distance().as(
              LengthUnit.Kilometer,
              LatLng(
                oldWidget.liveData!.latitude,
                oldWidget.liveData!.longitude,
              ),
              LatLng(widget.liveData!.latitude, widget.liveData!.longitude),
            ) >=
            5.0;

    final shouldRecenter =
        vehicleChanged ||
        (widget.selectedVehicle.id == 'EV-01' &&
            (gpsBecameAvailable || gpsMovedFar));

    if (shouldRecenter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_mapReady) return;

        final zoom = widget.selectedVehicle.id == 'EV-01' ? 11.0 : 14.0;

        _mapController.move(_selectedPosition, zoom);
      });
    }
  }

  ChargingStation? _nearestStation() {
    if (widget.chargingStations.isEmpty) {
      return null;
    }

    const distance = Distance();

    ChargingStation? nearest;
    double minimum = double.infinity;

    for (final station in widget.chargingStations) {
      final meters = distance.as(
        LengthUnit.Meter,
        _selectedPosition,
        LatLng(station.latitude, station.longitude),
      );

      if (meters < minimum) {
        minimum = meters;
        nearest = station;
      }
    }

    return nearest;
  }

  double _distanceToStation(ChargingStation station) {
    const distance = Distance();

    final meters = distance.as(
      LengthUnit.Meter,
      _selectedPosition,
      LatLng(station.latitude, station.longitude),
    );

    return meters / 1000;
  }

  Future<void> _openDirections(ChargingStation station) async {
    final start = _selectedPosition;

    final route =
        '${start.latitude},'
        '${start.longitude};'
        '${station.latitude},'
        '${station.longitude}';

    final url = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route': route,
    });

    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open directions')),
      );
    }
  }

  void _showStation(ChargingStation station) {
    final distance = _distanceToStation(station);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF111C2E),
          title: Row(
            children: [
              const Icon(Icons.ev_station, color: Color(0xFF22C55E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  station.name,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.selectedVehicle.id} → ${station.name}',
                style: const TextStyle(
                  color: Color(0xFF5EEAD4),
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Distance: ${distance.toStringAsFixed(2)} km',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Latitude: ${station.latitude.toStringAsFixed(6)}',
                style: const TextStyle(color: Color(0xFFCBD5E1)),
              ),

              Text(
                'Longitude: ${station.longitude.toStringAsFixed(6)}',
                style: const TextStyle(color: Color(0xFFCBD5E1)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Close'),
            ),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _openDirections(station);
              },
              icon: const Icon(Icons.directions),
              label: const Text('Directions'),
            ),
          ],
        );
      },
    );
  }

  void _zoomIn() {
    if (!_mapReady) return;

    final camera = _mapController.camera;

    _mapController.move(camera.center, (camera.zoom + 1).clamp(3.0, 18.0));
  }

  void _zoomOut() {
    if (!_mapReady) return;

    final camera = _mapController.camera;

    _mapController.move(camera.center, (camera.zoom - 1).clamp(3.0, 18.0));
  }

  void _moveToVehicle() {
    if (!_mapReady) return;

    _mapController.move(_selectedPosition, 14);
  }

  @override
  Widget build(BuildContext context) {
    final nearest = _nearestStation();

    final nearestDistance = nearest == null
        ? null
        : _distanceToStation(nearest);

    return Card(
      color: const Color(0xFF111C2E),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedPosition,
                initialZoom: 11,
                minZoom: 3,
                maxZoom: 18,
                onMapReady: () {
                  if (!mounted) return;

                  setState(() {
                    _mapReady = true;
                  });

                  _mapController.move(
                    _selectedPosition,
                    widget.selectedVehicle.id == 'EV-01' ? 11 : 14,
                  );
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.ev_fleet_monitoring',
                ),

                MarkerLayer(
                  markers: [
                    // Vehicle markers.
                    ...widget.vehicles.map((vehicle) {
                      final isEv01 = vehicle.id == 'EV-01';

                      final position = isEv01
                          ? _ev01Position
                          : _staticPosition(vehicle.id);

                      final live = isEv01 && _hasValidEv01Gps(widget.liveData);

                      final selected = widget.selectedVehicle.id == vehicle.id;

                      return Marker(
                        point: position,
                        width: 100,
                        height: 70,
                        child: GestureDetector(
                          onTap: () {
                            widget.onVehicleSelected(vehicle);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF14B8A6)
                                      : const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFF5EEAD4),
                                  ),
                                ),
                                child: Text(
                                  live ? '${vehicle.id} LIVE' : vehicle.id,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),

                              const Icon(
                                Icons.location_on,
                                color: Color(0xFF14B8A6),
                                size: 29,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                    // Charging station markers.
                    ...widget.chargingStations.map((station) {
                      final isNearest =
                          nearest != null && nearest.id == station.id;

                      return Marker(
                        point: LatLng(station.latitude, station.longitude),
                        width: isNearest ? 58 : 43,
                        height: isNearest ? 58 : 43,
                        child: GestureDetector(
                          onTap: () {
                            _showStation(station);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isNearest
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFFEF4444),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.ev_station,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            left: 14,
            top: 14,
            child: _TrackingBadge(
              text: '${widget.selectedVehicle.id} SELECTED',
              icon: Icons.location_on,
              color: const Color(0xFF22C55E),
            ),
          ),

          if (widget.isLoadingChargingStations)
            const Positioned(
              left: 14,
              top: 52,
              child: Card(
                color: Color(0xFF0F172A),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),

                      SizedBox(width: 7),

                      Text(
                        'Finding charging stations...',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Positioned(
            right: 14,
            bottom: 14,
            child: Column(
              children: [
                _MapButton(icon: Icons.my_location, onTap: _moveToVehicle),
                const SizedBox(height: 8),
                _MapButton(icon: Icons.add, onTap: _zoomIn),
                const SizedBox(height: 8),
                _MapButton(icon: Icons.remove, onTap: _zoomOut),
              ],
            ),
          ),

          if (nearest != null && nearestDistance != null)
            Positioned(
              left: 14,
              bottom: 14,
              child: GestureDetector(
                onTap: () {
                  _showStation(nearest);
                },
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 340),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isLowBattery
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFFFB020),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.ev_station,
                        color: Color(0xFFFFB020),
                        size: 17,
                      ),

                      const SizedBox(width: 7),

                      Flexible(
                        child: Text(
                          '${widget.selectedVehicle.id} nearest charger: '
                          '${nearest.name} • '
                          '${nearestDistance.toStringAsFixed(2)} km',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// VEHICLE DETAILS PANEL
// ============================================================

class _VehicleDetailsPanel extends StatelessWidget {
  const _VehicleDetailsPanel({
    required this.vehicle,
    required this.batteryPercentage,
    required this.temperature,
    required this.load,
    required this.speed,
    required this.latitude,
    required this.longitude,
    required this.liveConnected,
  });

  final VehicleModel vehicle;
  final double batteryPercentage;
  final double temperature;
  final double load;
  final double speed;
  final double latitude;
  final double longitude;
  final bool liveConnected;

  @override
  Widget build(BuildContext context) {
    final lowBattery = batteryPercentage < 25;
    final temperatureWarning = temperature >= 40;
    final loadWarning = load >= 7;

    final warning = lowBattery || temperatureWarning || loadWarning;

    return Card(
      color: const Color(0xFF111C2E),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    vehicle.id,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                _TrackingBadge(
                  text: liveConnected ? 'LIVE' : 'DEMO',
                  icon: liveConnected ? Icons.sensors : Icons.science_outlined,
                  color: liveConnected
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF38BDF8),
                ),
              ],
            ),

            const SizedBox(height: 8),

            _StatusBadge(status: vehicle.status),

            if (warning) ...[
              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEF4444)),
                ),
                child: const Text(
                  'Vehicle requires attention.',
                  style: TextStyle(
                    color: Color(0xFFFCA5A5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            const Divider(color: Color(0xFF1E293B)),

            _DetailRow(
              icon: Icons.speed,
              label: 'Speed',
              value: '${speed.toStringAsFixed(1)} km/h',
            ),

            _DetailRow(
              icon: Icons.battery_full_outlined,
              label: 'Battery',
              value: '${batteryPercentage.toStringAsFixed(1)}%',
            ),

            _DetailRow(
              icon: Icons.thermostat_outlined,
              label: 'Temperature',
              value: '${temperature.toStringAsFixed(1)}°C',
            ),

            _DetailRow(
              icon: Icons.scale_outlined,
              label: 'Physical Load',
              value: '${load.toStringAsFixed(2)} kg',
            ),

            _DetailRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: vehicle.locationStatus,
            ),

            _DetailRow(
              icon: Icons.my_location_outlined,
              label: 'Latitude',
              value: latitude.toStringAsFixed(6),
            ),

            _DetailRow(
              icon: Icons.explore_outlined,
              label: 'Longitude',
              value: longitude.toStringAsFixed(6),
            ),

            const SizedBox(height: 14),

            LinearProgressIndicator(
              value: batteryPercentage.clamp(0.0, 100.0) / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: const Color(0xFF1E293B),
              color: lowBattery
                  ? const Color(0xFFEF4444)
                  : const Color(0xFF22C55E),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          VehicleDetailsScreen(vehicle: vehicle),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View Details'),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(
                    context,
                  ).pushReplacementNamed('/route-optimization');
                },
                icon: const Icon(Icons.route_outlined),
                label: const Text('Route & Charging'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DETAIL ROW
// ============================================================

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF5EEAD4), size: 19),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),
          ),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// STATUS BADGE
// ============================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final Color color;

    switch (status) {
      case 'Active':
        color = const Color(0xFF22C55E);
        break;
      case 'Charging':
        color = const Color(0xFF38BDF8);
        break;
      case 'Warning':
        color = const Color(0xFFEF4444);
        break;
      default:
        color = const Color(0xFF94A3B8);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ============================================================
// TRACKING BADGE
// ============================================================

class _TrackingBadge extends StatelessWidget {
  const _TrackingBadge({
    required this.text,
    required this.icon,
    required this.color,
  });

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),

          const SizedBox(width: 4),

          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAP BUTTON
// ============================================================

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF111C2E),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: const Color(0xFF5EEAD4)),
        ),
      ),
    );
  }
}
