import 'package:flutter/material.dart';

import '../models/ev_sensor_data.dart';
import '../models/vehicle_model.dart';
import '../services/ev_data_service.dart';
import '../widgets/app_navigation_shell.dart';
import 'vehicle_details_screen.dart';

class VehiclesScreen extends StatefulWidget {
  static const String routeName = '/vehicles';

  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final EvDataService _evDataService = EvDataService();

  late final Stream<EvSensorData> _sensorStream;

  final TextEditingController _searchController = TextEditingController();

  String selectedStatus = 'All';
  String selectedSort = 'Vehicle ID';
  String searchText = '';

  @override
  void initState() {
    super.initState();

    _sensorStream = _evDataService.getSensorStream();

    _searchController.addListener(() {
      setState(() {
        searchText = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // PHYSICAL LOAD CONVERSION
  // ============================================================

  double _physicalLoad(double rawLoad) {
    // ESP32 sends calibrated kilograms; reject values outside the 10 kg prototype range.
    if (rawLoad.abs() > 10) return 0;
    return rawLoad.abs().clamp(0.0, 10.0).toDouble();
  }

  // ============================================================
  // VEHICLE DATA
  // ============================================================

  List<_VehicleViewData> _buildVehicles(EvSensorData? liveData) {
    final ev01DocumentExists = liveData?.vehicleId == 'EV-01' &&
        (liveData?.documentExists ?? false);
    final batteryValid = ev01DocumentExists && (liveData?.batteryPercentageValid ?? false);
    final temperatureValid = ev01DocumentExists && (liveData?.temperatureValid ?? false);
    final loadValid = ev01DocumentExists && (liveData?.loadValid ?? false);
    final speedValid = ev01DocumentExists && (liveData?.speedValid ?? false);

    return [
      _VehicleViewData(
        vehicle: VehicleModel(
          id: 'EV-01',
          status: !ev01DocumentExists
              ? 'Telemetry Missing'
              : (liveData?.isStale ?? false)
                  ? 'Stale Data'
                  : !(liveData?.freshnessKnown ?? false)
                      ? 'Freshness Unknown'
                      : 'Connected',
          batteryPercentage: batteryValid ? (liveData?.batteryPercentage ?? 0).round() : 0,
          temperature: temperatureValid ? (liveData?.temperature ?? 0) : 0,
          load: loadValid ? _physicalLoad(liveData?.load ?? 0) : 0,
          locationStatus: ev01DocumentExists ? (liveData?.location ?? 'Unknown') : 'Live telemetry unavailable',
        ),
        speed: speedValid ? (liveData?.speed ?? 0) : 0,
        live: ev01DocumentExists,
      ),
      _VehicleViewData(
        vehicle: const VehicleModel(
          id: 'EV-02', status: 'Charging', batteryPercentage: 36,
          temperature: 29, load: 0.0, locationStatus: 'Charging Station',
        ),
        speed: 0, live: false,
      ),
      _VehicleViewData(
        vehicle: const VehicleModel(
          id: 'EV-03', status: 'Warning', batteryPercentage: 18,
          temperature: 42, load: 9.6, locationStatus: 'Chikkaballapur',
        ),
        speed: 35, live: false,
      ),
      _VehicleViewData(
        vehicle: const VehicleModel(
          id: 'EV-04', status: 'Active', batteryPercentage: 74,
          temperature: 30, load: 6.8, locationStatus: 'Devanahalli',
        ),
        speed: 46, live: false,
      ),
    ];
  }

  // ============================================================
  // FILTER + SORT
  // ============================================================

  List<_VehicleViewData> _filteredVehicles(List<_VehicleViewData> vehicles) {
    final filtered = vehicles.where((item) {
      final vehicle = item.vehicle;

      final searchMatch =
          searchText.isEmpty ||
          vehicle.id.toLowerCase().contains(searchText) ||
          vehicle.locationStatus.toLowerCase().contains(searchText);

      final statusMatch =
          selectedStatus == 'All' || vehicle.status == selectedStatus;

      return searchMatch && statusMatch;
    }).toList();

    switch (selectedSort) {
      case 'Battery':
        filtered.sort(
          (a, b) => a.vehicle.batteryPercentage.compareTo(
            b.vehicle.batteryPercentage,
          ),
        );
        break;

      case 'Temperature':
        filtered.sort(
          (a, b) => b.vehicle.temperature.compareTo(a.vehicle.temperature),
        );
        break;

      case 'Load':
        filtered.sort((a, b) => b.vehicle.load.compareTo(a.vehicle.load));
        break;

      case 'Speed':
        filtered.sort((a, b) => b.speed.compareTo(a.speed));
        break;

      case 'Vehicle ID':
      default:
        filtered.sort((a, b) => a.vehicle.id.compareTo(b.vehicle.id));
    }

    return filtered;
  }

  // ============================================================
  // HEALTH
  // ============================================================

  double _vehicleHealth(VehicleModel vehicle) {
    double score = 100;

    if (vehicle.batteryPercentage < 25) {
      score -= 30;
    } else if (vehicle.batteryPercentage < 50) {
      score -= 12;
    }

    if (vehicle.temperature >= 40) {
      score -= 25;
    } else if (vehicle.temperature >= 35) {
      score -= 8;
    }

    if (vehicle.load >= 9) {
      score -= 25;
    } else if (vehicle.load >= 7) {
      score -= 10;
    }

    return score.clamp(0.0, 100.0);
  }

  String _healthText(VehicleModel vehicle) {
    final score = _vehicleHealth(vehicle);

    if (score >= 85) {
      return 'Excellent';
    }

    if (score >= 70) {
      return 'Healthy';
    }

    if (score >= 50) {
      return 'Attention';
    }

    return 'Critical';
  }

  Color _healthColor(VehicleModel vehicle) {
    final score = _vehicleHealth(vehicle);

    if (score >= 85) {
      return const Color(0xFF22C55E);
    }

    if (score >= 70) {
      return const Color(0xFF38BDF8);
    }

    if (score >= 50) {
      return const Color(0xFFF59E0B);
    }

    return const Color(0xFFEF4444);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EvSensorData>(
      stream: _sensorStream,
      builder: (context, snapshot) {
        final liveData = snapshot.data;

        final allVehicles = _buildVehicles(liveData);

        final vehicles = _filteredVehicles(allVehicles);

        final activeCount = allVehicles
            .where((item) => item.vehicle.status == 'Active')
            .length;

        final chargingCount = allVehicles
            .where((item) => item.vehicle.status == 'Charging')
            .length;

        final attentionCount = allVehicles
            .where((item) => _vehicleHealth(item.vehicle) < 70)
            .length;

        return AppNavigationShell(
          selectedIndex: 1,
          title: 'Fleet Vehicles',
          subtitle: 'Search, filter and monitor all electric vehicles',

          onNavigationSelected: (index) {
            switch (index) {
              case 0:
                Navigator.of(context).pushReplacementNamed('/dashboard');
                break;

              case 1:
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
                Navigator.of(
                  context,
                ).pushReplacementNamed('/route-optimization');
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
                Navigator.of(context).pushReplacementNamed('/login');
                break;
            }
          },

          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _VehiclesHeader(
                  liveConnected: liveData != null,
                  total: allVehicles.length,
                  active: activeCount,
                  charging: chargingCount,
                  attention: attentionCount,
                ),

                const SizedBox(height: 14),

                _SearchFilterBar(
                  searchController: _searchController,
                  selectedStatus: selectedStatus,
                  selectedSort: selectedSort,
                  onStatusChanged: (value) {
                    setState(() {
                      selectedStatus = value;
                    });
                  },
                  onSortChanged: (value) {
                    setState(() {
                      selectedSort = value;
                    });
                  },
                  onClearPressed: () {
                    setState(() {
                      _searchController.clear();

                      selectedStatus = 'All';

                      selectedSort = 'Vehicle ID';
                    });
                  },
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Text(
                      '${vehicles.length} vehicle${vehicles.length == 1 ? '' : 's'} found',
                      style: const TextStyle(color: Color(0xFF94A3B8)),
                    ),

                    const Spacer(),

                    if (liveData != null)
                      const _LiveStatusBadge(
                        text: 'EV-01 LIVE',
                        color: Color(0xFF22C55E),
                        icon: Icons.sensors,
                      ),
                  ],
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: vehicles.isEmpty
                      ? const _NoVehiclesFound()
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 900) {
                              return _VehiclesTable(
                                vehicles: vehicles,
                                healthCalculator: _vehicleHealth,
                                healthText: _healthText,
                                healthColor: _healthColor,
                              );
                            }

                            return ListView.separated(
                              itemCount: vehicles.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final item = vehicles[index];

                                return _VehicleListCard(
                                  item: item,
                                  health: _vehicleHealth(item.vehicle),
                                  healthText: _healthText(item.vehicle),
                                  healthColor: _healthColor(item.vehicle),
                                );
                              },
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
// TOP HEADER
// ============================================================

class _VehiclesHeader extends StatelessWidget {
  const _VehiclesHeader({
    required this.liveConnected,
    required this.total,
    required this.active,
    required this.charging,
    required this.attention,
  });

  final bool liveConnected;
  final int total;
  final int active;
  final int charging;
  final int attention;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 850;

            final heading = const Row(
              children: [
                Icon(
                  Icons.electric_car_outlined,
                  color: Color(0xFF5EEAD4),
                  size: 28,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fleet Vehicle Manager',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Monitor battery, load, temperature, speed, location and vehicle health',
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
                _LiveStatusBadge(
                  text: '$total TOTAL',
                  color: const Color(0xFF38BDF8),
                  icon: Icons.directions_car,
                ),

                _LiveStatusBadge(
                  text: '$active ACTIVE',
                  color: const Color(0xFF22C55E),
                  icon: Icons.check_circle_outline,
                ),

                _LiveStatusBadge(
                  text: '$charging CHARGING',
                  color: const Color(0xFF5EEAD4),
                  icon: Icons.battery_charging_full_outlined,
                ),

                _LiveStatusBadge(
                  text: '$attention ATTENTION',
                  color: const Color(0xFFF59E0B),
                  icon: Icons.warning_amber_rounded,
                ),

                _LiveStatusBadge(
                  text: liveConnected ? 'LIVE DATA' : 'DEMO DATA',
                  color: liveConnected
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF38BDF8),
                  icon: liveConnected ? Icons.sensors : Icons.science_outlined,
                ),
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 12), badges],
              );
            }

            return Row(
              children: [
                Expanded(child: heading),

                const SizedBox(width: 20),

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
// SEARCH + FILTER BAR
// ============================================================

class _SearchFilterBar extends StatelessWidget {
  const _SearchFilterBar({
    required this.searchController,
    required this.selectedStatus,
    required this.selectedSort,
    required this.onStatusChanged,
    required this.onSortChanged,
    required this.onClearPressed,
  });

  final TextEditingController searchController;

  final String selectedStatus;
  final String selectedSort;

  final ValueChanged<String> onStatusChanged;

  final ValueChanged<String> onSortChanged;

  final VoidCallback onClearPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final search = TextField(
              controller: searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search EV-01, EV-03, Bengaluru...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: searchController.clear,
                        icon: const Icon(Icons.close),
                      ),
              ),
            );

            final controls = Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedStatus,
                    dropdownColor: const Color(0xFF111C2E),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All')),
                      DropdownMenuItem(value: 'Active', child: Text('Active')),
                      DropdownMenuItem(
                        value: 'Charging',
                        child: Text('Charging'),
                      ),
                      DropdownMenuItem(
                        value: 'Warning',
                        child: Text('Warning'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        onStatusChanged(value);
                      }
                    },
                  ),
                ),

                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedSort,
                    dropdownColor: const Color(0xFF111C2E),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Sort By',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Vehicle ID',
                        child: Text('Vehicle ID'),
                      ),
                      DropdownMenuItem(
                        value: 'Battery',
                        child: Text('Battery'),
                      ),
                      DropdownMenuItem(
                        value: 'Temperature',
                        child: Text('Temperature'),
                      ),
                      DropdownMenuItem(value: 'Load', child: Text('Load')),
                      DropdownMenuItem(value: 'Speed', child: Text('Speed')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        onSortChanged(value);
                      }
                    },
                  ),
                ),

                OutlinedButton.icon(
                  onPressed: onClearPressed,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('Clear'),
                ),
              ],
            );

            if (constraints.maxWidth >= 800) {
              return Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 12),
                  controls,
                ],
              );
            }

            return Column(
              children: [
                search,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: controls),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// DESKTOP TABLE
// ============================================================

class _VehiclesTable extends StatelessWidget {
  const _VehiclesTable({
    required this.vehicles,
    required this.healthCalculator,
    required this.healthText,
    required this.healthColor,
  });

  final List<_VehicleViewData> vehicles;

  final double Function(VehicleModel vehicle) healthCalculator;

  final String Function(VehicleModel vehicle) healthText;

  final Color Function(VehicleModel vehicle) healthColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFF0F172A)),
          headingTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          dataTextStyle: const TextStyle(color: Color(0xFFCBD5E1)),
          columns: const [
            DataColumn(label: Text('Vehicle')),
            DataColumn(label: Text('Mode')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Battery')),
            DataColumn(label: Text('Temp')),
            DataColumn(label: Text('Load')),
            DataColumn(label: Text('Speed')),
            DataColumn(label: Text('Health')),
            DataColumn(label: Text('Location')),
            DataColumn(label: Text('Action')),
          ],
          rows: vehicles.map((item) {
            final vehicle = item.vehicle;

            final health = healthCalculator(vehicle);

            final healthLabel = healthText(vehicle);

            final healthColour = healthColor(vehicle);

            return DataRow(
              cells: [
                DataCell(
                  Text(
                    vehicle.id,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                DataCell(
                  _LiveStatusBadge(
                    text: item.live ? 'LIVE' : 'DEMO',
                    color: item.live
                        ? const Color(0xFF22C55E)
                        : const Color(0xFF38BDF8),
                    icon: item.live ? Icons.sensors : Icons.science_outlined,
                  ),
                ),

                DataCell(_StatusBadge(status: vehicle.status)),

                DataCell(
                  SizedBox(
                    width: 105,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(
                          value: (vehicle.batteryPercentage / 100).clamp(
                            0.0,
                            1.0,
                          ),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(999),
                          backgroundColor: const Color(0xFF1E293B),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _batteryColor(vehicle.batteryPercentage),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${vehicle.batteryPercentage}%'),
                      ],
                    ),
                  ),
                ),

                DataCell(
                  Text(
                    '${vehicle.temperature.toStringAsFixed(1)}°C',
                    style: TextStyle(
                      color: vehicle.temperature >= 40
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFCBD5E1),
                      fontWeight: vehicle.temperature >= 40
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ),

                DataCell(
                  Text(
                    '${vehicle.load.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      color: vehicle.load >= 9
                          ? const Color(0xFFEF4444)
                          : vehicle.load >= 7
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFCBD5E1),
                      fontWeight: vehicle.load >= 7
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ),

                DataCell(Text('${item.speed.toStringAsFixed(0)} km/h')),

                DataCell(
                  _HealthBadge(
                    label: healthLabel,
                    percentage: health,
                    color: healthColour,
                  ),
                ),

                DataCell(Text(vehicle.locationStatus)),

                DataCell(
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              VehicleDetailsScreen(vehicle: vehicle),
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('View Details'),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ============================================================
// MOBILE CARD
// ============================================================

class _VehicleListCard extends StatelessWidget {
  const _VehicleListCard({
    required this.item,
    required this.health,
    required this.healthText,
    required this.healthColor,
  });

  final _VehicleViewData item;

  final double health;
  final String healthText;
  final Color healthColor;

  @override
  Widget build(BuildContext context) {
    final vehicle = item.vehicle;

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  color: Color(0xFF5EEAD4),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    vehicle.id,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                _LiveStatusBadge(
                  text: item.live ? 'LIVE' : 'DEMO',
                  color: item.live
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF38BDF8),
                  icon: item.live ? Icons.sensors : Icons.science_outlined,
                ),

                const SizedBox(width: 7),

                _StatusBadge(status: vehicle.status),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Battery: ${vehicle.batteryPercentage}%',
                        style: const TextStyle(color: Colors.white),
                      ),

                      const SizedBox(height: 6),

                      LinearProgressIndicator(
                        value: (vehicle.batteryPercentage / 100).clamp(
                          0.0,
                          1.0,
                        ),
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(999),
                        backgroundColor: const Color(0xFF1E293B),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _batteryColor(vehicle.batteryPercentage),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                _HealthBadge(
                  label: healthText,
                  percentage: health,
                  color: healthColor,
                ),
              ],
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 9,
              runSpacing: 8,
              children: [
                _InfoChip(
                  'Temp',
                  '${vehicle.temperature.toStringAsFixed(1)}°C',
                ),

                _InfoChip('Load', '${vehicle.load.toStringAsFixed(1)} kg'),

                _InfoChip('Speed', '${item.speed.toStringAsFixed(0)} km/h'),

                _InfoChip('Location', vehicle.locationStatus),
              ],
            ),

            const SizedBox(height: 14),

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
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STATUS
// ============================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color color;

    switch (status) {
      case 'Active':
        color = const Color(0xFF22C55E);
        break;

      case 'Charging':
        color = const Color(0xFF38BDF8);
        break;

      case 'Warning':
        color = const Color(0xFFF59E0B);
        break;

      default:
        color = const Color(0xFF94A3B8);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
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
// HEALTH
// ============================================================

class _HealthBadge extends StatelessWidget {
  const _HealthBadge({
    required this.label,
    required this.percentage,
    required this.color,
  });

  final String label;
  final double percentage;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${percentage.toStringAsFixed(0)}% $label',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ============================================================
// LIVE / DEMO BADGE
// ============================================================

class _LiveStatusBadge extends StatelessWidget {
  const _LiveStatusBadge({
    required this.text,
    required this.color,
    required this.icon,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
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
// INFO CHIP
// ============================================================

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
          ),

          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// EMPTY SEARCH RESULT
// ============================================================

class _NoVehiclesFound extends StatelessWidget {
  const _NoVehiclesFound();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_outlined, color: Color(0xFF64748B), size: 58),

          SizedBox(height: 12),

          Text(
            'No vehicles found',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),

          SizedBox(height: 5),

          Text(
            'Try changing the search text or status filter.',
            style: TextStyle(color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BATTERY COLOR
// ============================================================

Color _batteryColor(int percentage) {
  if (percentage < 25) {
    return const Color(0xFFEF4444);
  }

  if (percentage < 50) {
    return const Color(0xFFF59E0B);
  }

  return const Color(0xFF22C55E);
}

// ============================================================
// INTERNAL VEHICLE DATA
// ============================================================

class _VehicleViewData {
  const _VehicleViewData({
    required this.vehicle,
    required this.speed,
    required this.live,
  });

  final VehicleModel vehicle;
  final double speed;
  final bool live;
}
