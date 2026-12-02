import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ev_sensor_data.dart';
import '../models/vehicle_model.dart';
import '../services/firebase_service.dart';
import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

class LoadMonitoringScreen extends StatefulWidget {
  static const String routeName = '/load-monitoring';

  const LoadMonitoringScreen({super.key});

  @override
  State<LoadMonitoringScreen> createState() => _LoadMonitoringScreenState();
}

class _LoadMonitoringScreenState extends State<LoadMonitoringScreen> {
  // ============================================================
  // FIREBASE SENSOR SERVICE
  // ============================================================

  late final Stream<EvSensorData> _sensorStream;

  // ============================================================
  // VEHICLE SELECTION
  // ============================================================

  int selectedVehicleIndex = 0;

  // ============================================================
  // LOAD LIMITS
  // ============================================================

  double warningThreshold = 7.0;

  double overloadThreshold = 9.0;

  static const double maximumLoadKg = 10.0;

  // ============================================================
  // VEHICLE DATA
  // ============================================================

  final List<VehicleModel> vehicles = const [
    VehicleModel(
      id: 'EV-01',
      status: 'Active',
      batteryPercentage: 82,
      temperature: 31,
      load: 420,
      locationStatus: 'Bengaluru',
    ),
    VehicleModel(
      id: 'EV-02',
      status: 'Charging',
      batteryPercentage: 36,
      temperature: 29,
      load: 0,
      locationStatus: 'Charging Station',
    ),
    VehicleModel(
      id: 'EV-03',
      status: 'Warning',
      batteryPercentage: 18,
      temperature: 42,
      load: 960,
      locationStatus: 'Chikkaballapur',
    ),
    VehicleModel(
      id: 'EV-04',
      status: 'Active',
      batteryPercentage: 74,
      temperature: 30,
      load: 680,
      locationStatus: 'Devanahalli',
    ),
  ];

  // ============================================================
  // USER ROLE
  // ============================================================

  bool get _isEvUser => SessionService.instance.isUser;

  int _assignedVehicleIndex() {
    final assignedVehicleId = SessionService.instance.assignedVehicleId;

    final index = vehicles.indexWhere(
      (vehicle) => vehicle.id == assignedVehicleId,
    );

    if (index == -1) {
      return 0;
    }

    return index;
  }

  VehicleModel get selectedVehicle {
    if (_isEvUser) {
      return vehicles[_assignedVehicleIndex()];
    }

    return vehicles[selectedVehicleIndex];
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _sensorStream = FirebaseService.getVehicleSensorStream(vehicleId: 'EV-01');

    if (_isEvUser) {
      selectedVehicleIndex = _assignedVehicleIndex();
    }
  }

  // ============================================================
  // DEMO LOAD VALUES
  // ============================================================

  double _staticPhysicalLoad(String vehicleId) {
    switch (vehicleId) {
      case 'EV-01':
        return 4.2;

      case 'EV-02':
        return 0.0;

      case 'EV-03':
        return 9.6;

      case 'EV-04':
        return 6.8;

      default:
        return 0.0;
    }
  }

  // ============================================================
  // LIVE HX711 LOAD CORRECTION
  // ============================================================

  double _physicalLoadFromLiveData(double liveLoad) {
    if (liveLoad.isNaN || liveLoad.isInfinite) {
      return 0.0;
    }

    // ----------------------------------------------------------
    // TEMPORARY LOAD-CELL DIRECTION CORRECTION
    //
    // Firebase:
    // -0.18 -> Screen 0.18 kg
    // -0.64 -> Screen 0.64 kg
    //
    // Later, after HX711 calibration gives positive
    // readings, .abs() can be removed.
    // ----------------------------------------------------------

    final correctedLoad = liveLoad.abs();

    // Normal physical 10 kg
    // prototype readings
    if (correctedLoad <= maximumLoadKg) {
      return correctedLoad.clamp(0.0, maximumLoadKg).toDouble();
    }

    // Do not divide an invalid live reading by 100; report no usable load.
    return 0.0;
  }

  // ============================================================
  // SCALED EV LOAD
  // ============================================================

  double _scaledVehicleLoad(double physicalLoad) {
    return physicalLoad * 100.0;
  }

  // ============================================================
  // LOAD STATUS
  // ============================================================

  String _loadStatus(double load) {
    if (load >= overloadThreshold) {
      return 'OVERLOAD';
    }

    if (load >= warningThreshold) {
      return 'WARNING';
    }

    return 'NORMAL';
  }

  Color _loadStatusColor(String status) {
    switch (status) {
      case 'OVERLOAD':
        return const Color(0xFFEF4444);

      case 'WARNING':
        return const Color(0xFFF59E0B);
      case 'NO DATA':
      case 'Insufficient Data':
        return const Color(0xFF94A3B8);

      default:
        return const Color(0xFF22C55E);
    }
  }

  IconData _loadStatusIcon(String status) {
    switch (status) {
      case 'OVERLOAD':
        return Icons.error_outline;

      case 'WARNING':
        return Icons.warning_amber_rounded;
      case 'NO DATA':
      case 'Insufficient Data':
        return Icons.info_outline;

      default:
        return Icons.check_circle_outline;
    }
  }

  // ============================================================
  // LOAD CALCULATIONS
  // ============================================================

  double _loadPercentage(double load) {
    if (maximumLoadKg <= 0) {
      return 0.0;
    }

    return ((load / maximumLoadKg) * 100.0).clamp(0.0, 100.0).toDouble();
  }

  double _remainingCapacity(double load) {
    return math.max(0.0, maximumLoadKg - load).toDouble();
  }

  double _energyImpactPercentage(double load) {
    final percentage = _loadPercentage(load);

    if (percentage < 40) {
      return percentage * 0.05;
    }

    if (percentage < 70) {
      return 2.0 + ((percentage - 40.0) * 0.12);
    }

    return 5.6 + ((percentage - 70.0) * 0.20);
  }

  double _rangeReductionPercentage(double load) {
    return _energyImpactPercentage(load) * 0.85;
  }

  double _estimatedRange({
    required double batteryPercentage,
    required double load,
  }) {
    final normalRange = batteryPercentage * 1.5;

    final reduction = _rangeReductionPercentage(load) / 100.0;

    return math.max(0.0, normalRange * (1.0 - reduction)).toDouble();
  }

  // ============================================================
  // LOAD HISTORY
  // ============================================================

  List<double> _loadHistory(double currentLoad) {
    final values = <double>[
      currentLoad * 0.72,
      currentLoad * 0.80,
      currentLoad * 0.76,
      currentLoad * 0.88,
      currentLoad * 0.91,
      currentLoad * 0.95,
      currentLoad,
    ];

    return values
        .map((value) => value.clamp(0.0, maximumLoadKg).toDouble())
        .toList();
  }

  double _averageLoad(List<double> history) {
    if (history.isEmpty) {
      return -1.0;
    }

    final total = history.fold<double>(
      0.0,
      (accumulated, value) => accumulated + value,
    );

    return total / history.length;
  }

  double _peakLoad(List<double> history) {
    if (history.isEmpty) {
      return -1.0;
    }

    return history.reduce(math.max);
  }

  String _loadStability(List<double> history) {
    if (history.isEmpty) return 'Insufficient Data';
    if (history.length < 2) return 'Insufficient Data';

    double totalDifference = 0.0;

    for (int i = 1; i < history.length; i++) {
      totalDifference += (history[i] - history[i - 1]).abs();
    }

    final averageDifference = totalDifference / (history.length - 1);

    if (averageDifference < 0.25) {
      return 'Stable';
    }

    if (averageDifference < 0.65) {
      return 'Moderate';
    }

    return 'Unstable';
  }

  Color _stabilityColor(String stability) {
    switch (stability) {
      case 'Stable':
        return const Color(0xFF22C55E);

      case 'Moderate':
        return const Color(0xFFF59E0B);
      case 'Insufficient Data':
        return const Color(0xFF94A3B8);

      default:
        return const Color(0xFFEF4444);
    }
  }

  // ============================================================
  // HX711 STATUS
  // ============================================================

  String _hx711Status({required bool liveConnected}) {
    if (liveConnected) {
      return 'CONNECTED';
    }

    return 'DEMO MODE';
  }

  Color _hx711Color(String status) {
    if (status == 'CONNECTED') {
      return const Color(0xFF22C55E);
    }

    return const Color(0xFF38BDF8);
  }

  // ============================================================
  // SMART RECOMMENDATION
  // ============================================================

  String _recommendation({
    required double load,
    required double battery,
    required double rangeReduction,
  }) {
    final status = _loadStatus(load);

    if (status == 'OVERLOAD') {
      return 'Overload detected. Reduce the carried load before continuing vehicle operation.';
    }

    if (status == 'WARNING') {
      return 'Vehicle load is approaching the configured maximum. Avoid adding additional cargo.';
    }

    if (battery < 25 && load > 6) {
      return 'Battery is low and vehicle load is high. Reduce load or plan a charging stop.';
    }

    if (rangeReduction > 8) {
      return 'Current load is significantly reducing estimated driving range.';
    }

    if (load < 1) {
      return 'Vehicle is lightly loaded. Energy consumption due to cargo is minimal.';
    }

    return 'Vehicle load is within the safe operating range.';
  }

  // ============================================================
  // THRESHOLD SETTINGS
  // ============================================================

  void _showThresholdDialog() {
    double temporaryWarning = warningThreshold;

    double temporaryOverload = overloadThreshold;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF111C2E),
              title: const Row(
                children: [
                  Icon(Icons.tune, color: Color(0xFF5EEAD4)),
                  SizedBox(width: 10),
                  Text(
                    'Load Threshold Settings',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Warning threshold: ${temporaryWarning.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        color: Color(0xFFF59E0B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    Slider(
                      value: temporaryWarning,
                      min: 1,
                      max: 8.5,
                      divisions: 15,
                      onChanged: (value) {
                        setDialogState(() {
                          temporaryWarning = value;

                          if (temporaryWarning >= temporaryOverload) {
                            temporaryOverload = math
                                .min(10.0, temporaryWarning + 0.5)
                                .toDouble();
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 15),

                    Text(
                      'Overload threshold: ${temporaryOverload.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    Slider(
                      value: temporaryOverload,
                      min: 2,
                      max: 10,
                      divisions: 16,
                      onChanged: (value) {
                        setDialogState(() {
                          temporaryOverload = value;

                          if (temporaryOverload <= temporaryWarning) {
                            temporaryWarning = math
                                .max(1.0, temporaryOverload - 0.5)
                                .toDouble();
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Maximum physical load-cell capacity: 10 kg',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      warningThreshold = temporaryWarning;

                      overloadThreshold = temporaryOverload;
                    });

                    Navigator.of(dialogContext).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  void _navigate(int index) {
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
        Navigator.of(context).pushReplacementNamed('/route-optimization');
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
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EvSensorData>(
      stream: _sensorStream,
      builder: (context, snapshot) {
        final vehicle = selectedVehicle;

        final liveData = snapshot.data;

        // ------------------------------------------------------
        // EV-01 IS OUR LIVE ESP32 VEHICLE
        // ------------------------------------------------------

        final bool useLiveData = vehicle.id == 'EV-01' && (liveData?.documentExists ?? false);
        final bool batteryAvailable = vehicle.id != 'EV-01' || (liveData?.batteryPercentageValid ?? false);
        final bool loadAvailable = vehicle.id != 'EV-01' || (liveData?.loadValid ?? false);

        // ------------------------------------------------------
        // BATTERY
        // ------------------------------------------------------

        final double batteryPercentage = vehicle.id == 'EV-01'
            ? (batteryAvailable ? liveData?.batteryPercentage ?? 0 : 0)
            : vehicle.batteryPercentage.toDouble();

        // ------------------------------------------------------
        // LOAD
        // ------------------------------------------------------

        final double rawLoad = vehicle.id == 'EV-01'
            ? (loadAvailable ? liveData?.load ?? 0 : 0)
            : _staticPhysicalLoad(vehicle.id);

        final double physicalLoad = vehicle.id == 'EV-01'
            ? (loadAvailable ? _physicalLoadFromLiveData(rawLoad) : 0)
            : rawLoad;

        final double scaledVehicleLoad = _scaledVehicleLoad(physicalLoad);

        final double loadPercentage = _loadPercentage(physicalLoad);

        final double remainingCapacity = _remainingCapacity(physicalLoad);

        // ------------------------------------------------------
        // STATUS
        // ------------------------------------------------------

        final String loadStatus = vehicle.id == 'EV-01' && !loadAvailable
            ? 'NO DATA'
            : _loadStatus(physicalLoad);

        final Color statusColor = _loadStatusColor(loadStatus);

        final IconData statusIcon = _loadStatusIcon(loadStatus);

        // ------------------------------------------------------
        // HX711
        // ------------------------------------------------------

        final String hx711Status = _hx711Status(liveConnected: useLiveData);

        final Color hx711Color = _hx711Color(hx711Status);

        // ------------------------------------------------------
        // ENERGY + RANGE
        // ------------------------------------------------------

        final double energyImpact = _energyImpactPercentage(physicalLoad);

        final double rangeReduction = _rangeReductionPercentage(physicalLoad);

        final double estimatedRange = vehicle.id == 'EV-01'
            ? -1.0
            : _estimatedRange(batteryPercentage: batteryPercentage, load: physicalLoad);

        // ------------------------------------------------------
        // HISTORY
        // ------------------------------------------------------

        final history = vehicle.id == 'EV-01' ? <double>[] : _loadHistory(physicalLoad);

        final double averageLoad = _averageLoad(history);

        final double peakLoad = _peakLoad(history);

        final String stability = _loadStability(history);

        final Color stabilityColor = _stabilityColor(stability);

        // ------------------------------------------------------
        // RECOMMENDATION
        // ------------------------------------------------------

        final String recommendation = vehicle.id == 'EV-01' && (!loadAvailable || !batteryAvailable)
            ? 'EV-01 telemetry is incomplete. A valid HX711 reading and battery percentage are required before making load-versus-range recommendations.'
            : _recommendation(load: physicalLoad, battery: batteryPercentage, rangeReduction: rangeReduction);

        // ------------------------------------------------------
        // UI
        // ------------------------------------------------------

        return AppNavigationShell(
          selectedIndex: 3,
          title: _isEvUser ? 'My Load' : 'Load Monitoring',
          subtitle: _isEvUser
              ? 'Monitor the load and range impact of your EV'
              : 'HX711 load-cell monitoring, overload detection and range impact',
          onNavigationSelected: _navigate,
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _LoadHeader(
                  vehicles: vehicles,
                  selectedIndex: selectedVehicleIndex,
                  status: loadStatus,
                  statusColor: statusColor,
                  liveConnected: useLiveData,
                  hx711Status: hx711Status,
                  hx711Color: hx711Color,
                  isUser: _isEvUser,
                  assignedVehicleId: SessionService.instance.assignedVehicleId,
                  onVehicleChanged: (index) {
                    if (_isEvUser) {
                      return;
                    }

                    setState(() {
                      selectedVehicleIndex = index;
                    });
                  },
                  onSettingsPressed: _showThresholdDialog,
                ),

                const SizedBox(height: 14),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _TopLoadMetrics(
                          physicalLoad: physicalLoad,
                          scaledVehicleLoad: scaledVehicleLoad,
                          loadPercentage: loadPercentage,
                          remainingCapacity: remainingCapacity,
                          averageLoad: averageLoad,
                          peakLoad: peakLoad,
                          statusColor: statusColor,
                          liveConnected: useLiveData,
                        ),

                        const SizedBox(height: 14),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 950;

                            final gauge = _LoadGaugeCard(
                              physicalLoad: physicalLoad,
                              maximumLoad: maximumLoadKg,
                              loadPercentage: loadPercentage,
                              status: loadStatus,
                              statusColor: statusColor,
                              statusIcon: statusIcon,
                              remainingCapacity: remainingCapacity,
                              warningThreshold: warningThreshold,
                              overloadThreshold: overloadThreshold,
                            );

                            final historyCard = _LoadHistoryCard(
                              history: history,
                              currentLoad: physicalLoad,
                              averageLoad: averageLoad,
                              peakLoad: peakLoad,
                              stability: stability,
                              stabilityColor: stabilityColor,
                            );

                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 2, child: gauge),
                                  const SizedBox(width: 14),
                                  Expanded(flex: 3, child: historyCard),
                                ],
                              );
                            }

                            return Column(
                              children: [
                                gauge,
                                const SizedBox(height: 14),
                                historyCard,
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 14),

                        _ImpactSummary(
                          energyImpact: energyImpact,
                          rangeReduction: rangeReduction,
                          estimatedRange: estimatedRange,
                          batteryPercentage: batteryPercentage,
                          physicalLoad: physicalLoad,
                        ),

                        const SizedBox(height: 14),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 900;

                            final intelligence = _LoadIntelligenceCard(
                              status: loadStatus,
                              statusColor: statusColor,
                              physicalLoad: physicalLoad,
                              scaledVehicleLoad: scaledVehicleLoad,
                              loadPercentage: loadPercentage,
                              remainingCapacity: remainingCapacity,
                              energyImpact: energyImpact,
                              rangeReduction: rangeReduction,
                              recommendation: recommendation,
                            );

                            final alerts = _LoadAlertsCard(
                              load: physicalLoad,
                              status: loadStatus,
                              statusColor: statusColor,
                              warningThreshold: warningThreshold,
                              overloadThreshold: overloadThreshold,
                              battery: batteryPercentage,
                              hx711Status: hx711Status,
                            );

                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 3, child: intelligence),
                                  const SizedBox(width: 14),
                                  Expanded(flex: 2, child: alerts),
                                ],
                              );
                            }

                            return Column(
                              children: [
                                intelligence,
                                const SizedBox(height: 14),
                                alerts,
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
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
// HEADER
// ============================================================

class _LoadHeader extends StatelessWidget {
  const _LoadHeader({
    required this.vehicles,
    required this.selectedIndex,
    required this.status,
    required this.statusColor,
    required this.liveConnected,
    required this.hx711Status,
    required this.hx711Color,
    required this.isUser,
    required this.assignedVehicleId,
    required this.onVehicleChanged,
    required this.onSettingsPressed,
  });

  final List<VehicleModel> vehicles;

  final int selectedIndex;

  final String status;

  final Color statusColor;

  final bool liveConnected;

  final String hx711Status;

  final Color hx711Color;

  final bool isUser;

  final String assignedVehicleId;

  final ValueChanged<int> onVehicleChanged;

  final VoidCallback onSettingsPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heading = Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5EEAD4).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.scale, color: Color(0xFF5EEAD4)),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Smart Load Monitoring',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        isUser
                            ? 'Monitor the physical load of your assigned EV'
                            : '10 kg load-cell prototype with scaled EV cargo analysis',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final controls = <Widget>[
              if (liveConnected)
                const _LoadBadge(
                  text: 'LIVE',
                  icon: Icons.sensors,
                  color: Color(0xFF22C55E),
                ),

              _LoadBadge(
                text: hx711Status,
                icon: Icons.memory,
                color: hx711Color,
              ),

              _LoadBadge(
                text: status,
                icon: status == 'NORMAL'
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                color: statusColor,
              ),
            ];

            // --------------------------------------------------
            // EV USER
            // --------------------------------------------------

            if (isUser) {
              controls.add(
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.40),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: Color(0xFF22C55E),
                        size: 15,
                      ),

                      const SizedBox(width: 7),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Assigned Vehicle',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 8,
                            ),
                          ),

                          Text(
                            assignedVehicleId,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }

            // --------------------------------------------------
            // FLEET OWNER
            // --------------------------------------------------

            if (!isUser) {
              controls.add(
                SizedBox(
                  width: 125,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey(selectedIndex),
                    initialValue: selectedIndex,
                    dropdownColor: const Color(0xFF172236),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Vehicle',
                      labelStyle: TextStyle(color: Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: Color(0xFF172236),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                    ),
                    items: List.generate(vehicles.length, (index) {
                      return DropdownMenuItem<int>(
                        value: index,
                        child: Text(
                          vehicles[index].id,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }),
                    onChanged: (value) {
                      if (value != null) {
                        onVehicleChanged(value);
                      }
                    },
                  ),
                ),
              );

              controls.add(
                IconButton(
                  onPressed: onSettingsPressed,
                  tooltip: 'Configure load thresholds',
                  icon: const Icon(Icons.tune, color: Color(0xFF5EEAD4)),
                ),
              );
            }

            final controlWrap = Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: controls,
            );

            if (constraints.maxWidth < 850) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 12), controlWrap],
              );
            }

            return Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: 14),
                controlWrap,
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// TOP METRICS
// ============================================================

class _TopLoadMetrics extends StatelessWidget {
  const _TopLoadMetrics({
    required this.physicalLoad,
    required this.scaledVehicleLoad,
    required this.loadPercentage,
    required this.remainingCapacity,
    required this.averageLoad,
    required this.peakLoad,
    required this.statusColor,
    required this.liveConnected,
  });

  final double physicalLoad;

  final double scaledVehicleLoad;

  final double loadPercentage;

  final double remainingCapacity;

  final double averageLoad;

  final double peakLoad;

  final Color statusColor;

  final bool liveConnected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 1100
            ? (constraints.maxWidth - 70) / 6
            : 175.0;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            _LoadMetricCard(
              width: width,
              title: 'Current Load',
              value: '${physicalLoad.toStringAsFixed(2)} kg',
              icon: Icons.scale,
              color: statusColor,
              live: liveConnected,
            ),

            _LoadMetricCard(
              width: width,
              title: 'Load Capacity',
              value: '${loadPercentage.toStringAsFixed(0)}%',
              icon: Icons.donut_large,
              color: statusColor,
            ),

            _LoadMetricCard(
              width: width,
              title: 'Remaining',
              value: '${remainingCapacity.toStringAsFixed(2)} kg',
              icon: Icons.add_box_outlined,
              color: const Color(0xFF38BDF8),
            ),

            _LoadMetricCard(
              width: width,
              title: 'Average Load',
              value: averageLoad < 0 ? '--' : '${averageLoad.toStringAsFixed(2)} kg',
              icon: Icons.analytics_outlined,
              color: const Color(0xFF5EEAD4),
            ),

            _LoadMetricCard(
              width: width,
              title: 'Peak Load',
              value: peakLoad < 0 ? '--' : '${peakLoad.toStringAsFixed(2)} kg',
              icon: Icons.trending_up,
              color: const Color(0xFFF59E0B),
            ),

            _LoadMetricCard(
              width: width,
              title: 'EV Equivalent',
              value: '${scaledVehicleLoad.toStringAsFixed(0)} kg',
              icon: Icons.local_shipping_outlined,
              color: const Color(0xFFA78BFA),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// LOAD GAUGE
// ============================================================

class _LoadGaugeCard extends StatelessWidget {
  const _LoadGaugeCard({
    required this.physicalLoad,
    required this.maximumLoad,
    required this.loadPercentage,
    required this.status,
    required this.statusColor,
    required this.statusIcon,
    required this.remainingCapacity,
    required this.warningThreshold,
    required this.overloadThreshold,
  });

  final double physicalLoad;

  final double maximumLoad;

  final double loadPercentage;

  final String status;

  final Color statusColor;

  final IconData statusIcon;

  final double remainingCapacity;

  final double warningThreshold;

  final double overloadThreshold;

  @override
  Widget build(BuildContext context) {
    final progress = (loadPercentage / 100.0).clamp(0.0, 1.0).toDouble();

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Load Capacity',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            const SizedBox(height: 5),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Physical HX711 + 10 kg load cell',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: 200,
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 185,
                    height: 185,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 17,
                      backgroundColor: const Color(0xFF1E293B),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),

                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.scale, color: statusColor, size: 30),

                      const SizedBox(height: 5),

                      Text(
                        '${physicalLoad.toStringAsFixed(2)} kg',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      Text(
                        '${loadPercentage.toStringAsFixed(0)}% OF CAPACITY',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: statusColor.withValues(alpha: 0.55)),
              ),
              child: Row(
                children: [
                  Icon(statusIcon, color: statusColor),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Text(
                      '$status • ${remainingCapacity.toStringAsFixed(2)} kg capacity remaining',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _ThresholdRow(
              title: 'Warning',
              value: '${warningThreshold.toStringAsFixed(1)} kg',
              color: const Color(0xFFF59E0B),
            ),

            const SizedBox(height: 7),

            _ThresholdRow(
              title: 'Overload',
              value: '${overloadThreshold.toStringAsFixed(1)} kg',
              color: const Color(0xFFEF4444),
            ),

            const SizedBox(height: 7),

            _ThresholdRow(
              title: 'Maximum',
              value: '${maximumLoad.toStringAsFixed(1)} kg',
              color: const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HISTORY CARD
// ============================================================

class _LoadHistoryCard extends StatelessWidget {
  const _LoadHistoryCard({
    required this.history,
    required this.currentLoad,
    required this.averageLoad,
    required this.peakLoad,
    required this.stability,
    required this.stabilityColor,
  });

  final List<double> history;

  final double currentLoad;

  final double averageLoad;

  final double peakLoad;

  final String stability;

  final Color stabilityColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.show_chart, color: Color(0xFF5EEAD4)),

                const SizedBox(width: 9),

                const Expanded(
                  child: Text(
                    'Load History',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                _LoadBadge(
                  text: stability,
                  icon: Icons.monitor_heart_outlined,
                  color: stabilityColor,
                ),
              ],
            ),

            const SizedBox(height: 5),

            const Text(
              'Recent load-cell readings',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),

            const SizedBox(height: 18),

            SizedBox(
              height: 185,
              width: double.infinity,
              child: CustomPaint(painter: _LoadChartPainter(values: history)),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _HistoryValue(
                    label: 'Current',
                    value: '${currentLoad.toStringAsFixed(2)} kg',
                  ),
                ),

                Expanded(
                  child: _HistoryValue(
                    label: 'Average',
                    value: averageLoad < 0 ? '--' : '${averageLoad.toStringAsFixed(2)} kg',
                  ),
                ),

                Expanded(
                  child: _HistoryValue(
                    label: 'Peak',
                    value: peakLoad < 0 ? '--' : '${peakLoad.toStringAsFixed(2)} kg',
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
// IMPACT SUMMARY
// ============================================================

class _ImpactSummary extends StatelessWidget {
  const _ImpactSummary({
    required this.energyImpact,
    required this.rangeReduction,
    required this.estimatedRange,
    required this.batteryPercentage,
    required this.physicalLoad,
  });

  final double energyImpact;

  final double rangeReduction;

  final double estimatedRange;

  final double batteryPercentage;

  final double physicalLoad;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        _ImpactCard(
          title: 'Energy Impact',
          value: '+${energyImpact.toStringAsFixed(1)}%',
          subtitle: 'Estimated additional consumption',
          icon: Icons.bolt,
          color: const Color(0xFFF59E0B),
        ),

        _ImpactCard(
          title: 'Range Reduction',
          value: '-${rangeReduction.toStringAsFixed(1)}%',
          subtitle: 'Estimated due to cargo load',
          icon: Icons.route,
          color: const Color(0xFFEF4444),
        ),

        _ImpactCard(
          title: 'Estimated Range',
          value: estimatedRange < 0 ? 'Not calibrated' : '${estimatedRange.toStringAsFixed(0)} km',
          subtitle: 'Battery + load based estimate',
          icon: Icons.navigation_outlined,
          color: const Color(0xFF22C55E),
        ),

        _ImpactCard(
          title: 'Battery SoC',
          value: '${batteryPercentage.toStringAsFixed(1)}%',
          subtitle: 'Used in range estimation',
          icon: Icons.battery_5_bar,
          color: const Color(0xFF38BDF8),
        ),

        _ImpactCard(
          title: 'Physical Load',
          value: '${physicalLoad.toStringAsFixed(2)} kg',
          subtitle: '10 kg prototype scale',
          icon: Icons.scale_outlined,
          color: const Color(0xFFA78BFA),
        ),
      ],
    );
  }
}

// ============================================================
// LOAD INTELLIGENCE
// ============================================================

class _LoadIntelligenceCard extends StatelessWidget {
  const _LoadIntelligenceCard({
    required this.status,
    required this.statusColor,
    required this.physicalLoad,
    required this.scaledVehicleLoad,
    required this.loadPercentage,
    required this.remainingCapacity,
    required this.energyImpact,
    required this.rangeReduction,
    required this.recommendation,
  });

  final String status;

  final Color statusColor;

  final double physicalLoad;

  final double scaledVehicleLoad;

  final double loadPercentage;

  final double remainingCapacity;

  final double energyImpact;

  final double rangeReduction;

  final String recommendation;

  @override
  Widget build(BuildContext context) {
    return _LoadInfoCard(
      title: 'Load Intelligence',
      icon: Icons.psychology_alt_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LoadBadge(
            text: status,
            icon: status == 'NORMAL'
                ? Icons.verified_outlined
                : Icons.warning_amber_rounded,
            color: statusColor,
          ),

          const SizedBox(height: 16),

          _AnalysisRow(
            label: 'Physical load',
            value: '${physicalLoad.toStringAsFixed(2)} kg',
          ),

          _AnalysisRow(
            label: 'Scaled EV equivalent',
            value: '${scaledVehicleLoad.toStringAsFixed(0)} kg',
          ),

          _AnalysisRow(
            label: 'Capacity used',
            value: '${loadPercentage.toStringAsFixed(0)}%',
          ),

          _AnalysisRow(
            label: 'Remaining capacity',
            value: '${remainingCapacity.toStringAsFixed(2)} kg',
          ),

          _AnalysisRow(
            label: 'Energy impact',
            value: '+${energyImpact.toStringAsFixed(1)}%',
          ),

          _AnalysisRow(
            label: 'Range impact',
            value: '-${rangeReduction.toStringAsFixed(1)}%',
          ),

          const SizedBox(height: 12),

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Smart Recommendation',
                        style: TextStyle(
                          color: Color(0xFF5EEAD4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        recommendation,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          height: 1.4,
                        ),
                      ),
                    ],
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
// ALERTS
// ============================================================

class _LoadAlertsCard extends StatelessWidget {
  const _LoadAlertsCard({
    required this.load,
    required this.status,
    required this.statusColor,
    required this.warningThreshold,
    required this.overloadThreshold,
    required this.battery,
    required this.hx711Status,
  });

  final double load;

  final String status;

  final Color statusColor;

  final double warningThreshold;

  final double overloadThreshold;

  final double battery;

  final String hx711Status;

  @override
  Widget build(BuildContext context) {
    final alerts = <_LoadAlert>[];

    if (load >= overloadThreshold) {
      alerts.add(
        _LoadAlert(
          title: 'Overload Detected',
          message:
              '${load.toStringAsFixed(2)} kg exceeds the overload threshold.',
          color: const Color(0xFFEF4444),
        ),
      );
    } else if (load >= warningThreshold) {
      alerts.add(
        _LoadAlert(
          title: 'Load Warning',
          message:
              '${load.toStringAsFixed(2)} kg is approaching the maximum load.',
          color: const Color(0xFFF59E0B),
        ),
      );
    }

    if (battery < 25 && load >= warningThreshold) {
      alerts.add(
        const _LoadAlert(
          title: 'Battery + Load Risk',
          message:
              'Low battery combined with a high cargo load may reduce available range.',
          color: Color(0xFFEF4444),
        ),
      );
    }

    return _LoadInfoCard(
      title: 'Load Alerts',
      icon: Icons.notifications_active_outlined,
      child: alerts.isEmpty
          ? const Row(
              children: [
                Icon(Icons.check_circle, color: Color(0xFF22C55E)),

                SizedBox(width: 9),

                Expanded(
                  child: Text(
                    'No active load alerts.',
                    style: TextStyle(
                      color: Color(0xFF86EFAC),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: alerts
                  .map(
                    (alert) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: alert.color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: alert.color.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: alert.color,
                              size: 20,
                            ),

                            const SizedBox(width: 9),

                            Expanded(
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

                                  const SizedBox(height: 3),

                                  Text(
                                    alert.message,
                                    style: const TextStyle(
                                      color: Color(0xFFCBD5E1),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

// ============================================================
// METRIC CARD
// ============================================================

class _LoadMetricCard extends StatelessWidget {
  const _LoadMetricCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.live = false,
  });

  final double width;

  final String title;

  final String value;

  final IconData icon;

  final Color color;

  final bool live;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        color: const Color(0xFF111C2E),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 21),

                  const Spacer(),

                  if (live)
                    const Icon(
                      Icons.sensors,
                      color: Color(0xFF22C55E),
                      size: 14,
                    ),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                title,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
              ),

              const SizedBox(height: 5),

              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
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
// IMPACT CARD
// ============================================================

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;

  final String value;

  final String subtitle;

  final IconData icon;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        color: const Color(0xFF111C2E),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 10,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      value,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 9,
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
// BADGE
// ============================================================

class _LoadBadge extends StatelessWidget {
  const _LoadBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),

          const SizedBox(width: 5),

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

// ============================================================
// INFORMATION CARD
// ============================================================

class _LoadInfoCard extends StatelessWidget {
  const _LoadInfoCard({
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
        padding: const EdgeInsets.all(19),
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
                      fontSize: 17,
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

// ============================================================
// ANALYSIS ROW
// ============================================================

class _AnalysisRow extends StatelessWidget {
  const _AnalysisRow({required this.label, required this.value});

  final String label;

  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF22C55E),
            size: 16,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
          ),

          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF5EEAD4),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// THRESHOLD ROW
// ============================================================

class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;

  final String value;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(title, style: const TextStyle(color: Color(0xFF94A3B8))),
        ),

        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

// ============================================================
// HISTORY VALUE
// ============================================================

class _HistoryValue extends StatelessWidget {
  const _HistoryValue({required this.label, required this.value});

  final String label;

  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
        ),

        const SizedBox(height: 3),

        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// LOAD GRAPH
// ============================================================

class _LoadChartPainter extends CustomPainter {
  const _LoadChartPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    // ----------------------------------------------------------
    // GRID
    // ----------------------------------------------------------

    final gridPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 1;

    for (int i = 1; i <= 4; i++) {
      final y = size.height * i / 5;

      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.length < 2) {
      return;
    }

    // ----------------------------------------------------------
    // LOAD LINE
    // ----------------------------------------------------------

    final path = Path();

    for (int i = 0; i < values.length; i++) {
      final load = values[i].clamp(0.0, 10.0).toDouble();

      final x = size.width * i / (values.length - 1);

      final normalized = load / 10.0;

      final y = size.height - normalized * (size.height - 18) - 9;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final linePaint = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    // ----------------------------------------------------------
    // POINTS
    // ----------------------------------------------------------

    final pointPaint = Paint()..color = const Color(0xFF5EEAD4);

    for (int i = 0; i < values.length; i++) {
      final load = values[i].clamp(0.0, 10.0).toDouble();

      final x = size.width * i / (values.length - 1);

      final y = size.height - (load / 10.0) * (size.height - 18) - 9;

      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }

    // ----------------------------------------------------------
    // WARNING LINE = 7 KG
    // ----------------------------------------------------------

    final warningPaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.55)
      ..strokeWidth = 1.5;

    final warningY = size.height - (7.0 / 10.0) * (size.height - 18) - 9;

    canvas.drawLine(
      Offset(0, warningY),
      Offset(size.width, warningY),
      warningPaint,
    );

    // ----------------------------------------------------------
    // OVERLOAD LINE = 9 KG
    // ----------------------------------------------------------

    final overloadPaint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.55)
      ..strokeWidth = 1.5;

    final overloadY = size.height - (9.0 / 10.0) * (size.height - 18) - 9;

    canvas.drawLine(
      Offset(0, overloadY),
      Offset(size.width, overloadY),
      overloadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LoadChartPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}

// ============================================================
// LOAD ALERT MODEL
// ============================================================

class _LoadAlert {
  const _LoadAlert({
    required this.title,
    required this.message,
    required this.color,
  });

  final String title;

  final String message;

  final Color color;
}
