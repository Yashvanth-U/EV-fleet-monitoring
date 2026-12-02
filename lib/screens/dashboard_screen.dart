import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ev_sensor_data.dart';
import '../models/vehicle_model.dart';
import '../widgets/app_navigation_shell.dart';
import 'vehicle_details_screen.dart';
import '../services/firebase_service.dart';

class DashboardScreen extends StatefulWidget {
  static const String routeName = '/dashboard';

  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Stream<EvSensorData> _sensorStream;

  @override
  void initState() {
    super.initState();

    _sensorStream = FirebaseService.getVehicleSensorStream();
  }

  // ============================================================
  // LOAD CONVERSION
  // ============================================================

  double _physicalLoad(double rawLoad) {
    // The ESP32 uploads calibrated kilograms; reject out-of-range values.
    if (rawLoad < 0 || rawLoad > 10) return 0;
    return rawLoad;
  }

  // ============================================================
  // VEHICLE DATA
  // ============================================================

  List<_DashboardVehicle> _buildVehicles(EvSensorData? liveData) {
    final ev01DocumentExists = liveData != null &&
        liveData.vehicleId == 'EV-01' &&
        liveData.documentExists;
    final ev01BatteryValid = ev01DocumentExists && liveData.batteryPercentageValid;
    final ev01TemperatureValid = ev01DocumentExists && liveData.temperatureValid;
    final ev01LoadValid = ev01DocumentExists && liveData.loadValid;
    final ev01SpeedValid = ev01DocumentExists && liveData.speedValid;
    final ev01Status = !ev01DocumentExists
        ? 'Telemetry Missing'
        : liveData.isStale
            ? 'Stale Data'
            : !liveData.freshnessKnown
                ? 'Freshness Unknown'
                : 'Connected';

    return [
      _DashboardVehicle(
        vehicle: VehicleModel(
          id: 'EV-01',
          status: ev01Status,
          batteryPercentage: ev01BatteryValid ? liveData.batteryPercentage.round() : 0,
          temperature: ev01TemperatureValid ? liveData.temperature : 0,
          load: ev01LoadValid ? _physicalLoad(liveData.load) : 0,
          locationStatus: ev01DocumentExists ? liveData.location : 'Live telemetry unavailable',
        ),
        speed: ev01SpeedValid ? liveData.speed : 0,
        live: ev01DocumentExists,
        batteryAvailable: ev01BatteryValid,
        temperatureAvailable: ev01TemperatureValid,
        loadAvailable: ev01LoadValid,
        speedAvailable: ev01SpeedValid,
        rangeAvailable: false,
        freshnessAvailable: (liveData?.freshnessKnown ?? false) && !(liveData?.isStale ?? false),
      ),
      _DashboardVehicle(
        vehicle: const VehicleModel(
          id: 'EV-02', status: 'Charging', batteryPercentage: 36,
          temperature: 29, load: 0, locationStatus: 'Charging Station',
        ),
        speed: 0, live: false,
      ),
      _DashboardVehicle(
        vehicle: const VehicleModel(
          id: 'EV-03', status: 'Warning', batteryPercentage: 18,
          temperature: 42, load: 9.6, locationStatus: 'Chikkaballapur',
        ),
        speed: 35, live: false,
      ),
      _DashboardVehicle(
        vehicle: const VehicleModel(
          id: 'EV-04', status: 'Active', batteryPercentage: 74,
          temperature: 30, load: 6.8, locationStatus: 'Devanahalli',
        ),
        speed: 46, live: false,
      ),
    ];
  }

  // ============================================================
  // FLEET HEALTH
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

  double _fleetHealth(List<_DashboardVehicle> vehicles) {
    final measurable = vehicles.where((item) =>
        item.vehicle.id != 'EV-01' || (item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable)).toList();
    if (measurable.isEmpty) return 0;
    final total = measurable.fold<double>(0, (previous, item) =>
        previous + _vehicleHealth(item.vehicle));
    return total / measurable.length;
  }

  String _healthLabel(double score) {
    if (score >= 85) {
      return 'Excellent';
    }

    if (score >= 70) {
      return 'Good';
    }

    if (score >= 50) {
      return 'Attention';
    }

    return 'Critical';
  }

  Color _healthColor(double score) {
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
  // FLEET ANALYSIS
  // ============================================================

  _DashboardVehicle _topRiskVehicle(List<_DashboardVehicle> vehicles) {
    final measurable = vehicles.where((item) =>
        item.vehicle.id != 'EV-01' || (item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable)).toList();
    return measurable.reduce((current, next) =>
        _vehicleHealth(next.vehicle) < _vehicleHealth(current.vehicle) ? next : current);
  }

  _DashboardVehicle _chargingPriority(List<_DashboardVehicle> vehicles) {
    final measurable = vehicles.where((item) => item.batteryAvailable && (item.vehicle.id != 'EV-01' || item.freshnessAvailable)).toList();
    return measurable.reduce((current, next) =>
        next.vehicle.batteryPercentage < current.vehicle.batteryPercentage ? next : current);
  }

  _DashboardVehicle _highestTemperature(List<_DashboardVehicle> vehicles) {
    final measurable = vehicles.where((item) => item.temperatureAvailable && (item.vehicle.id != 'EV-01' || item.freshnessAvailable)).toList();
    return measurable.reduce((current, next) =>
        next.vehicle.temperature > current.vehicle.temperature ? next : current);
  }

  _DashboardVehicle _highestLoad(List<_DashboardVehicle> vehicles) {
    final measurable = vehicles.where((item) => item.loadAvailable && (item.vehicle.id != 'EV-01' || item.freshnessAvailable)).toList();
    return measurable.reduce((current, next) =>
        next.vehicle.load > current.vehicle.load ? next : current);
  }

  // ============================================================
  // ROUTE / RANGE
  // ============================================================

  double _energyImpactFromLoad(double load) {
    final percentage = (load / 10) * 100;

    if (percentage < 40) {
      return percentage * 0.05;
    }

    if (percentage < 70) {
      return 2 + (percentage - 40) * 0.12;
    }

    return 5.6 + (percentage - 70) * 0.20;
  }

  double _estimatedRange(VehicleModel vehicle) {
    double range = vehicle.batteryPercentage * 1.5;

    range *= 1 - (_energyImpactFromLoad(vehicle.load) / 100);

    if (vehicle.temperature > 40) {
      range *= 0.90;
    }

    return math.max(0, range);
  }

  double _routeEfficiency(VehicleModel vehicle) {
    double efficiency = 96;

    efficiency -= _energyImpactFromLoad(vehicle.load);

    if (vehicle.temperature > 40) {
      efficiency -= 6;
    }

    return efficiency.clamp(50.0, 100.0);
  }

  // ============================================================
  // ALERTS
  // ============================================================

  List<_DashboardAlert> _buildAlerts(List<_DashboardVehicle> vehicles) {
    final alerts = <_DashboardAlert>[];

    for (final item in vehicles) {
      final vehicle = item.vehicle;
      if (vehicle.id == 'EV-01' && !(item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable)) {
        alerts.add(_DashboardAlert(
          vehicleId: vehicle.id,
          title: 'Telemetry Incomplete',
          message: 'EV-01 is missing one or more live battery, temperature or load readings. Safety calculations are limited.',
          severity: 'Warning',
          color: const Color(0xFFF59E0B),
          icon: Icons.sensors_off_outlined,
        ));
      }

      if (item.batteryAvailable && vehicle.batteryPercentage < 25) {
        alerts.add(
          _DashboardAlert(
            vehicleId: vehicle.id,
            title: 'Low Battery',
            message:
                '${vehicle.id} battery is ${vehicle.batteryPercentage}%. Charging is recommended.',
            severity: vehicle.batteryPercentage <= 10 ? 'Critical' : 'Warning',
            color: vehicle.batteryPercentage <= 10
                ? const Color(0xFFEF4444)
                : const Color(0xFFF59E0B),
            icon: Icons.battery_alert_outlined,
          ),
        );
      }

      if (item.temperatureAvailable && vehicle.temperature >= 40) {
        alerts.add(
          _DashboardAlert(
            vehicleId: vehicle.id,
            title: 'High Temperature',
            message:
                '${vehicle.id} battery temperature is ${vehicle.temperature.toStringAsFixed(1)}°C.',
            severity: vehicle.temperature >= 50 ? 'Critical' : 'Warning',
            color: vehicle.temperature >= 50
                ? const Color(0xFFEF4444)
                : const Color(0xFFF59E0B),
            icon: Icons.thermostat_outlined,
          ),
        );
      }

      if (item.loadAvailable && vehicle.load >= 9) {
        alerts.add(
          _DashboardAlert(
            vehicleId: vehicle.id,
            title: 'Overload Risk',
            message:
                '${vehicle.id} prototype load is ${vehicle.load.toStringAsFixed(2)} kg.',
            severity: 'Critical',
            color: const Color(0xFFEF4444),
            icon: Icons.scale_outlined,
          ),
        );
      } else if (item.loadAvailable && vehicle.load >= 7) {
        alerts.add(
          _DashboardAlert(
            vehicleId: vehicle.id,
            title: 'High Load',
            message:
                '${vehicle.id} prototype load is ${vehicle.load.toStringAsFixed(2)} kg.',
            severity: 'Warning',
            color: const Color(0xFFF59E0B),
            icon: Icons.scale_outlined,
          ),
        );
      }
    }

    return alerts;
  }

  // ============================================================
  // SMART INSIGHT
  // ============================================================

  String _smartInsight(_DashboardVehicle riskVehicle) {
    final vehicle = riskVehicle.vehicle;
    if (vehicle.id == 'EV-01' &&
        !(riskVehicle.batteryAvailable && riskVehicle.temperatureAvailable && riskVehicle.loadAvailable && riskVehicle.freshnessAvailable)) {
      return 'EV-01 telemetry is incomplete. Battery alerts and range predictions are withheld until valid sensor fields are received.';
    }

    if (vehicle.batteryPercentage < 25 &&
        vehicle.temperature >= 40 &&
        vehicle.load >= 7) {
      return '${vehicle.id} requires immediate attention because low battery, high temperature and high load are occurring together.';
    }

    if (vehicle.batteryPercentage < 25 && vehicle.temperature >= 40) {
      return '${vehicle.id} has low battery and elevated battery temperature. Charging and battery inspection are recommended.';
    }

    if (vehicle.batteryPercentage < 25) {
      return '${vehicle.id} has the lowest battery in the fleet and should be prioritized for charging.';
    }

    if (vehicle.temperature >= 40) {
      return '${vehicle.id} has the highest thermal risk. Continue monitoring battery temperature.';
    }

    if (vehicle.load >= 9) {
      return '${vehicle.id} is near the prototype overload limit. Reduce load to improve safety and range.';
    }

    return 'Fleet operation is currently within acceptable battery, load and temperature limits.';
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

        final vehicles = _buildVehicles(liveData);

        final fleetHealth = _fleetHealth(vehicles);

        final fleetHealthLabel = _healthLabel(fleetHealth);

        final fleetHealthColor = _healthColor(fleetHealth);

        final riskVehicle = _topRiskVehicle(vehicles);

        final chargingPriority = _chargingPriority(vehicles);

        final hottestVehicle = _highestTemperature(vehicles);

        final highestLoadVehicle = _highestLoad(vehicles);

        final alerts = _buildAlerts(vehicles);

        final criticalCount = alerts
            .where((alert) => alert.severity == 'Critical')
            .length;

        final warningCount = alerts
            .where((alert) => alert.severity == 'Warning')
            .length;

        final activeCount = vehicles
            .where((item) => item.vehicle.status == 'Active')
            .length;

        final chargingCount = vehicles
            .where((item) => item.vehicle.status == 'Charging')
            .length;

        final warningVehicleCount = vehicles
            .where((item) => (item.vehicle.id != 'EV-01' || (item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable)) && _vehicleHealth(item.vehicle) < 70)
            .length;

        final insight = _smartInsight(riskVehicle);

        return AppNavigationShell(
          selectedIndex: 0,
          title: 'Fleet Management Dashboard',
          subtitle: 'Real-time EV fleet monitoring and management',

          onNavigationSelected: (index) {
            switch (index) {
              case 0:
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

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DashboardHero(
                  liveConnected: liveData != null,
                  fleetHealth: fleetHealth,
                  fleetHealthLabel: fleetHealthLabel,
                  fleetHealthColor: fleetHealthColor,
                  riskVehicle: riskVehicle.vehicle.id,
                ),

                const SizedBox(height: 14),

                _FleetSummary(
                  totalVehicles: vehicles.length,
                  activeVehicles: activeCount,
                  chargingVehicles: chargingCount,
                  warningVehicles: warningVehicleCount,
                  criticalAlerts: criticalCount,
                  warningAlerts: warningCount,
                ),

                const SizedBox(height: 14),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 950;

                    final insightCard = _SmartFleetInsightCard(
                      insight: insight,
                      riskVehicle: riskVehicle.vehicle.id,
                      health: _vehicleHealth(riskVehicle.vehicle),
                    );

                    final chargingCard = _ChargingPriorityCard(
                      item: chargingPriority,
                      estimatedRange: _estimatedRange(chargingPriority.vehicle),
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: insightCard),
                          const SizedBox(width: 14),
                          Expanded(flex: 2, child: chargingCard),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        insightCard,
                        const SizedBox(height: 14),
                        chargingCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 14),

                _OperationalHighlights(
                  hottestVehicle: hottestVehicle,
                  highestLoadVehicle: highestLoadVehicle,
                  riskVehicle: riskVehicle,
                  chargingVehicle: chargingPriority,
                ),

                const SizedBox(height: 18),

                const _SectionTitle(
                  title: 'Quick Actions',
                  subtitle: 'Open detailed fleet modules',
                ),

                const SizedBox(height: 10),

                const _QuickActions(),

                const SizedBox(height: 20),

                const _SectionTitle(
                  title: 'Fleet Status',
                  subtitle:
                      'Battery, temperature, load, location and vehicle health',
                ),

                const SizedBox(height: 10),

                _VehicleGrid(
                  vehicles: vehicles,
                  healthCalculator: _vehicleHealth,
                  rangeCalculator: _estimatedRange,
                  routeEfficiencyCalculator: _routeEfficiency,
                ),

                const SizedBox(height: 20),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 950;

                    final routeCard = _RouteFleetOverview(
                      vehicles: vehicles,
                      estimatedRange: _estimatedRange,
                      routeEfficiency: _routeEfficiency,
                    );

                    final alertsCard = _AlertOverview(
                      alerts: alerts,
                      criticalCount: criticalCount,
                      warningCount: warningCount,
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: routeCard),
                          const SizedBox(width: 14),
                          Expanded(child: alertsCard),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        routeCard,
                        const SizedBox(height: 14),
                        alertsCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// HERO
// ============================================================

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.liveConnected,
    required this.fleetHealth,
    required this.fleetHealthLabel,
    required this.fleetHealthColor,
    required this.riskVehicle,
  });

  final bool liveConnected;
  final double fleetHealth;
  final String fleetHealthLabel;
  final Color fleetHealthColor;
  final String riskVehicle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF0F766E)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 750;

          final title = Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.electric_bolt,
                  color: Color(0xFF5EEAD4),
                  size: 28,
                ),
              ),

              const SizedBox(width: 15),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EV Fleet Monitoring',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Integrated battery, load, tracking, route and safety intelligence',
                      style: TextStyle(color: Color(0xFFCBD5E1)),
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
              _DashboardBadge(
                text: liveConnected ? 'EV-01 LIVE' : 'DEMO MODE',
                icon: liveConnected ? Icons.sensors : Icons.science_outlined,
                color: liveConnected
                    ? const Color(0xFF22C55E)
                    : const Color(0xFF38BDF8),
              ),

              _DashboardBadge(
                text: 'FLEET HEALTH ${fleetHealth.toStringAsFixed(0)}%',
                icon: Icons.health_and_safety_outlined,
                color: fleetHealthColor,
              ),

              _DashboardBadge(
                text: fleetHealthLabel.toUpperCase(),
                icon: fleetHealthLabel == 'Critical'
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline,
                color: fleetHealthColor,
              ),

              _DashboardBadge(
                text: 'TOP RISK $riskVehicle',
                icon: Icons.crisis_alert_outlined,
                color: const Color(0xFFF59E0B),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 14), badges],
            );
          }

          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 20),
              badges,
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// FLEET SUMMARY
// ============================================================

class _FleetSummary extends StatelessWidget {
  const _FleetSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.chargingVehicles,
    required this.warningVehicles,
    required this.criticalAlerts,
    required this.warningAlerts,
  });

  final int totalVehicles;
  final int activeVehicles;
  final int chargingVehicles;
  final int warningVehicles;
  final int criticalAlerts;
  final int warningAlerts;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _SummaryCard(
          label: 'Total Vehicles',
          value: '$totalVehicles',
          icon: Icons.electric_car_outlined,
          color: const Color(0xFF38BDF8),
        ),

        _SummaryCard(
          label: 'Active',
          value: '$activeVehicles',
          icon: Icons.directions_car_outlined,
          color: const Color(0xFF22C55E),
        ),

        _SummaryCard(
          label: 'Charging',
          value: '$chargingVehicles',
          icon: Icons.battery_charging_full_outlined,
          color: const Color(0xFF5EEAD4),
        ),

        _SummaryCard(
          label: 'Needs Attention',
          value: '$warningVehicles',
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFF59E0B),
        ),

        _SummaryCard(
          label: 'Critical Alerts',
          value: '$criticalAlerts',
          icon: Icons.error_outline,
          color: const Color(0xFFEF4444),
        ),

        _SummaryCard(
          label: 'Warnings',
          value: '$warningAlerts',
          icon: Icons.notifications_active_outlined,
          color: const Color(0xFFF59E0B),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 175,
      child: Card(
        color: const Color(0xFF111C2E),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),

              const SizedBox(width: 10),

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
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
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
// SMART INSIGHT
// ============================================================

class _SmartFleetInsightCard extends StatelessWidget {
  const _SmartFleetInsightCard({
    required this.insight,
    required this.riskVehicle,
    required this.health,
  });

  final String insight;
  final String riskVehicle;
  final double health;

  @override
  Widget build(BuildContext context) {
    final color = health >= 70
        ? const Color(0xFF22C55E)
        : health >= 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);

    return _DashboardInfoCard(
      title: 'Smart Fleet Insight',
      icon: Icons.psychology_alt_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DashboardBadge(
            text: 'TOP RISK $riskVehicle',
            icon: Icons.warning_amber_rounded,
            color: color,
          ),

          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, color: Color(0xFF5EEAD4)),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    insight,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      height: 1.45,
                    ),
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
// CHARGING PRIORITY
// ============================================================

class _ChargingPriorityCard extends StatelessWidget {
  const _ChargingPriorityCard({
    required this.item,
    required this.estimatedRange,
  });

  final _DashboardVehicle item;
  final double estimatedRange;
  VehicleModel get vehicle => item.vehicle;

  @override
  Widget build(BuildContext context) {
    return _DashboardInfoCard(
      title: 'Charging Priority',
      icon: Icons.ev_station,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                vehicle.id,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const Spacer(),

              _DashboardBadge(
                text: item.batteryAvailable ? '${vehicle.batteryPercentage}%' : '--',
                icon: Icons.battery_alert_outlined,
                color: item.batteryAvailable && vehicle.batteryPercentage < 25
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFF59E0B),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _DashboardRow(label: 'Location', value: vehicle.locationStatus),

          _DashboardRow(
            label: 'Battery',
            value: item.batteryAvailable ? '${vehicle.batteryPercentage}%' : 'Unavailable',
          ),

          _DashboardRow(
            label: 'Estimated Range',
            value: item.rangeAvailable ? '${estimatedRange.toStringAsFixed(0)} km' : 'Not calibrated',
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(
                  context,
                ).pushReplacementNamed('/route-optimization');
              },
              icon: const Icon(Icons.route_outlined),
              label: const Text('Plan Charging Route'),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OPERATIONAL HIGHLIGHTS
// ============================================================

class _OperationalHighlights extends StatelessWidget {
  const _OperationalHighlights({
    required this.hottestVehicle,
    required this.highestLoadVehicle,
    required this.riskVehicle,
    required this.chargingVehicle,
  });

  final _DashboardVehicle hottestVehicle;
  final _DashboardVehicle highestLoadVehicle;
  final _DashboardVehicle riskVehicle;
  final _DashboardVehicle chargingVehicle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _HighlightCard(
          label: 'Highest Temperature',
          vehicleId: hottestVehicle.vehicle.id,
          value: hottestVehicle.temperatureAvailable ? '${hottestVehicle.vehicle.temperature.toStringAsFixed(1)}°C' : '--',
          icon: Icons.thermostat,
          color: hottestVehicle.vehicle.temperature >= 40
              ? const Color(0xFFEF4444)
              : const Color(0xFF38BDF8),
        ),

        _HighlightCard(
          label: 'Highest Load',
          vehicleId: highestLoadVehicle.vehicle.id,
          value: highestLoadVehicle.loadAvailable ? '${highestLoadVehicle.vehicle.load.toStringAsFixed(1)} kg' : '--',
          icon: Icons.scale,
          color: highestLoadVehicle.vehicle.load >= 9
              ? const Color(0xFFEF4444)
              : const Color(0xFFF59E0B),
        ),

        _HighlightCard(
          label: 'Top Risk Vehicle',
          vehicleId: riskVehicle.vehicle.id,
          value: riskVehicle.batteryAvailable ? '${riskVehicle.vehicle.batteryPercentage}% battery' : 'Battery data unavailable',
          icon: Icons.crisis_alert_outlined,
          color: const Color(0xFFEF4444),
        ),

        _HighlightCard(
          label: 'Charge First',
          vehicleId: chargingVehicle.vehicle.id,
          value: chargingVehicle.batteryAvailable ? '${chargingVehicle.vehicle.batteryPercentage}% battery' : 'Battery data unavailable',
          icon: Icons.ev_station,
          color: const Color(0xFF5EEAD4),
        ),
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.label,
    required this.vehicleId,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String vehicleId;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        color: const Color(0xFF111C2E),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),

              const SizedBox(width: 11),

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
                      vehicleId,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(value, style: TextStyle(color: color, fontSize: 11)),
                  ],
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
// QUICK ACTIONS
// ============================================================

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _QuickActionButton(
          label: 'Live Tracking',
          icon: Icons.location_on_outlined,
          route: '/tracking',
        ),

        _QuickActionButton(
          label: 'Battery',
          icon: Icons.battery_charging_full_outlined,
          route: '/battery',
        ),

        _QuickActionButton(
          label: 'Load',
          icon: Icons.scale_outlined,
          route: '/load-monitoring',
        ),

        _QuickActionButton(
          label: 'Route Optimization',
          icon: Icons.route_outlined,
          route: '/route-optimization',
        ),

        _QuickActionButton(
          label: 'Alerts',
          icon: Icons.notifications_active_outlined,
          route: '/alerts',
        ),

        _QuickActionButton(
          label: 'Analytics',
          icon: Icons.analytics_outlined,
          route: '/analytics',
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {
        Navigator.of(context).pushReplacementNamed(route);
      },
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF5EEAD4),
        side: const BorderSide(color: Color(0xFF334155)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

// ============================================================
// VEHICLE GRID
// ============================================================

class _VehicleGrid extends StatelessWidget {
  const _VehicleGrid({
    required this.vehicles,
    required this.healthCalculator,
    required this.rangeCalculator,
    required this.routeEfficiencyCalculator,
  });

  final List<_DashboardVehicle> vehicles;

  final double Function(VehicleModel vehicle) healthCalculator;

  final double Function(VehicleModel vehicle) rangeCalculator;

  final double Function(VehicleModel vehicle) routeEfficiencyCalculator;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 950;

        final width = twoColumns
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: vehicles.map((item) {
            return SizedBox(
              width: width,
              child: _VehicleCard(
                item: item,
                health: healthCalculator(item.vehicle),
                estimatedRange: rangeCalculator(item.vehicle),
                routeEfficiency: routeEfficiencyCalculator(item.vehicle),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.item,
    required this.health,
    required this.estimatedRange,
    required this.routeEfficiency,
  });

  final _DashboardVehicle item;
  final double health;
  final double estimatedRange;
  final double routeEfficiency;

  @override
  Widget build(BuildContext context) {
    final vehicle = item.vehicle;

    final healthColor = health >= 70
        ? const Color(0xFF22C55E)
        : health >= 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);

    final batteryColor = vehicle.batteryPercentage < 25
        ? const Color(0xFFEF4444)
        : vehicle.batteryPercentage < 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFF22C55E);

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  vehicle.id,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(width: 8),

                _DashboardBadge(
                  text: vehicle.id == 'EV-01' ? (item.live ? 'FIREBASE' : 'NO DATA') : 'DEMO',
                  icon: vehicle.id == 'EV-01' && !item.live
                      ? Icons.sensors_off_outlined
                      : item.live ? Icons.sensors : Icons.science_outlined,
                  color: vehicle.id == 'EV-01' && !item.live
                      ? const Color(0xFF94A3B8)
                      : item.live ? const Color(0xFF22C55E) : const Color(0xFF38BDF8),
                ),

                const Spacer(),

                _DashboardBadge(
                  text: item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable ? '${health.toStringAsFixed(0)}% HEALTH' : '-- HEALTH',
                  icon: item.batteryAvailable && item.temperatureAvailable && item.loadAvailable && item.freshnessAvailable && health >= 70
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_rounded,
                  color: healthColor,
                ),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Battery',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: (vehicle.batteryPercentage / 100).clamp(
                          0.0,
                          1.0,
                        ),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(999),
                        backgroundColor: const Color(0xFF1E293B),
                        valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.batteryAvailable ? '${vehicle.batteryPercentage}%' : '--',
                        style: TextStyle(
                          color: batteryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 20),

                Icon(
                  Icons.battery_full_outlined,
                  color: batteryColor,
                  size: 30,
                ),
              ],
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  label: 'Temp',
                  value: item.temperatureAvailable ? '${vehicle.temperature.toStringAsFixed(1)}°C' : '--',
                ),

                _InfoChip(
                  label: 'Load',
                  value: item.loadAvailable ? '${vehicle.load.toStringAsFixed(1)} kg' : '--',
                ),

                _InfoChip(
                  label: 'Speed',
                  value: item.speedAvailable ? '${item.speed.toStringAsFixed(1)} km/h' : '--',
                ),

                _InfoChip(
                  label: 'Range',
                  value: item.rangeAvailable ? '${estimatedRange.toStringAsFixed(0)} km' : '--',
                ),

                _InfoChip(
                  label: 'Route',
                  value: '${routeEfficiency.toStringAsFixed(0)}%',
                ),

                _InfoChip(label: 'Location', value: vehicle.locationStatus),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Text(
                    'Status: ${vehicle.status}',
                    style: TextStyle(
                      color: vehicle.status == 'Warning' || vehicle.status == 'Stale Data'
                          ? const Color(0xFFF59E0B)
                          : vehicle.status == 'Telemetry Missing' || vehicle.status == 'Freshness Unknown'
                              ? const Color(0xFF94A3B8)
                              : vehicle.status == 'Charging'
                                  ? const Color(0xFF38BDF8)
                                  : const Color(0xFF22C55E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            VehicleDetailsScreen(vehicle: vehicle),
                      ),
                    );
                  },
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('Details'),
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
// ROUTE OVERVIEW
// ============================================================

class _RouteFleetOverview extends StatelessWidget {
  const _RouteFleetOverview({
    required this.vehicles,
    required this.estimatedRange,
    required this.routeEfficiency,
  });

  final List<_DashboardVehicle> vehicles;

  final double Function(VehicleModel vehicle) estimatedRange;

  final double Function(VehicleModel vehicle) routeEfficiency;

  @override
  Widget build(BuildContext context) {
    return _DashboardInfoCard(
      title: 'Route & Range Overview',
      icon: Icons.route_outlined,
      child: Column(
        children: vehicles.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Text(
                    item.vehicle.id,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                Expanded(
                  child: LinearProgressIndicator(
                    value: (routeEfficiency(item.vehicle) / 100).clamp(
                      0.0,
                      1.0,
                    ),
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(999),
                    backgroundColor: const Color(0xFF1E293B),
                  ),
                ),

                const SizedBox(width: 10),

                SizedBox(
                  width: 125,
                  child: Text(
                    '${estimatedRange(item.vehicle).toStringAsFixed(0)} km • ${routeEfficiency(item.vehicle).toStringAsFixed(0)}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ============================================================
// ALERT OVERVIEW
// ============================================================

class _AlertOverview extends StatelessWidget {
  const _AlertOverview({
    required this.alerts,
    required this.criticalCount,
    required this.warningCount,
  });

  final List<_DashboardAlert> alerts;
  final int criticalCount;
  final int warningCount;

  @override
  Widget build(BuildContext context) {
    return _DashboardInfoCard(
      title: 'Active Alerts',
      icon: Icons.notifications_active_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DashboardBadge(
                text: '$criticalCount CRITICAL',
                icon: Icons.error_outline,
                color: const Color(0xFFEF4444),
              ),

              _DashboardBadge(
                text: '$warningCount WARNINGS',
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFF59E0B),
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (alerts.isEmpty)
            const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Color(0xFF22C55E)),
                SizedBox(width: 8),
                Text(
                  'No active fleet alerts.',
                  style: TextStyle(color: Color(0xFF86EFAC)),
                ),
              ],
            )
          else
            ...alerts
                .take(4)
                .map(
                  (alert) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(alert.icon, color: alert.color, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${alert.vehicleId} • ${alert.title}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                alert.message,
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
                  ),
                ),

          const SizedBox(height: 6),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pushReplacementNamed('/alerts');
              },
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Open Alert Center'),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// COMMON UI
// ============================================================

class _DashboardInfoCard extends StatelessWidget {
  const _DashboardInfoCard({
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
        padding: const EdgeInsets.all(18),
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

            const SizedBox(height: 15),

            child,
          ],
        ),
      ),
    );
  }
}

class _DashboardBadge extends StatelessWidget {
  const _DashboardBadge({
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
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.42)),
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
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardRow extends StatelessWidget {
  const _DashboardRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF94A3B8)),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});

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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.dashboard_customize_outlined,
          color: Color(0xFF5EEAD4),
          size: 20,
        ),

        const SizedBox(width: 8),

        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// INTERNAL DATA
// ============================================================

class _DashboardVehicle {
  const _DashboardVehicle({
    required this.vehicle,
    required this.speed,
    required this.live,
    this.batteryAvailable = true,
    this.temperatureAvailable = true,
    this.loadAvailable = true,
    this.speedAvailable = true,
    this.rangeAvailable = true,
    this.freshnessAvailable = true,
  });

  final VehicleModel vehicle;
  final double speed;
  final bool live;
  final bool batteryAvailable;
  final bool temperatureAvailable;
  final bool loadAvailable;
  final bool speedAvailable;
  final bool rangeAvailable;
  final bool freshnessAvailable;
}

class _DashboardAlert {
  const _DashboardAlert({
    required this.vehicleId,
    required this.title,
    required this.message,
    required this.severity,
    required this.color,
    required this.icon,
  });

  final String vehicleId;
  final String title;
  final String message;
  final String severity;
  final Color color;
  final IconData icon;
}
