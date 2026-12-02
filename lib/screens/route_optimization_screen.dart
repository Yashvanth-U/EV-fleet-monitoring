import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/charging_station.dart';
import '../models/ev_sensor_data.dart';
import '../services/charging_station_service.dart';
import '../services/ev_data_service.dart';
import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

class RouteOptimizationScreen extends StatefulWidget {
  static const String routeName = '/route-optimization';

  const RouteOptimizationScreen({super.key});

  @override
  State<RouteOptimizationScreen> createState() =>
      _RouteOptimizationScreenState();
}

class _RouteOptimizationScreenState extends State<RouteOptimizationScreen> {
  final EvDataService _evDataService = EvDataService();

  final ChargingStationService _chargingStationService =
      ChargingStationService();

  final MapController _mapController = MapController();

  late final Stream<EvSensorData> _sensorStream;

  bool get _isEvUser => SessionService.instance.isUser;

  String get _assignedVehicleId => SessionService.instance.assignedVehicleId;

  String selectedVehicle = 'EV-01';

  String destination = 'Bengaluru Tech Park';

  String routeMode = 'Recommended';

  bool isOptimizing = false;

  bool mapReady = false;

  bool routeOptimized = false;

  bool isLoadingStations = false;

  bool _initialRouteRequested = false;

  bool usingFallbackRoute = false;

  String? routeError;

  String? stationError;

  List<LatLng> routePoints = [];

  List<_RouteInstruction> routeInstructions = [];

  List<ChargingStation> nearbyStations = [];

  double routeDistanceKm = 0;

  double routeDurationMinutes = 0;

  ChargingStation? recommendedStation;

  double? recommendedStationDistanceKm;

  final List<String> vehicles = const ['EV-01', 'EV-02', 'EV-03', 'EV-04'];

  final List<String> destinations = const [
    'Chikkaballapur Hub',
    'Devanahalli Hub',
    'Bengaluru Tech Park',
  ];

  final List<String> routeModes = const [
    'Recommended',
    'Shortest',
    'Energy Efficient',
  ];

  @override
  void initState() {
    super.initState();

    _sensorStream = _evDataService.getSensorStream();

    if (_isEvUser) {
      selectedVehicle = _assignedVehicleId;
    }
  }

  // ==========================================================
  // LOAD - 10 KG PROTOTYPE
  // ==========================================================

  double _physicalLoad(double rawLoad) {
    // ESP32 sends calibrated kilograms; accept the 10 kg prototype range only.
    if (rawLoad.abs() > 10) return 0;
    return rawLoad.abs().clamp(0.0, 10.0).toDouble();
  }

  // ==========================================================
  // STATIC VEHICLE DATA
  // ==========================================================

  double _staticBattery(String id) {
    switch (id) {
      case 'EV-01':
        return 0; // EV-01 battery must come from valid Firestore telemetry.

      case 'EV-02':
        return 36;

      case 'EV-03':
        return 18;

      case 'EV-04':
        return 74;

      default:
        return 0;
    }
  }

  double _staticLoad(String id) {
    switch (id) {
      case 'EV-01':
        return 0; // EV-01 load must come from the calibrated load cell.

      case 'EV-02':
        return 0.0;

      case 'EV-03':
        return 9.6;

      case 'EV-04':
        return 6.8;

      default:
        return 0;
    }
  }

  double _staticTemperature(String id) {
    switch (id) {
      case 'EV-01':
        return 0; // EV-01 temperature must come from the DS18B20 sensors.

      case 'EV-02':
        return 29;

      case 'EV-03':
        return 42;

      case 'EV-04':
        return 30;

      default:
        return 30;
    }
  }

  LatLng _vehiclePosition(String id) {
    switch (id) {
      case 'EV-01':
        return const LatLng(13.2847, 77.6075);

      case 'EV-02':
        return const LatLng(13.1986, 77.7066);

      case 'EV-03':
        return const LatLng(13.4355, 77.7315);

      case 'EV-04':
        return const LatLng(13.2473, 77.7119);

      default:
        return const LatLng(13.2847, 77.6075);
    }
  }

  String _vehicleLocationName(String id) {
    switch (id) {
      case 'EV-01':
        return 'Bengaluru';

      case 'EV-02':
        return 'Devanahalli';

      case 'EV-03':
        return 'Chikkaballapur';

      case 'EV-04':
        return 'Devanahalli';

      default:
        return 'Unknown';
    }
  }

  // ==========================================================
  // DESTINATIONS
  // ==========================================================

  LatLng _destinationPosition(String value) {
    switch (value) {
      case 'Chikkaballapur Hub':
        return const LatLng(13.4355, 77.7315);

      case 'Devanahalli Hub':
        return const LatLng(13.2473, 77.7119);

      case 'Bengaluru Tech Park':
        return const LatLng(12.8452, 77.6602);

      default:
        return const LatLng(13.4355, 77.7315);
    }
  }

  // ==========================================================
  // BATTERY REQUIRED
  // ==========================================================

  double _calculateBatteryRequired({
    required double distance,
    required double load,
    required double temperature,
  }) {
    // Prototype route-energy model.

    double loadFactor = 1 + ((load / 10) * 0.15);

    double temperatureFactor = 1;

    if (temperature > 38) {
      temperatureFactor += (temperature - 38) * 0.015;
    }

    double modeFactor = 1;

    if (routeMode == 'Energy Efficient') {
      modeFactor = 0.92;
    } else if (routeMode == 'Shortest') {
      modeFactor = 1.02;
    }

    final required =
        distance * 0.7 * loadFactor * temperatureFactor * modeFactor;

    return required.clamp(1.0, 95.0).toDouble();
  }

  // ==========================================================
  // CHARGING TIME ESTIMATE
  // ==========================================================

  double _suggestedChargingMinutes({
    required double battery,
    required double batteryRequired,
  }) {
    final safeRequired = batteryRequired + 15;

    if (battery >= safeRequired) {
      return 0;
    }

    final targetBattery = math.min(85.0, batteryRequired + 25);

    final percentageNeeded = math.max(0.0, targetBattery - battery);

    // Prototype assumption:
    // 60 kWh EV battery
    // 30 kW charger.

    const batteryCapacityKwh = 60.0;

    const chargerPowerKw = 30.0;

    final energyNeeded = batteryCapacityKwh * (percentageNeeded / 100);

    final hours = energyNeeded / chargerPowerKw;

    return hours * 60;
  }

  double _recommendedTargetBattery({required double batteryRequired}) {
    return math.min(85.0, batteryRequired + 25);
  }

  // ==========================================================
  // DISTANCE
  // ==========================================================

  double _distanceKm(LatLng start, LatLng end) {
    const distance = Distance();

    return distance.as(LengthUnit.Meter, start, end) / 1000;
  }

  // ==========================================================
  // NEARBY CHARGING STATIONS
  // ==========================================================

  Future<List<ChargingStation>> _loadNearbyStations(LatLng position) async {
    if (mounted) {
      setState(() {
        isLoadingStations = true;
        stationError = null;
      });
    }

    try {
      final stations = await _chargingStationService.getNearbyStations(
        latitude: position.latitude,
        longitude: position.longitude,
        radiusMeters: 20000,
      );

      final sorted = List<ChargingStation>.from(stations);

      sorted.sort((a, b) {
        final aDistance = _distanceKm(
          position,
          LatLng(a.latitude, a.longitude),
        );

        final bDistance = _distanceKm(
          position,
          LatLng(b.latitude, b.longitude),
        );

        return aDistance.compareTo(bDistance);
      });

      if (mounted) {
        setState(() {
          nearbyStations = sorted;
          isLoadingStations = false;
        });
      }

      return sorted;
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoadingStations = false;

          stationError = 'Unable to load nearby charging stations.';
        });
      }

      return [];
    }
  }

  // ==========================================================
  // FIND NEAREST CHARGER
  // ==========================================================

  ChargingStation? _nearestStation(
    LatLng vehiclePosition,
    List<ChargingStation> stations,
  ) {
    if (stations.isEmpty) {
      return null;
    }

    ChargingStation? nearest;

    double minimumDistance = double.infinity;

    for (final station in stations) {
      final distance = _distanceKm(
        vehiclePosition,
        LatLng(station.latitude, station.longitude),
      );

      if (distance < minimumDistance) {
        minimumDistance = distance;

        nearest = station;
      }
    }

    return nearest;
  }

  // ==========================================================
  // OSRM ROAD ROUTE
  // ==========================================================

  Future<_RoadRouteResult> _getRoadRoute(List<LatLng> waypoints) async {
    final coordinateText = waypoints
        .map((point) => '${point.longitude},${point.latitude}')
        .join(';');

    final uri = Uri.parse(
      'https://router.project-osrm.org/'
      'route/v1/driving/'
      '$coordinateText'
      '?overview=full'
      '&geometries=geojson'
      '&steps=true',
    );

    final response = await http
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': 'EVFleetMonitoring/1.0',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Route server HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid route response');
    }

    final routes = decoded['routes'];

    if (routes is! List || routes.isEmpty) {
      throw Exception('No road route found');
    }

    final route = routes.first;

    if (route is! Map<String, dynamic>) {
      throw Exception('Invalid road route');
    }

    // ========================================================
    // GEOMETRY
    // ========================================================

    final geometry = route['geometry'];

    if (geometry is! Map<String, dynamic>) {
      throw Exception('Route geometry unavailable');
    }

    final rawCoordinates = geometry['coordinates'];

    if (rawCoordinates is! List) {
      throw Exception('Route coordinates unavailable');
    }

    final points = <LatLng>[];

    for (final coordinate in rawCoordinates) {
      if (coordinate is List && coordinate.length >= 2) {
        final longitude = coordinate[0];

        final latitude = coordinate[1];

        if (longitude is num && latitude is num) {
          points.add(LatLng(latitude.toDouble(), longitude.toDouble()));
        }
      }
    }

    // ========================================================
    // TURN-BY-TURN STEPS
    // ========================================================

    final instructions = <_RouteInstruction>[];

    final legs = route['legs'];

    if (legs is List) {
      for (final leg in legs) {
        if (leg is! Map<String, dynamic>) {
          continue;
        }

        final steps = leg['steps'];

        if (steps is! List) {
          continue;
        }

        for (final step in steps) {
          if (step is! Map<String, dynamic>) {
            continue;
          }

          final maneuver = step['maneuver'];

          String type = 'turn';

          String modifier = '';

          if (maneuver is Map<String, dynamic>) {
            type = maneuver['type']?.toString() ?? 'turn';

            modifier = maneuver['modifier']?.toString() ?? '';
          }

          final roadName = step['name']?.toString() ?? '';

          final distance = step['distance'];

          final duration = step['duration'];

          instructions.add(
            _RouteInstruction(
              instruction: _createInstruction(
                type: type,
                modifier: modifier,
                roadName: roadName,
              ),

              roadName: roadName,

              distanceMeters: distance is num ? distance.toDouble() : 0,

              durationSeconds: duration is num ? duration.toDouble() : 0,
            ),
          );
        }
      }
    }

    final distance = route['distance'];

    final duration = route['duration'];

    return _RoadRouteResult(
      points: points,

      distanceMeters: distance is num ? distance.toDouble() : 0,

      durationSeconds: duration is num ? duration.toDouble() : 0,

      instructions: instructions,
    );
  }

  // ==========================================================
  // DIRECTION TEXT
  // ==========================================================

  String _createInstruction({
    required String type,
    required String modifier,
    required String roadName,
  }) {
    final road = roadName.isEmpty ? '' : ' onto $roadName';

    switch (type) {
      case 'depart':
        return roadName.isEmpty ? 'Start your journey' : 'Start on $roadName';

      case 'arrive':
        return 'Arrive at your destination';

      case 'roundabout':
      case 'rotary':
        return 'Enter the roundabout$road';

      case 'merge':
        return 'Merge ${_directionText(modifier)}$road';

      case 'fork':
        return 'Keep ${_directionText(modifier)}$road';

      case 'continue':
      case 'new name':
        return 'Continue$road';

      case 'turn':
        return 'Turn ${_directionText(modifier)}$road';

      default:
        if (modifier.isNotEmpty) {
          return 'Go ${_directionText(modifier)}$road';
        }

        return roadName.isEmpty ? 'Continue' : 'Continue on $roadName';
    }
  }

  String _directionText(String modifier) {
    switch (modifier) {
      case 'slight left':
        return 'slightly left';

      case 'slight right':
        return 'slightly right';

      case 'sharp left':
        return 'sharp left';

      case 'sharp right':
        return 'sharp right';

      case 'left':
        return 'left';

      case 'right':
        return 'right';

      case 'straight':
        return 'straight';

      case 'uturn':
        return 'around';

      default:
        return modifier;
    }
  }

  // ==========================================================
  // PUBLISH EV-01 ROUTE DISTANCE FOR RANGE FEASIBILITY
  // ==========================================================

  Future<void> _saveEv01RoutePlan() async {
    // Do not alter the demo vehicles' Firestore documents.
    if (selectedVehicle != 'EV-01' || routeDistanceKm <= 0) return;
    try {
      await FirebaseFirestore.instance.collection('vehicles').doc('EV-01').set(
        {
          'plannedRouteDistanceKm': routeDistanceKm,
          'plannedRouteDestination': destination,
          'plannedRouteDurationMinutes': routeDurationMinutes,
          'plannedRouteUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (error) {
      debugPrint('Could not publish EV-01 route plan to Firestore: $error');
    }
  }

  // ==========================================================
  // PLAN / OPTIMIZE JOURNEY
  // ==========================================================

  Future<void> _optimizeRoute({
    required LatLng start,
    required LatLng end,
    required double battery,
    required double load,
    required double temperature,
  }) async {
    if (isOptimizing) {
      return;
    }

    setState(() {
      isOptimizing = true;

      routeError = null;

      routeOptimized = false;

      usingFallbackRoute = false;

      routePoints = [];

      routeInstructions = [];

      recommendedStation = null;

      recommendedStationDistanceKm = null;
    });

    // Always search chargers.
    final stations = await _loadNearbyStations(start);

    try {
      // ======================================================
      // FIRST GET DIRECT ROAD ROUTE
      // ======================================================

      final directRoute = await _getRoadRoute([start, end]);

      final directDistance = directRoute.distanceMeters / 1000;

      final directBatteryRequired = _calculateBatteryRequired(
        distance: directDistance,
        load: load,
        temperature: temperature,
      );

      final chargingRequired = battery <= directBatteryRequired + 10;

      ChargingStation? station;

      double? stationDistance;

      _RoadRouteResult selectedRoute = directRoute;

      // ======================================================
      // IF CHARGING IS NEEDED:
      // ROUTE THROUGH NEAREST CHARGER
      // ======================================================

      if (chargingRequired && stations.isNotEmpty) {
        station = _nearestStation(start, stations);

        if (station != null) {
          final stationPosition = LatLng(station.latitude, station.longitude);

          stationDistance = _distanceKm(start, stationPosition);

          try {
            selectedRoute = await _getRoadRoute([start, stationPosition, end]);
          } catch (_) {
            // Keep direct route if
            // via-charger route fails.
          }
        }
      } else if (stations.isNotEmpty) {
        // Still keep the nearest station
        // as an optional nearby charger.

        station = _nearestStation(start, stations);

        if (station != null) {
          stationDistance = _distanceKm(
            start,
            LatLng(station.latitude, station.longitude),
          );
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        routePoints = selectedRoute.points;

        routeInstructions = selectedRoute.instructions;

        routeDistanceKm = selectedRoute.distanceMeters / 1000;

        routeDurationMinutes = selectedRoute.durationSeconds / 60;

        recommendedStation = station;

        recommendedStationDistanceKm = stationDistance;

        routeOptimized = true;

        isOptimizing = false;

        usingFallbackRoute = false;
      });

      await _saveEv01RoutePlan();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitRouteOnMap();
      });
    } catch (e) {
      // ======================================================
      // SAFE FALLBACK
      // The app still displays a line.
      // ======================================================

      final directDistance = _distanceKm(start, end);

      if (!mounted) {
        return;
      }

      setState(() {
        routePoints = [start, end];

        routeDistanceKm = directDistance;

        routeDurationMinutes = (directDistance / 35) * 60;

        routeInstructions = [];

        recommendedStation = stations.isEmpty
            ? null
            : _nearestStation(start, stations);

        if (recommendedStation != null) {
          recommendedStationDistanceKm = _distanceKm(
            start,
            LatLng(recommendedStation!.latitude, recommendedStation!.longitude),
          );
        }

        routeOptimized = true;

        isOptimizing = false;

        usingFallbackRoute = true;

        routeError =
            'Road-routing service was unavailable. A direct fallback line is being shown.';
      });

      await _saveEv01RoutePlan();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitRouteOnMap();
      });
    }
  }

  // ==========================================================
  // FIT ROUTE ON MAP
  // ==========================================================

  void _fitRouteOnMap() {
    if (!mapReady || routePoints.isEmpty) {
      return;
    }

    double minLat = routePoints.first.latitude;

    double maxLat = routePoints.first.latitude;

    double minLon = routePoints.first.longitude;

    double maxLon = routePoints.first.longitude;

    for (final point in routePoints) {
      minLat = math.min(minLat, point.latitude);

      maxLat = math.max(maxLat, point.latitude);

      minLon = math.min(minLon, point.longitude);

      maxLon = math.max(maxLon, point.longitude);
    }

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(LatLng(minLat, minLon), LatLng(maxLat, maxLon)),

        padding: const EdgeInsets.all(60),
      ),
    );
  }

  // ==========================================================
  // ZOOM
  // ==========================================================

  void _zoomIn() {
    if (!mapReady) {
      return;
    }

    final camera = _mapController.camera;

    _mapController.move(
      camera.center,
      (camera.zoom + 1).clamp(3.0, 18.0).toDouble(),
    );
  }

  void _zoomOut() {
    if (!mapReady) {
      return;
    }

    final camera = _mapController.camera;

    _mapController.move(
      camera.center,
      (camera.zoom - 1).clamp(3.0, 18.0).toDouble(),
    );
  }

  // ==========================================================
  // OPEN OSM DIRECTIONS
  // ==========================================================

  Future<void> _openDirections({
    required LatLng start,
    required LatLng destination,
  }) async {
    final route =
        '${start.latitude},'
        '${start.longitude};'
        '${destination.latitude},'
        '${destination.longitude}';

    final uri = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route': route,
    });

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open navigation.')),
      );
    }
  }

  // ==========================================================
  // ROLE NAVIGATION
  // ==========================================================

  void _navigate(BuildContext context, int index) {
    if (_isEvUser) {
      switch (index) {
        case 0:
          Navigator.of(context).pushReplacementNamed('/user-dashboard');
          break;

        case 1:
          Navigator.of(context).pushReplacementNamed('/tracking');
          break;

        case 2:
          Navigator.of(context).pushReplacementNamed('/battery');
          break;

        case 3:
          Navigator.of(context).pushReplacementNamed('/load-monitoring');
          break;

        case 4:
          break;

        case 5:
          Navigator.of(context).pushReplacementNamed('/alerts');
          break;

        case 6:
          Navigator.of(context).pushReplacementNamed('/analytics');
          break;

        case 7:
          Navigator.of(context).pushReplacementNamed('/settings');
          break;

        case 8:
          SessionService.instance.logout();

          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/login', (route) => false);
          break;
      }

      return;
    }

    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed('/dashboard');
        break;

      case 1:
        Navigator.of(context).pushReplacementNamed('/vehicles');
        break;

      case 2:
        Navigator.of(context).pushReplacementNamed('/tracking');
        break;

      case 3:
        Navigator.of(context).pushReplacementNamed('/battery');
        break;

      case 4:
        Navigator.of(context).pushReplacementNamed('/load-monitoring');
        break;

      case 5:
        break;

      case 6:
        Navigator.of(context).pushReplacementNamed('/alerts');
        break;

      case 7:
        Navigator.of(context).pushReplacementNamed('/analytics');
        break;

      case 8:
        Navigator.of(context).pushReplacementNamed('/settings');
        break;

      case 9:
        SessionService.instance.logout();

        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/login', (route) => false);
        break;
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EvSensorData>(
      stream: _sensorStream,

      builder: (context, snapshot) {
        final liveData = snapshot.data;
        final isEv01 = selectedVehicle == 'EV-01';
        final useLiveData = isEv01 && liveData?.documentExists == true;
        final batteryAvailable = !isEv01 || (liveData?.batteryPercentageValid ?? false);
        final loadAvailable = !isEv01 || (liveData?.loadValid ?? false);
        final temperatureAvailable = !isEv01 || (liveData?.temperatureValid ?? false);
        final freshnessAvailable = !isEv01 ||
            ((liveData?.freshnessKnown ?? false) && !(liveData?.isStale ?? false));
        final routeDataAvailable = batteryAvailable && loadAvailable && temperatureAvailable && freshnessAvailable;

        // EV-01 never falls back to static battery/load/temperature values.
        final double currentBattery = isEv01
            ? (batteryAvailable ? liveData?.batteryPercentage ?? 0.0 : 0.0)
            : _staticBattery(selectedVehicle);
        final double currentLoad = isEv01
            ? (loadAvailable ? _physicalLoad(liveData?.load ?? 0.0) : 0.0)
            : _staticLoad(selectedVehicle);
        final double currentTemperature = isEv01
            ? (temperatureAvailable ? liveData?.temperature ?? 0.0 : 0.0)
            : _staticTemperature(selectedVehicle);

        final validLiveGps = useLiveData &&
            (liveData?.latitudeValid ?? false) &&
            (liveData?.longitudeValid ?? false) &&
            (liveData?.latitude.abs() ?? 0) > 0.01 &&
            (liveData?.longitude.abs() ?? 0) > 0.01;

        final startPosition = validLiveGps
            ? LatLng(liveData!.latitude, liveData.longitude)
            : _vehiclePosition(selectedVehicle);

        final destinationPosition = _destinationPosition(destination);

        final batteryRequired = routeOptimized && routeDataAvailable
            ? _calculateBatteryRequired(
                distance: routeDistanceKm,
                load: currentLoad,
                temperature: currentTemperature,
              )
            : 0.0;

        final remainingBattery = routeOptimized && routeDataAvailable
            ? currentBattery - batteryRequired
            : 0.0;

        final chargingRequired = routeOptimized && routeDataAvailable &&
            currentBattery <= batteryRequired + 10;

        final suggestedChargeMinutes = chargingRequired
            ? (isEv01 ? double.nan : _suggestedChargingMinutes(
                battery: currentBattery,
                batteryRequired: batteryRequired,
              ))
            : 0.0;

        final targetBattery = _recommendedTargetBattery(
          batteryRequired: batteryRequired,
        );

        // ====================================================
        // AUTO LOAD THE FIRST ROUTE
        // ====================================================

        if (!_initialRouteRequested) {
          _initialRouteRequested = true;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }

            _optimizeRoute(
              start: startPosition,
              end: destinationPosition,
              battery: currentBattery,
              load: currentLoad,
              temperature: currentTemperature,
            );
          });
        }

        return AppNavigationShell(
          selectedIndex: _isEvUser ? 4 : 5,

          title: _isEvUser ? 'Route & Charging' : 'AI Route Optimization',

          subtitle: _isEvUser
              ? 'Smart route, charging time and nearby charging stations'
              : 'Battery-aware EV route and charging intelligence',

          onNavigationSelected: (index) {
            _navigate(context, index);
          },

          body: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                // ============================================
                // INPUT BAR
                // ============================================
                _RouteInputPanel(
                  vehicles: vehicles,

                  destinations: destinations,

                  routeModes: routeModes,

                  selectedVehicle: selectedVehicle,

                  destination: destination,

                  routeMode: routeMode,

                  startLocation: _vehicleLocationName(selectedVehicle),

                  isUser: _isEvUser,

                  assignedVehicleId: _assignedVehicleId,

                  liveConnected: useLiveData,

                  isOptimizing: isOptimizing,

                  onVehicleChanged: (value) {
                    if (_isEvUser) {
                      return;
                    }

                    setState(() {
                      selectedVehicle = value;
                    });

                    final start = _vehiclePosition(value);

                    _optimizeRoute(
                      start: start,

                      end: _destinationPosition(destination),

                      battery: _staticBattery(value),

                      load: _staticLoad(value),

                      temperature: _staticTemperature(value),
                    );
                  },

                  onDestinationChanged: (value) {
                    setState(() {
                      destination = value;
                    });

                    _optimizeRoute(
                      start: startPosition,

                      end: _destinationPosition(value),

                      battery: currentBattery,

                      load: currentLoad,

                      temperature: currentTemperature,
                    );
                  },

                  onModeChanged: (value) {
                    setState(() {
                      routeMode = value;
                    });

                    _optimizeRoute(
                      start: startPosition,

                      end: destinationPosition,

                      battery: currentBattery,

                      load: currentLoad,

                      temperature: currentTemperature,
                    );
                  },

                  onOptimize: () {
                    _optimizeRoute(
                      start: startPosition,

                      end: destinationPosition,

                      battery: currentBattery,

                      load: currentLoad,

                      temperature: currentTemperature,
                    );
                  },
                ),

                if (routeError != null) ...[
                  const SizedBox(height: 10),

                  _WarningBanner(message: routeError!),
                ],

                const SizedBox(height: 14),

                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final map = _RealRouteMap(
                        mapController: _mapController,

                        start: startPosition,

                        destination: destinationPosition,

                        startLabel: selectedVehicle,

                        destinationLabel: destination,

                        routePoints: routePoints,

                        nearbyStations: nearbyStations,

                        recommendedStation: recommendedStation,

                        routeOptimized: routeOptimized,

                        isOptimizing: isOptimizing,

                        usingFallbackRoute: usingFallbackRoute,

                        onMapReady: () {
                          mapReady = true;

                          if (routePoints.isNotEmpty) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _fitRouteOnMap();
                            });
                          }
                        },

                        onZoomIn: _zoomIn,

                        onZoomOut: _zoomOut,
                      );

                      final information = _RouteInformationPanel(
                        batteryPercentage: currentBattery,
                        batteryAvailable: batteryAvailable,
                        loadAvailable: loadAvailable,
                        temperatureAvailable: temperatureAvailable,
                        routeDataAvailable: routeDataAvailable,

                        load: currentLoad,

                        temperature: currentTemperature,

                        distance: routeDistanceKm,

                        estimatedTime: routeDurationMinutes,

                        batteryRequired: batteryRequired,

                        remainingBattery: remainingBattery,

                        routeMode: routeMode,

                        routeOptimized: routeOptimized,

                        chargingRequired: chargingRequired,

                        suggestedChargeMinutes: suggestedChargeMinutes,

                        targetBattery: targetBattery,

                        recommendedStation: recommendedStation,

                        recommendedStationDistanceKm:
                            recommendedStationDistanceKm,

                        nearbyStations: nearbyStations,

                        isLoadingStations: isLoadingStations,

                        stationError: stationError,

                        routeInstructions: routeInstructions,

                        startPosition: startPosition,

                        destinationPosition: destinationPosition,

                        distanceToStation: (station) {
                          return _distanceKm(
                            startPosition,

                            LatLng(station.latitude, station.longitude),
                          );
                        },

                        onNavigateDestination: () {
                          _openDirections(
                            start: startPosition,

                            destination: destinationPosition,
                          );
                        },

                        onNavigateStation: (station) {
                          _openDirections(
                            start: startPosition,

                            destination: LatLng(
                              station.latitude,
                              station.longitude,
                            ),
                          );
                        },
                      );

                      if (constraints.maxWidth >= 1000) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Expanded(flex: 3, child: map),

                            const SizedBox(width: 16),

                            Expanded(flex: 2, child: information),
                          ],
                        );
                      }

                      return ListView(
                        children: [
                          SizedBox(height: 440, child: map),

                          const SizedBox(height: 16),

                          information,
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
// ROUTE INPUT PANEL
// ============================================================

class _RouteInputPanel extends StatelessWidget {
  const _RouteInputPanel({
    required this.vehicles,
    required this.destinations,
    required this.routeModes,
    required this.selectedVehicle,
    required this.destination,
    required this.routeMode,
    required this.startLocation,
    required this.isUser,
    required this.assignedVehicleId,
    required this.liveConnected,
    required this.isOptimizing,
    required this.onVehicleChanged,
    required this.onDestinationChanged,
    required this.onModeChanged,
    required this.onOptimize,
  });

  final List<String> vehicles;

  final List<String> destinations;

  final List<String> routeModes;

  final String selectedVehicle;

  final String destination;

  final String routeMode;

  final String startLocation;

  final bool isUser;

  final String assignedVehicleId;

  final bool liveConnected;

  final bool isOptimizing;

  final ValueChanged<String> onVehicleChanged;

  final ValueChanged<String> onDestinationChanged;

  final ValueChanged<String> onModeChanged;

  final VoidCallback onOptimize;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,

          children: [
            if (isUser) _AssignedVehicleField(vehicleId: assignedVehicleId),

            if (!isUser)
              _DropdownField(
                label: 'Vehicle',

                value: selectedVehicle,

                items: vehicles,

                onChanged: onVehicleChanged,
              ),

            _ReadOnlyField(
              label: 'Current Location',

              value: startLocation,

              icon: Icons.my_location,
            ),

            _DropdownField(
              label: 'Destination',

              value: destination,

              items: destinations,

              onChanged: onDestinationChanged,
            ),

            _DropdownField(
              label: 'Route Mode',

              value: routeMode,

              items: routeModes,

              onChanged: onModeChanged,
            ),

            if (liveConnected) const _LiveBadge(),

            ElevatedButton.icon(
              onPressed: isOptimizing ? null : onOptimize,

              icon: isOptimizing
                  ? const SizedBox(
                      width: 16,
                      height: 16,

                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),

              label: Text(isOptimizing ? 'Optimizing...' : 'Optimize Route'),

              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF22C55E),

                foregroundColor: Colors.white,

                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 17,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ASSIGNED VEHICLE
// ============================================================

class _AssignedVehicleField extends StatelessWidget {
  const _AssignedVehicleField({required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),

      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: const Color(0xFF22C55E).withValues(alpha: 0.45),
        ),
      ),

      child: Row(
        children: [
          const Icon(Icons.lock_outline, color: Color(0xFF22C55E)),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Assigned Vehicle',

                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                ),

                Text(
                  vehicleId,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.verified_user_outlined,

            color: Color(0xFF5EEAD4),

            size: 18,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// REAL ROUTE MAP
// ============================================================

class _RealRouteMap extends StatelessWidget {
  const _RealRouteMap({
    required this.mapController,
    required this.start,
    required this.destination,
    required this.startLabel,
    required this.destinationLabel,
    required this.routePoints,
    required this.nearbyStations,
    required this.recommendedStation,
    required this.routeOptimized,
    required this.isOptimizing,
    required this.usingFallbackRoute,
    required this.onMapReady,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final MapController mapController;

  final LatLng start;

  final LatLng destination;

  final String startLabel;

  final String destinationLabel;

  final List<LatLng> routePoints;

  final List<ChargingStation> nearbyStations;

  final ChargingStation? recommendedStation;

  final bool routeOptimized;

  final bool isOptimizing;

  final bool usingFallbackRoute;

  final VoidCallback onMapReady;

  final VoidCallback onZoomIn;

  final VoidCallback onZoomOut;

  bool _isRecommended(ChargingStation station) {
    if (recommendedStation == null) {
      return false;
    }

    return (station.latitude - recommendedStation!.latitude).abs() < 0.00001 &&
        (station.longitude - recommendedStation!.longitude).abs() < 0.00001;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),

        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: mapController,

                options: MapOptions(
                  initialCenter: start,

                  initialZoom: 10,

                  minZoom: 3,

                  maxZoom: 18,

                  onMapReady: onMapReady,
                ),

                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',

                    userAgentPackageName: 'com.sjcit.ev_fleet_monitoring',
                  ),

                  // ==========================================
                  // ROAD PATH
                  // ==========================================
                  if (routePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routePoints,

                          strokeWidth: 6,

                          color: usingFallbackRoute
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF22C55E),
                        ),
                      ],
                    ),

                  MarkerLayer(
                    markers: [
                      // EV
                      Marker(
                        point: start,

                        width: 125,

                        height: 75,

                        child: _MapMarker(
                          label: startLabel,

                          icon: Icons.electric_car,

                          color: const Color(0xFF22C55E),
                        ),
                      ),

                      // DESTINATION
                      Marker(
                        point: destination,

                        width: 170,

                        height: 75,

                        child: _MapMarker(
                          label: destinationLabel,

                          icon: Icons.location_on,

                          color: const Color(0xFF38BDF8),
                        ),
                      ),

                      // NEARBY CHARGERS
                      ...nearbyStations.take(6).map((station) {
                        final recommended = _isRecommended(station);

                        return Marker(
                          point: LatLng(station.latitude, station.longitude),

                          width: 150,

                          height: 75,

                          child: _MapMarker(
                            label: recommended
                                ? 'Recommended Charger'
                                : 'EV Charger',

                            icon: Icons.ev_station,

                            color: recommended
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFF5EEAD4),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),

            Positioned(
              left: 16,
              top: 16,

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),

                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.94),

                  borderRadius: BorderRadius.circular(999),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      routeOptimized ? Icons.route : Icons.map_outlined,

                      color: const Color(0xFF5EEAD4),

                      size: 16,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      usingFallbackRoute
                          ? 'FALLBACK LINE'
                          : routeOptimized
                          ? 'ROAD ROUTE'
                          : 'ROUTE PREVIEW',

                      style: const TextStyle(
                        color: Color(0xFF5EEAD4),

                        fontWeight: FontWeight.w700,

                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (isOptimizing)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.32),

                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        CircularProgressIndicator(),

                        SizedBox(height: 12),

                        Text(
                          'Calculating road route...',

                          style: TextStyle(
                            color: Colors.white,

                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            Positioned(
              right: 16,
              bottom: 16,

              child: Column(
                children: [
                  _MapControlButton(icon: Icons.add, onPressed: onZoomIn),

                  const SizedBox(height: 8),

                  _MapControlButton(icon: Icons.remove, onPressed: onZoomOut),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// INFORMATION PANEL
// ============================================================

class _RouteInformationPanel extends StatelessWidget {
  const _RouteInformationPanel({
    required this.batteryPercentage,
    required this.batteryAvailable,
    required this.loadAvailable,
    required this.temperatureAvailable,
    required this.routeDataAvailable,
    required this.load,
    required this.temperature,
    required this.distance,
    required this.estimatedTime,
    required this.batteryRequired,
    required this.remainingBattery,
    required this.routeMode,
    required this.routeOptimized,
    required this.chargingRequired,
    required this.suggestedChargeMinutes,
    required this.targetBattery,
    required this.recommendedStation,
    required this.recommendedStationDistanceKm,
    required this.nearbyStations,
    required this.isLoadingStations,
    required this.stationError,
    required this.routeInstructions,
    required this.startPosition,
    required this.destinationPosition,
    required this.distanceToStation,
    required this.onNavigateDestination,
    required this.onNavigateStation,
  });

  final double batteryPercentage;
  final bool batteryAvailable;
  final bool loadAvailable;
  final bool temperatureAvailable;
  final bool routeDataAvailable;

  final double load;

  final double temperature;

  final double distance;

  final double estimatedTime;

  final double batteryRequired;

  final double remainingBattery;

  final String routeMode;

  final bool routeOptimized;

  final bool chargingRequired;

  final double suggestedChargeMinutes;

  final double targetBattery;

  final ChargingStation? recommendedStation;

  final double? recommendedStationDistanceKm;

  final List<ChargingStation> nearbyStations;

  final bool isLoadingStations;

  final String? stationError;

  final List<_RouteInstruction> routeInstructions;

  final LatLng startPosition;

  final LatLng destinationPosition;

  final double Function(ChargingStation station) distanceToStation;

  final VoidCallback onNavigateDestination;

  final ValueChanged<ChargingStation> onNavigateStation;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // ================================================
          // ROUTE METRICS
          // ================================================
          Wrap(
            spacing: 10,
            runSpacing: 10,

            children: [
              _MetricCard(
                label: 'Distance',

                value: routeOptimized
                    ? '${distance.toStringAsFixed(1)} km'
                    : '--',

                icon: Icons.route,
              ),

              _MetricCard(
                label: 'Travel Time',

                value: routeOptimized
                    ? '${estimatedTime.toStringAsFixed(0)} min'
                    : '--',

                icon: Icons.timer_outlined,
              ),

              _MetricCard(
                label: 'Current Battery',

                value: batteryAvailable ? '${batteryPercentage.toStringAsFixed(1)}%' : '--',

                icon: Icons.battery_full,
              ),

              _MetricCard(
                label: 'Energy Required',

                value: routeOptimized && routeDataAvailable
                    ? '${batteryRequired.toStringAsFixed(1)}%'
                    : '--',

                icon: Icons.bolt,
              ),

              _MetricCard(
                label: 'Arrival Battery',

                value: routeOptimized && routeDataAvailable
                    ? '${math.max(0, remainingBattery).toStringAsFixed(1)}%'
                    : '--',

                icon: Icons.battery_saver,
              ),

              _MetricCard(
                label: 'Vehicle Load',

                value: loadAvailable ? '${load.toStringAsFixed(2)} kg' : '--',

                icon: Icons.scale,
              ),

              _MetricCard(
                label: 'Temperature',

                value: temperatureAvailable ? '${temperature.toStringAsFixed(1)}°C' : '--',

                icon: Icons.thermostat,
              ),

              _MetricCard(
                label: 'Suggested Charge',

                value: !routeOptimized
                    ? '--'
                    : !routeDataAvailable
                        ? 'Telemetry needed'
                        : chargingRequired
                            ? (suggestedChargeMinutes.isFinite
                                ? '${suggestedChargeMinutes.ceil()} min'
                                : 'Pack capacity needed')
                            : 'Not needed',

                icon: Icons.ev_station,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ================================================
          // AI ROUTE RECOMMENDATION
          // ================================================
          _InfoCard(
            title: 'AI Recommendation',

            icon: Icons.auto_awesome,

            child: !routeOptimized
                ? const Text(
                    'Calculating route and charging recommendation...',
                    style: TextStyle(color: Color(0xFF94A3B8)),
                  )
                : !routeDataAvailable
                    ? const Text(
                        'EV-01 battery, load and temperature readings are incomplete. Route energy and charging safety cannot be verified until valid live readings are available.',
                        style: TextStyle(color: Color(0xFFFDE68A), height: 1.4),
                      )
                    : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Row(
                        children: [
                          Icon(
                            chargingRequired
                                ? Icons.ev_station
                                : Icons.check_circle,

                            color: chargingRequired
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFF22C55E),
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              chargingRequired
                                  ? 'CHARGING STOP RECOMMENDED'
                                  : 'SAFE TO REACH',

                              style: TextStyle(
                                color: chargingRequired
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFF22C55E),

                                fontSize: 18,

                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Text(
                        chargingRequired
                            ? (suggestedChargeMinutes.isFinite
                                ? 'Charge for about ${suggestedChargeMinutes.ceil()} minutes to reach approximately ${targetBattery.toStringAsFixed(0)}% before continuing the journey.'
                                : 'A charging stop is recommended, but the EV-01 pack capacity and charger power must be configured before estimating charging time.')
                            : 'Current battery level is sufficient for this route while maintaining the safety reserve.',

                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),

                          height: 1.4,
                        ),
                      ),

                      if (recommendedStation != null) ...[
                        const SizedBox(height: 10),

                        Text(
                          chargingRequired
                              ? 'Recommended station: ${recommendedStation!.name}'
                              : 'Nearest available charger: ${recommendedStation!.name}',

                          style: const TextStyle(
                            color: Color(0xFF5EEAD4),

                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        if (recommendedStationDistanceKm != null)
                          Text(
                            '${recommendedStationDistanceKm!.toStringAsFixed(2)} km away',

                            style: const TextStyle(color: Color(0xFF94A3B8)),
                          ),
                      ],
                    ],
                  ),
          ),

          const SizedBox(height: 16),

          // ================================================
          // NEARBY CHARGING STATIONS
          // ================================================
          _InfoCard(
            title: 'Nearby Charging Stations',

            icon: Icons.ev_station,

            child: isLoadingStations
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),

                      child: CircularProgressIndicator(),
                    ),
                  )
                : stationError != null
                ? Text(
                    stationError!,

                    style: const TextStyle(color: Color(0xFFFCA5A5)),
                  )
                : nearbyStations.isEmpty
                ? const Text(
                    'No nearby charging stations were returned.',

                    style: TextStyle(color: Color(0xFF94A3B8)),
                  )
                : Column(
                    children: nearbyStations
                        .take(5)
                        .map(
                          (station) => _ChargingStationRow(
                            station: station,

                            distanceKm: distanceToStation(station),

                            recommended:
                                recommendedStation != null &&
                                station.latitude ==
                                    recommendedStation!.latitude &&
                                station.longitude ==
                                    recommendedStation!.longitude,

                            onNavigate: () {
                              onNavigateStation(station);
                            },
                          ),
                        )
                        .toList(),
                  ),
          ),

          const SizedBox(height: 16),

          // ================================================
          // TURN-BY-TURN DIRECTIONS
          // ================================================
          _InfoCard(
            title: 'Route Directions',

            icon: Icons.directions,

            child: !routeOptimized
                ? const Text(
                    'Route directions will appear after route calculation.',

                    style: TextStyle(color: Color(0xFF94A3B8)),
                  )
                : routeInstructions.isEmpty
                ? const Text(
                    'Turn-by-turn directions are unavailable for the fallback route.',

                    style: TextStyle(color: Color(0xFFF59E0B)),
                  )
                : Column(
                    children: routeInstructions
                        .take(10)
                        .toList()
                        .asMap()
                        .entries
                        .map(
                          (entry) => _DirectionRow(
                            number: entry.key + 1,

                            instruction: entry.value.instruction,

                            distanceMeters: entry.value.distanceMeters,

                            durationSeconds: entry.value.durationSeconds,
                          ),
                        )
                        .toList(),
                  ),
          ),

          const SizedBox(height: 16),

          // ================================================
          // NAVIGATE
          // ================================================
          SizedBox(
            width: double.infinity,

            child: ElevatedButton.icon(
              onPressed: routeOptimized ? onNavigateDestination : null,

              icon: const Icon(Icons.navigation),

              label: const Text('Start Route Navigation'),

              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38BDF8),

                foregroundColor: Colors.white,

                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ============================================================
// CHARGING STATION ROW
// ============================================================

class _ChargingStationRow extends StatelessWidget {
  const _ChargingStationRow({
    required this.station,
    required this.distanceKm,
    required this.recommended,
    required this.onNavigate,
  });

  final ChargingStation station;

  final double distanceKm;

  final bool recommended;

  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.all(11),

      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),

        borderRadius: BorderRadius.circular(10),

        border: Border.all(
          color: recommended
              ? const Color(0xFFF59E0B)
              : const Color(0xFF334155),
        ),
      ),

      child: Row(
        children: [
          Icon(
            Icons.ev_station,

            color: recommended
                ? const Color(0xFFF59E0B)
                : const Color(0xFF5EEAD4),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  station.name,

                  maxLines: 1,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w700,
                  ),
                ),

                Text(
                  '${distanceKm.toStringAsFixed(2)} km away',

                  style: const TextStyle(
                    color: Color(0xFF94A3B8),

                    fontSize: 11,
                  ),
                ),

                if (recommended)
                  const Text(
                    'RECOMMENDED',

                    style: TextStyle(
                      color: Color(0xFFF59E0B),

                      fontSize: 9,

                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Directions',

            onPressed: onNavigate,

            icon: const Icon(Icons.directions, color: Color(0xFF5EEAD4)),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DIRECTION ROW
// ============================================================

class _DirectionRow extends StatelessWidget {
  const _DirectionRow({
    required this.number,
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final int number;

  final String instruction;

  final double distanceMeters;

  final double durationSeconds;

  String get distanceText {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
    }

    return '${distanceMeters.toStringAsFixed(0)} m';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          CircleAvatar(
            radius: 13,

            backgroundColor: const Color(0xFF14B8A6).withValues(alpha: 0.18),

            child: Text(
              '$number',

              style: const TextStyle(
                color: Color(0xFF5EEAD4),

                fontSize: 10,

                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  instruction,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  distanceText,

                  style: const TextStyle(
                    color: Color(0xFF94A3B8),

                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SMALL UI
// ============================================================

class _DropdownField extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;

  final String value;

  final List<String> items;

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,

      child: DropdownButtonFormField<String>(
        initialValue: value,

        dropdownColor: const Color(0xFF111C2E),

        style: const TextStyle(color: Colors.white),

        decoration: InputDecoration(
          labelText: label,

          filled: true,

          fillColor: const Color(0xFF0F172A),

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),

        items: items
            .map(
              (item) => DropdownMenuItem<String>(
                value: item,

                child: Text(item, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),

        onChanged: (newValue) {
          if (newValue != null) {
            onChanged(newValue);
          }
        },
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;

  final String value;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),

      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: const Color(0xFF475569)),
      ),

      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF5EEAD4)),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  label,

                  style: const TextStyle(
                    color: Color(0xFF94A3B8),

                    fontSize: 10,
                  ),
                ),

                Text(
                  value,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;

  final String value;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,

      child: Card(
        color: const Color(0xFF111C2E),

        child: Padding(
          padding: const EdgeInsets.all(13),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Icon(icon, color: const Color(0xFF5EEAD4), size: 20),

              const SizedBox(height: 8),

              Text(
                label,

                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),

              const SizedBox(height: 4),

              Text(
                value,

                overflow: TextOverflow.ellipsis,

                style: const TextStyle(
                  color: Colors.white,

                  fontSize: 16,

                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;

  final IconData icon;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF5EEAD4)),

                const SizedBox(width: 9),

                Expanded(
                  child: Text(
                    title,

                    style: const TextStyle(
                      color: Colors.white,

                      fontSize: 16,

                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 13),

            child,
          ],
        ),
      ),
    );
  }
}

class _MapMarker extends StatelessWidget {
  const _MapMarker({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;

  final IconData icon;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 145),

          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),

          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),

            borderRadius: BorderRadius.circular(999),

            border: Border.all(color: color),
          ),

          child: Text(
            label,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            style: TextStyle(
              color: color,

              fontSize: 10,

              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        const SizedBox(height: 2),

        Icon(icon, color: color, size: 30),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({required this.icon, required this.onPressed});

  final IconData icon;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF111C2E),

      borderRadius: BorderRadius.circular(10),

      child: InkWell(
        onTap: onPressed,

        borderRadius: BorderRadius.circular(10),

        child: SizedBox(
          width: 42,

          height: 42,

          child: Icon(icon, color: const Color(0xFF5EEAD4)),
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.10),

        borderRadius: BorderRadius.circular(10),

        border: Border.all(color: const Color(0xFFF59E0B)),
      ),

      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              message,

              style: const TextStyle(color: Color(0xFFFDE68A)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),

      decoration: BoxDecoration(
        color: const Color(0xFF22C55E).withValues(alpha: 0.14),

        borderRadius: BorderRadius.circular(999),
      ),

      child: const Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(Icons.sensors, color: Color(0xFF22C55E), size: 14),

          SizedBox(width: 5),

          Text(
            'LIVE',

            style: TextStyle(
              color: Color(0xFF22C55E),

              fontWeight: FontWeight.w700,

              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ROUTE RESULT
// ============================================================

class _RoadRouteResult {
  const _RoadRouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.instructions,
  });

  final List<LatLng> points;

  final double distanceMeters;

  final double durationSeconds;

  final List<_RouteInstruction> instructions;
}

// ============================================================
// ROUTE INSTRUCTION
// ============================================================

class _RouteInstruction {
  const _RouteInstruction({
    required this.instruction,
    required this.roadName,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final String instruction;

  final String roadName;

  final double distanceMeters;

  final double durationSeconds;
}
