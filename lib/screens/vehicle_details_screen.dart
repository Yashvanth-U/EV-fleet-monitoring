import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/vehicle_model.dart';

class VehicleDetailsScreen extends StatelessWidget {
  const VehicleDetailsScreen({required this.vehicle, super.key});

  final VehicleModel vehicle;

  @override
  Widget build(BuildContext context) {
    final alerts = <_AlertItemData>[
      if (vehicle.id == 'EV-03') ...[
        const _AlertItemData(
          title: 'Low Battery Warning',
          description: 'Battery level is below the recommended threshold.',
          color: Color(0xFFF59E0B),
        ),
        const _AlertItemData(
          title: 'High Battery Temperature Warning',
          description:
              'Battery temperature is elevated and should be reviewed.',
          color: Color(0xFFEF4444),
        ),
      ] else
        const _AlertItemData(
          title: 'System Healthy',
          description: 'Vehicle is operating within normal parameters.',
          color: Color(0xFF22C55E),
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF07111E),

      appBar: AppBar(
        title: Text(vehicle.id),
        backgroundColor: const Color(0xFF0F172A),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeaderCard(vehicle: vehicle),

            const SizedBox(height: 20),

            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _MetricCard(
                  label: 'Battery Health',
                  value: _batteryHealth(vehicle),
                  icon: Icons.health_and_safety_outlined,
                ),
                _MetricCard(
                  label: 'SOC',
                  value: '${vehicle.batteryPercentage}%',
                  icon: Icons.battery_full_outlined,
                ),
                _MetricCard(
                  label: 'Voltage',
                  value: _vehicleVoltage(vehicle.id),
                  icon: Icons.electric_bolt_outlined,
                ),
                _MetricCard(
                  label: 'Current',
                  value: _vehicleCurrent(vehicle.id),
                  icon: Icons.flash_on_outlined,
                ),
                _MetricCard(
                  label: 'Temperature',
                  value: '${vehicle.temperature.toStringAsFixed(0)}°C',
                  icon: Icons.thermostat_outlined,
                ),
                _MetricCard(
                  label: 'Battery Status',
                  value: vehicle.status,
                  icon: Icons.power_outlined,
                ),
              ],
            ),

            const SizedBox(height: 24),

            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _InfoCard(vehicle: vehicle)),
                      const SizedBox(width: 16),
                      Expanded(flex: 1, child: _AlertsCard(alerts: alerts)),
                    ],
                  );
                }

                return Column(
                  children: [
                    _InfoCard(vehicle: vehicle),
                    const SizedBox(height: 16),
                    _AlertsCard(alerts: alerts),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _batteryHealth(VehicleModel vehicle) {
    if (vehicle.batteryPercentage < 20 || vehicle.temperature >= 40) {
      return 'Attention';
    }

    if (vehicle.batteryPercentage < 40) {
      return 'Fair';
    }

    return 'Good';
  }

  static String _vehicleVoltage(String id) {
    switch (id) {
      case 'EV-01':
        return '48.5 V';
      case 'EV-02':
        return '50.2 V';
      case 'EV-03':
        return '46.7 V';
      case 'EV-04':
        return '48.9 V';
      default:
        return '48.0 V';
    }
  }

  static String _vehicleCurrent(String id) {
    switch (id) {
      case 'EV-01':
        return '12.4 A';
      case 'EV-02':
        return '3.2 A';
      case 'EV-03':
        return '19.5 A';
      case 'EV-04':
        return '13.0 A';
      default:
        return '0.0 A';
    }
  }
}

// ============================================================
// HEADER
// ============================================================

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.vehicle});

  final VehicleModel vehicle;

  @override
  Widget build(BuildContext context) {
    final batteryColor = vehicle.batteryPercentage < 25
        ? const Color(0xFFEF4444)
        : vehicle.batteryPercentage < 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFF22C55E);

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.id,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Current operating status: ${vehicle.status}',
                        style: const TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ),

                _StatusBadge(status: vehicle.status),
              ],
            ),

            const SizedBox(height: 18),

            LinearProgressIndicator(
              value: (vehicle.batteryPercentage / 100).clamp(0.0, 1.0),
              minHeight: 10,
              borderRadius: BorderRadius.circular(999),
              backgroundColor: const Color(0xFF1E293B),
              valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
            ),

            const SizedBox(height: 8),

            Text(
              'Battery level: ${vehicle.batteryPercentage}%',
              style: TextStyle(
                color: batteryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// METRIC CARD
// ============================================================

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
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFF14B8A6)),

              const SizedBox(height: 10),

              Text(label, style: const TextStyle(color: Color(0xFF94A3B8))),

              const SizedBox(height: 4),

              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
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

// ============================================================
// VEHICLE INFORMATION + MAP
// ============================================================

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.vehicle});

  final VehicleModel vehicle;

  LatLng _getVehicleLocation() {
    switch (vehicle.id) {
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

  String _currentLocationName() {
    switch (vehicle.id) {
      case 'EV-01':
        return 'Bengaluru';

      case 'EV-02':
        return 'Bengaluru Charging Area';

      case 'EV-03':
        return 'Chikkaballapur';

      case 'EV-04':
        return 'Devanahalli';

      default:
        return vehicle.locationStatus;
    }
  }

  String _speedValue() {
    switch (vehicle.id) {
      case 'EV-01':
        return '42 km/h';

      case 'EV-02':
        return '0 km/h';

      case 'EV-03':
        return '35 km/h';

      case 'EV-04':
        return '46 km/h';

      default:
        return '0 km/h';
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = _getVehicleLocation();

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vehicle Information',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 16),

            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _InfoTile(label: 'Vehicle ID', value: vehicle.id),

                _InfoTile(label: 'Speed', value: _speedValue()),

                _InfoTile(
                  label: 'Load',
                  value: '${vehicle.load.toStringAsFixed(1)} kg',
                ),

                _InfoTile(label: 'Status', value: vehicle.status),

                _InfoTile(label: 'Location', value: vehicle.locationStatus),

                _InfoTile(
                  label: 'Latitude',
                  value: location.latitude.toStringAsFixed(4),
                ),

                _InfoTile(
                  label: 'Longitude',
                  value: location.longitude.toStringAsFixed(4),
                ),

                _InfoTile(
                  label: 'Current location',
                  value: _currentLocationName(),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                const Icon(Icons.map_outlined, color: Color(0xFF14B8A6)),
                const SizedBox(width: 8),
                const Text(
                  'Vehicle Location Map',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                _MapBadge(text: vehicle.id),
              ],
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 320,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: location,
                    initialZoom: 14,
                    minZoom: 3,
                    maxZoom: 18,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.ev_fleet_monitoring',
                    ),

                    MarkerLayer(
                      markers: [
                        Marker(
                          point: location,
                          width: 110,
                          height: 80,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF14B8A6),
                                  ),
                                ),
                                child: Text(
                                  vehicle.id,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.location_on,
                                color: Color(0xFF14B8A6),
                                size: 42,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFF5EEAD4),
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${vehicle.id} • '
                    '${location.latitude.toStringAsFixed(4)}, '
                    '${location.longitude.toStringAsFixed(4)} • '
                    '${_currentLocationName()}',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ALERTS
// ============================================================

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.alerts});

  final List<_AlertItemData> alerts;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF5EEAD4),
                ),
                SizedBox(width: 8),
                Text(
                  'Alerts',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            ...alerts.map((alert) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: alert.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: alert.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title,
                        style: TextStyle(
                          color: alert.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.description,
                        style: const TextStyle(color: Color(0xFFCBD5E1)),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// INFO TILE
// ============================================================

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8))),

          const SizedBox(height: 4),

          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// ============================================================
// MAP BADGE
// ============================================================

class _MapBadge extends StatelessWidget {
  const _MapBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF14B8A6).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF14B8A6).withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.gps_fixed, color: Color(0xFF5EEAD4), size: 13),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF5EEAD4),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ALERT MODEL
// ============================================================

class _AlertItemData {
  const _AlertItemData({
    required this.title,
    required this.description,
    required this.color,
  });

  final String title;
  final String description;
  final Color color;
}
