import 'package:flutter/material.dart';

import '../../models/ev_sensor_data.dart';
import '../../services/ev_data_service.dart';
import '../../services/session_service.dart';
import '../../widgets/user_navigation_shell.dart';

class UserDashboardScreen extends StatefulWidget {
  const UserDashboardScreen({super.key});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  final EvDataService _evDataService = EvDataService();

  late final String _vehicleId;
  late final Stream<EvSensorData> _sensorStream;

  @override
  void initState() {
    super.initState();

    _vehicleId = SessionService.instance.assignedVehicleId;

    _sensorStream = _evDataService.getSensorStream(vehicleId: _vehicleId);
  }

  void _openPage(BuildContext context, String route) {
    final currentRoute = ModalRoute.of(context)?.settings.name;

    if (currentRoute == route) {
      return;
    }

    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return UserNavigationShell(
      selectedIndex: 0,
      child: Scaffold(
        backgroundColor: const Color(0xFF07111F),

        // ======================================================
        // APP BAR
        // ======================================================
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D1828),
          elevation: 0,

          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My EV Dashboard',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              Text(
                _vehicleId,
                style: const TextStyle(color: Color(0xFF00D6B4), fontSize: 12),
              ),
            ],
          ),

          actions: [
            IconButton(
              tooltip: 'Alerts',
              onPressed: () {
                _openPage(context, '/alerts');
              },
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
              ),
            ),

            const SizedBox(width: 4),

            Tooltip(
              message: 'My Settings',
              child: InkWell(
                borderRadius: BorderRadius.circular(50),
                onTap: () {
                  _openPage(context, '/settings');
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: CircleAvatar(
                    backgroundColor: Color(0xFF00D6B4),
                    child: Icon(Icons.person, color: Color(0xFF07111F)),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 16),
          ],
        ),

        // ======================================================
        // REAL-TIME FIREBASE DATA
        // ======================================================
        body: StreamBuilder<EvSensorData>(
          stream: _sensorStream,
          builder: (context, snapshot) {
            // ==================================================
            // FIREBASE ERROR
            // ==================================================
            if (snapshot.hasError) {
              return _DashboardError(
                message: 'Unable to read Firebase data.\n${snapshot.error}',
              );
            }

            // ==================================================
            // WAITING FOR FIREBASE
            // ==================================================
            if (!snapshot.hasData) {
              return const _DashboardLoading();
            }

            final data = snapshot.data!;

            return _DashboardBody(
              data: data,
              vehicleId: _vehicleId,
              onOpenPage: (route) {
                _openPage(context, route);
              },
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// DASHBOARD BODY
// ============================================================

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.data,
    required this.vehicleId,
    required this.onOpenPage,
  });

  final EvSensorData data;
  final String vehicleId;
  final ValueChanged<String> onOpenPage;

  @override
  Widget build(BuildContext context) {
    final battery = data.batteryPercentage;
    final temperature = data.temperature;
    final load = _physicalLoad(data.load);
    final speed = data.speed;

    final batteryStatus = _batteryCondition(battery);

    final temperatureStatus = _temperatureCondition(temperature);

    final loadStatus = _loadCondition(load);

    final speedStatus = speed > 1 ? 'Moving' : 'Stopped';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =================================================
            // WELCOME
            // =================================================
            _WelcomeCard(vehicleId: vehicleId, dataSource: data.dataSource),

            const SizedBox(height: 20),

            // =================================================
            // VEHICLE OVERVIEW
            // =================================================
            const Text(
              'Vehicle Overview',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 700;

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Battery',
                          value: '${battery.toStringAsFixed(0)}%',
                          subtitle: batteryStatus,
                          icon: Icons.battery_5_bar_rounded,
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: _MetricCard(
                          title: 'Temperature',
                          value: '${temperature.toStringAsFixed(1)}°C',
                          subtitle: temperatureStatus,
                          icon: Icons.thermostat_rounded,
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: _MetricCard(
                          title: 'Load',
                          value: '${load.toStringAsFixed(2)} kg',
                          subtitle: loadStatus,
                          icon: Icons.scale_rounded,
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: _MetricCard(
                          title: 'Speed',
                          value: '${speed.toStringAsFixed(1)} km/h',
                          subtitle: speedStatus,
                          icon: Icons.speed_rounded,
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            title: 'Battery',
                            value: '${battery.toStringAsFixed(0)}%',
                            subtitle: batteryStatus,
                            icon: Icons.battery_5_bar_rounded,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _MetricCard(
                            title: 'Temperature',
                            value: '${temperature.toStringAsFixed(1)}°C',
                            subtitle: temperatureStatus,
                            icon: Icons.thermostat_rounded,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            title: 'Load',
                            value: '${load.toStringAsFixed(2)} kg',
                            subtitle: loadStatus,
                            icon: Icons.scale_rounded,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _MetricCard(
                            title: 'Speed',
                            value: '${speed.toStringAsFixed(1)} km/h',
                            subtitle: speedStatus,
                            icon: Icons.speed_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // =================================================
            // FOUR TEMPERATURE SENSORS
            // =================================================
            const Text(
              'Battery Temperatures',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _TemperaturePanel(
              temperature1: data.temperature1,
              temperature2: data.temperature2,
              temperature3: data.temperature3,
              temperature4: data.temperature4,
            ),

            const SizedBox(height: 24),

            // =================================================
            // MY VEHICLE
            // =================================================
            const Text(
              'My Vehicle',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _VehicleCard(vehicleId: vehicleId, data: data, load: load),

            const SizedBox(height: 24),

            // =================================================
            // QUICK ACCESS
            // =================================================
            const Text(
              'Quick Access',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _QuickAccessGrid(onOpenPage: onOpenPage),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  static double _physicalLoad(double rawLoad) {
    // ESP32 sends calibrated kilograms; accept the 10 kg prototype range only.
    if (rawLoad.abs() > 10) return 0;
    return rawLoad.abs().clamp(0.0, 10.0).toDouble();
  }

  static String _batteryCondition(double battery) {
    if (battery <= 0) {
      return 'No reading';
    }

    if (battery < 20) {
      return 'Critical';
    }

    if (battery < 40) {
      return 'Low';
    }

    return 'Normal';
  }

  static String _temperatureCondition(double temperature) {
    if (temperature <= 0) {
      return 'No reading';
    }

    if (temperature >= 45) {
      return 'Overheating';
    }

    if (temperature >= 40) {
      return 'High';
    }

    return 'Normal';
  }

  static String _loadCondition(double load) {
    if (load > 9) {
      return 'Overload';
    }

    if (load >= 7) {
      return 'High load';
    }

    return 'Within limit';
  }
}

// ============================================================
// LOADING
// ============================================================

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF00D6B4)),
          SizedBox(height: 16),
          Text(
            'Connecting to Firebase...',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ERROR
// ============================================================

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: Colors.redAccent,
              size: 52,
            ),

            const SizedBox(height: 16),

            const Text(
              'Firebase Connection Error',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// WELCOME CARD
// ============================================================

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.vehicleId, required this.dataSource});

  final String vehicleId;
  final String dataSource;

  @override
  Widget build(BuildContext context) {
    final isFirebase = dataSource.toUpperCase() != 'OFFLINE';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123B46), Color(0xFF0D2231)],
        ),

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: const Color(0xFF00D6B4).withValues(alpha: 0.30),
        ),
      ),

      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFF00D6B4),
            child: Icon(
              Icons.electric_car_rounded,
              color: Color(0xFF07111F),
              size: 30,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome to your EV',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Monitor $vehicleId battery, temperature, load and location.',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),

            decoration: BoxDecoration(
              color: isFirebase
                  ? const Color(0xFF00D6B4).withValues(alpha: 0.12)
                  : Colors.redAccent.withValues(alpha: 0.12),

              borderRadius: BorderRadius.circular(20),
            ),

            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isFirebase ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 14,
                  color: isFirebase
                      ? const Color(0xFF00D6B4)
                      : Colors.redAccent,
                ),

                const SizedBox(width: 5),

                Text(
                  isFirebase ? 'LIVE' : 'OFFLINE',
                  style: TextStyle(
                    color: isFirebase
                        ? const Color(0xFF00D6B4)
                        : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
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
// TEMPERATURE PANEL
// ============================================================

class _TemperaturePanel extends StatelessWidget {
  const _TemperaturePanel({
    required this.temperature1,
    required this.temperature2,
    required this.temperature3,
    required this.temperature4,
  });

  final double temperature1;
  final double temperature2;
  final double temperature3;
  final double temperature4;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: const Color(0xFF101B2B),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),

      child: Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          _TemperatureItem(label: 'Sensor 1', value: temperature1),

          _TemperatureItem(label: 'Sensor 2', value: temperature2),

          _TemperatureItem(label: 'Sensor 3', value: temperature3),

          _TemperatureItem(label: 'Sensor 4', value: temperature4),
        ],
      ),
    );
  }
}

class _TemperatureItem extends StatelessWidget {
  const _TemperatureItem({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final isHigh = value >= 45;

    return Container(
      width: 135,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFF0D1828),
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.thermostat_rounded,
            color: isHigh ? Colors.redAccent : const Color(0xFF00D6B4),
          ),

          const SizedBox(height: 8),

          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),

          const SizedBox(height: 4),

          Text(
            '${value.toStringAsFixed(1)}°C',
            style: TextStyle(
              color: isHigh ? Colors.redAccent : Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// VEHICLE CARD
// ============================================================

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicleId,
    required this.data,
    required this.load,
  });

  final String vehicleId;
  final EvSensorData data;
  final double load;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: const Color(0xFF101B2B),

        borderRadius: BorderRadius.circular(18),

        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.electric_car,
                color: Color(0xFF00D6B4),
                size: 32,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicleId,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      data.location,
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ],
                ),
              ),

              _StatusBadge(status: data.status),
            ],
          ),

          const SizedBox(height: 20),

          const Divider(color: Colors.white12),

          const SizedBox(height: 14),

          Wrap(
            spacing: 28,
            runSpacing: 18,
            children: [
              _VehicleInfo(
                label: 'Battery',
                value: '${data.batteryPercentage.toStringAsFixed(0)}%',
              ),

              _VehicleInfo(
                label: 'Temperature',
                value: '${data.temperature.toStringAsFixed(1)}°C',
              ),

              _VehicleInfo(
                label: 'Load',
                value: '${load.toStringAsFixed(2)} kg',
              ),

              _VehicleInfo(
                label: 'Speed',
                value: '${data.speed.toStringAsFixed(1)} km/h',
              ),

              _VehicleInfo(
                label: 'Voltage',
                value: '${data.voltage.toStringAsFixed(2)} V',
              ),

              _VehicleInfo(
                label: 'Current',
                value: '${data.current.toStringAsFixed(2)} A',
              ),

              _VehicleInfo(
                label: 'Power',
                value: '${data.power.toStringAsFixed(2)} W',
              ),

              _VehicleInfo(
                label: 'Latitude',
                value: data.latitude.toStringAsFixed(5),
              ),

              _VehicleInfo(
                label: 'Longitude',
                value: data.longitude.toStringAsFixed(5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// QUICK ACCESS GRID
// ============================================================

class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({required this.onOpenPage});

  final ValueChanged<String> onOpenPage;

  static const List<_QuickItem> items = [
    _QuickItem(
      title: 'Live Location',
      subtitle: 'Track my EV',
      icon: Icons.location_on_rounded,
      route: '/tracking',
    ),

    _QuickItem(
      title: 'Battery',
      subtitle: 'Battery condition',
      icon: Icons.battery_charging_full_rounded,
      route: '/battery',
    ),

    _QuickItem(
      title: 'Load',
      subtitle: 'Check vehicle load',
      icon: Icons.scale_rounded,
      route: '/load-monitoring',
    ),

    _QuickItem(
      title: 'Route & Charging',
      subtitle: 'Plan your journey',
      icon: Icons.alt_route_rounded,
      route: '/route-optimization',
    ),

    _QuickItem(
      title: 'Alerts',
      subtitle: 'Safety notifications',
      icon: Icons.warning_amber_rounded,
      route: '/alerts',
    ),

    _QuickItem(
      title: 'Analytics',
      subtitle: 'My EV performance',
      icon: Icons.analytics_outlined,
      route: '/analytics',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 3;

        if (constraints.maxWidth < 600) {
          crossAxisCount = 1;
        } else if (constraints.maxWidth < 900) {
          crossAxisCount = 2;
        }

        return GridView.builder(
          shrinkWrap: true,

          physics: const NeverScrollableScrollPhysics(),

          itemCount: items.length,

          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,

            crossAxisSpacing: 14,

            mainAxisSpacing: 14,

            childAspectRatio: 2.3,
          ),

          itemBuilder: (context, index) {
            final item = items[index];

            return _QuickAccessCard(
              item: item,
              onTap: () {
                onOpenPage(item.route);
              },
            );
          },
        );
      },
    );
  }
}

// ============================================================
// QUICK ACCESS CARD
// ============================================================

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({required this.item, required this.onTap});

  final _QuickItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: onTap,

        borderRadius: BorderRadius.circular(16),

        child: Ink(
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color: const Color(0xFF101B2B),

            borderRadius: BorderRadius.circular(16),

            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),

          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color: const Color(0xFF00D6B4).withValues(alpha: 0.12),

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Icon(item.icon, color: const Color(0xFF00D6B4)),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      item.title,

                      maxLines: 1,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        color: Colors.white,

                        fontWeight: FontWeight.bold,

                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      item.subtitle,

                      maxLines: 1,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        color: Colors.white54,

                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white38,
                size: 15,
              ),
            ],
          ),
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
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: const Color(0xFF101B2B),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(icon, color: const Color(0xFF00D6B4), size: 27),

          const SizedBox(height: 14),

          Text(
            title,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),

          const SizedBox(height: 5),

          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF00D6B4), fontSize: 12),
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
    final normalized = status.toUpperCase();

    final isNormal = normalized == 'ACTIVE';

    final color = isNormal ? const Color(0xFF00D6B4) : Colors.orangeAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        normalized,

        style: TextStyle(
          color: color,

          fontWeight: FontWeight.bold,

          fontSize: 11,
        ),
      ),
    );
  }
}

// ============================================================
// VEHICLE INFO
// ============================================================

class _VehicleInfo extends StatelessWidget {
  const _VehicleInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 125,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            label,

            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),

          const SizedBox(height: 5),

          Text(
            value,

            style: const TextStyle(
              color: Colors.white,

              fontSize: 15,

              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// QUICK ACCESS DATA
// ============================================================

class _QuickItem {
  const _QuickItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
}
