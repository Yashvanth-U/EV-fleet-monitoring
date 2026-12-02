import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/ev_sensor_data.dart';
import '../models/vehicle_model.dart';
import '../services/ev_data_service.dart';
import '../services/ev_range_predictor.dart';
import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

const Color _bg = Color(0xFF071426);
const Color _panel = Color(0xFF091D35);
const Color _panel2 = Color(0xFF102943);
const Color _cyan = Color(0xFF22D3EE);
const Color _teal = Color(0xFF2DD4BF);
const Color _green = Color(0xFF10E981);
const Color _amber = Color(0xFFFBBF24);
const Color _red = Color(0xFFFB6075);
const Color _purple = Color(0xFFB879FF);
const Color _muted = Color(0xFF94B3D8);
const Color _white = Color(0xFFEAF4FF);

class BatteryScreen extends StatefulWidget {
  static const String routeName = '/battery';

  const BatteryScreen({super.key});

  @override
  State<BatteryScreen> createState() => _BatteryScreenState();
}

class _BatteryScreenState extends State<BatteryScreen> {
  final EvDataService _service = EvDataService();

  late final Stream<EvSensorData> _stream;
  StreamSubscription<EvSensorData>? _historySubscription;

  int _selectedIndex = 0;

  final List<double> _socHistory = [];
  final List<double> _voltageHistory = [];
  final List<double> _currentHistory = [];
  final List<double> _temperatureHistory = [];

  // Cache the last valid telemetry values so temporary invalid/missing
  // fields do not make the dashboard jump to zero or "--".
  double? _lastSoc;
  double? _lastVoltage;
  double? _lastCurrent;
  double? _lastPower;
  double? _lastTemperature1;
  double? _lastTemperature2;
  double? _lastTemperature3;
  double? _lastTemperature4;
  double? _lastLoad;
  double? _lastSpeed;
  double? _lastCapacityWh;
  double? _lastCapacityAh;
  double? _lastConsumption;
  double? _lastBatteryMassKg;
  double? _lastBatteryVolumeL;
  DateTime? _lastTelemetryUpdated;

  static const int _maxHistory = 120;

  final List<VehicleModel> _vehicles = const [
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
      load: 0,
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

  bool get _isUser => SessionService.instance.isUser;

  String get _assignedVehicleId => SessionService.instance.assignedVehicleId;

  VehicleModel get _vehicle {
    if (_isUser) {
      final index = _vehicles.indexWhere((v) => v.id == _assignedVehicleId);
      return _vehicles[index < 0 ? 0 : index];
    }
    return _vehicles[_selectedIndex];
  }

  @override
  void initState() {
    super.initState();

    final assigned = _vehicles.indexWhere((v) => v.id == _assignedVehicleId);

    if (_isUser && assigned >= 0) {
      _selectedIndex = assigned;
    }

    _stream = _service.getSensorStream().asBroadcastStream();
    _historySubscription = _stream.listen(_recordHistory);
  }

  void _append(List<double> list, double value) {
    if (!value.isFinite) return;
    list.add(value);
    if (list.length > _maxHistory) {
      list.removeAt(0);
    }
  }

  void _recordHistory(EvSensorData d) {
    if (!mounted || !d.documentExists) return;

    if (d.batteryPercentageValid &&
        d.batteryPercentage.isFinite &&
        d.batteryPercentage >= 0 &&
        d.batteryPercentage <= 100) {
      _lastSoc = d.batteryPercentage;
      _append(_socHistory, d.batteryPercentage);
    }

    if (d.voltageValid &&
        !d.voltagePackMismatch &&
        d.voltage.isFinite &&
        d.voltage > 0) {
      _lastVoltage = d.voltage;
      _append(_voltageHistory, d.voltage);
    }

    if (d.currentValid && d.current.isFinite) {
      _lastCurrent = d.current;
      _append(_currentHistory, d.current.abs());
    }

    if (d.powerValid &&
        !d.voltagePackMismatch &&
        d.power.isFinite &&
        d.power >= 0) {
      _lastPower = d.power;
    }

    if (d.temperature1Valid && d.temperature1 >= -50 && d.temperature1 <= 125) {
      _lastTemperature1 = d.temperature1;
    }
    if (d.temperature2Valid && d.temperature2 >= -50 && d.temperature2 <= 125) {
      _lastTemperature2 = d.temperature2;
    }
    if (d.temperature3Valid && d.temperature3 >= -50 && d.temperature3 <= 125) {
      _lastTemperature3 = d.temperature3;
    }
    if (d.temperature4Valid && d.temperature4 >= -50 && d.temperature4 <= 125) {
      _lastTemperature4 = d.temperature4;
    }

    final temps = <double>[
      ?_lastTemperature1,
      ?_lastTemperature2,
      ?_lastTemperature3,
      ?_lastTemperature4,
    ];

    if (temps.isNotEmpty) {
      _append(_temperatureHistory, temps.reduce((a, b) => a > b ? a : b));
    }

    if (d.loadValid && d.load.isFinite && d.load >= 0) {
      _lastLoad = d.load;
    }

    if (d.speedValid && d.speed.isFinite && d.speed >= 0) {
      _lastSpeed = d.speed;
    }

    if (d.batteryCapacityWhValid &&
        d.batteryCapacityWh.isFinite &&
        d.batteryCapacityWh > 0) {
      _lastCapacityWh = d.batteryCapacityWh;
    }

    if (d.batteryCapacityAhValid &&
        d.batteryCapacityAh.isFinite &&
        d.batteryCapacityAh > 0) {
      _lastCapacityAh = d.batteryCapacityAh;
    }

    if (d.batteryMassKgValid &&
        d.batteryMassKg.isFinite &&
        d.batteryMassKg > 0) {
      _lastBatteryMassKg = d.batteryMassKg;
    }

    if (d.batteryVolumeLValid &&
        d.batteryVolumeL.isFinite &&
        d.batteryVolumeL > 0) {
      _lastBatteryVolumeL = d.batteryVolumeL;
    }

    if (d.energyConsumptionWhPerKmValid &&
        d.energyConsumptionWhPerKm.isFinite &&
        d.energyConsumptionWhPerKm > 0) {
      _lastConsumption = d.energyConsumptionWhPerKm;
    } else if (d.powerValid &&
        !d.voltagePackMismatch &&
        d.speedValid &&
        d.speed > 1 &&
        d.power >= 0) {
      // Fallback estimate: W / (km/h) = Wh/km.
      _lastConsumption = d.power / d.speed;
    }

    if (d.lastUpdated != null) {
      _lastTelemetryUpdated = d.lastUpdated;
    }

    setState(() {});
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    super.dispose();
  }

  void _navigate(BuildContext context, int index) {
    const routes = <int, String>{
      0: '/dashboard',
      1: '/vehicles',
      2: '/tracking',
      4: '/load-monitoring',
      5: '/route-optimization',
      6: '/alerts',
      7: '/analytics',
      8: '/settings',
    };

    if (index == 3) return;

    if (index == 9) {
      SessionService.instance.logout();
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      return;
    }

    final route = routes[index];
    if (route != null) {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  String _month(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return names[month - 1];
  }

  String _formatTime(DateTime? time) {
    if (time == null) return 'Timestamp unavailable';

    final t = time.toLocal();
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final suffix = t.hour >= 12 ? 'PM' : 'AM';

    return '${t.day} ${_month(t.month)} ${t.year}, '
        '$hour:$minute $suffix';
  }

  double _demoVoltage(String id) {
    switch (id) {
      case 'EV-02':
        return 11.8;
      case 'EV-03':
        return 10.9;
      case 'EV-04':
        return 12.0;
      default:
        return 0;
    }
  }

  double _demoCurrent(String id) {
    switch (id) {
      case 'EV-02':
        return 2.4;
      case 'EV-03':
        return 8.2;
      case 'EV-04':
        return 3.8;
      default:
        return 0;
    }
  }

  double _demoSpeed(String id) {
    switch (id) {
      case 'EV-02':
        return 0;
      case 'EV-03':
        return 18.5;
      case 'EV-04':
        return 32;
      default:
        return 0;
    }
  }

  double _demoConsumption(String id) {
    switch (id) {
      case 'EV-02':
        return 155;
      case 'EV-03':
        return 190;
      case 'EV-04':
        return 148;
      default:
        return 0;
    }
  }

  List<double> _demoTemperatures(VehicleModel v) => [
    v.temperature.toDouble(),
    v.temperature.toDouble() + 0.5,
    v.temperature.toDouble() - 0.2,
    v.temperature.toDouble() + 0.3,
  ];

  double _maxTemperature(List<double> values) {
    final valid = values.where((v) => v >= -50 && v <= 125).toList();
    if (valid.isEmpty) return 0;
    return valid.reduce((a, b) => a > b ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicle;
    final isReal = vehicle.id == 'EV-01';

    return StreamBuilder<EvSensorData>(
      stream: _stream,
      builder: (context, snapshot) {
        final d = snapshot.data;
        final live = isReal && d != null && d.documentExists;

        final batteryValid = isReal
            ? ((d?.batteryPercentageValid ?? false) || _lastSoc != null)
            : true;

        final battery = isReal
            ? ((d?.batteryPercentageValid ?? false)
                  ? d!.batteryPercentage
                  : (_lastSoc ?? 0.0))
            : vehicle.batteryPercentage.toDouble();

        final currentVoltageValid =
            isReal &&
            (d?.voltageValid ?? false) &&
            !(d?.voltagePackMismatch ?? false);

        final voltageValid = isReal
            ? (currentVoltageValid || _lastVoltage != null)
            : true;

        final voltage = isReal
            ? (currentVoltageValid ? d!.voltage : (_lastVoltage ?? 0.0))
            : _demoVoltage(vehicle.id);

        final currentCurrentValid = isReal && (d?.currentValid ?? false);

        final currentValid = isReal
            ? (currentCurrentValid || _lastCurrent != null)
            : true;

        final current = isReal
            ? (currentCurrentValid
                  ? d!.current.abs()
                  : (_lastCurrent?.abs() ?? 0.0))
            : _demoCurrent(vehicle.id);

        // Firebase current is stored in milliamps (mA). Convert to amps
        // only for threshold calculations; keep the UI value in mA.
        final currentAmps = current / 1000.0;

        final currentPowerValid =
            isReal &&
            (d?.powerValid ?? false) &&
            currentVoltageValid &&
            !(d?.voltagePackMismatch ?? false);

        final powerValid = isReal
            ? (currentPowerValid || _lastPower != null)
            : true;

        final power = isReal
            ? (currentPowerValid ? d!.power : (_lastPower ?? 0.0))
            : voltage * current;

        final temperatures = isReal
            ? <double?>[
                (d?.temperature1Valid == true &&
                        d!.temperature1 >= -50 &&
                        d.temperature1 <= 125)
                    ? d.temperature1
                    : _lastTemperature1,
                (d?.temperature2Valid == true &&
                        d!.temperature2 >= -50 &&
                        d.temperature2 <= 125)
                    ? d.temperature2
                    : _lastTemperature2,
                (d?.temperature3Valid == true &&
                        d!.temperature3 >= -50 &&
                        d.temperature3 <= 125)
                    ? d.temperature3
                    : _lastTemperature3,
                (d?.temperature4Valid == true &&
                        d!.temperature4 >= -50 &&
                        d.temperature4 <= 125)
                    ? d.temperature4
                    : _lastTemperature4,
              ]
            : _demoTemperatures(vehicle).map<double?>((v) => v).toList();

        final validTemperatureValues = temperatures
            .whereType<double>()
            .toList();
        final tempValid = validTemperatureValues.isNotEmpty;
        final maxTemp = _maxTemperature(validTemperatureValues);

        final currentLoadValid = isReal && (d?.loadValid ?? false);
        final loadValid = isReal
            ? (currentLoadValid || _lastLoad != null)
            : true;
        final load = isReal
            ? (currentLoadValid ? d!.load : (_lastLoad ?? 0.0))
            : vehicle.load;

        final currentSpeedValid = isReal && (d?.speedValid ?? false);
        final speedValid = isReal
            ? (currentSpeedValid || _lastSpeed != null)
            : true;
        final speed = isReal
            ? (currentSpeedValid ? d!.speed : (_lastSpeed ?? 0.0))
            : _demoSpeed(vehicle.id);

        final capacityWh = isReal
            ? ((d?.batteryCapacityWhValid ?? false)
                  ? d!.batteryCapacityWh
                  : (_lastCapacityWh ?? 22.2))
            : 22.2;

        final capacityAh = isReal
            ? ((d?.batteryCapacityAhValid ?? false)
                  ? d!.batteryCapacityAh
                  : (_lastCapacityAh ?? 2.0))
            : 2.0;

        final remainingWh = batteryValid ? capacityWh * battery / 100 : 0.0;
        final usedWh = batteryValid ? capacityWh - remainingWh : 0.0;

        final currentConsumptionValid =
            isReal && (d?.energyConsumptionWhPerKmValid ?? false);

        final calculatedConsumption = powerValid && speedValid && speed > 1
            ? power / speed
            : null;

        final consumptionValid = isReal
            ? (currentConsumptionValid ||
                  _lastConsumption != null ||
                  calculatedConsumption != null)
            : true;

        final consumption = isReal
            ? (currentConsumptionValid
                  ? d!.energyConsumptionWhPerKm
                  : (_lastConsumption ?? calculatedConsumption ?? 0.0))
            : _demoConsumption(vehicle.id);

        final prediction = isReal
            ? EvRangePredictor.predict(
                data: d,
                batteryPercentage: battery,
                batteryPercentageValid: batteryValid,
              )
            : null;

        final rangeValid = isReal
            ? (prediction?.rangeAvailable ?? false)
            : consumption > 0 && batteryValid;

        final range = isReal
            ? (rangeValid ? prediction!.rangeKm : 0.0)
            : (consumption > 0 ? remainingWh / consumption : 0.0);

        final safetyInputs =
            batteryValid && currentValid && tempValid && loadValid;

        final safety = !safetyInputs
            ? 'DATA UNAVAILABLE'
            : (battery <= 10 ||
                  maxTemp >= 50 ||
                  currentAmps >= 30 ||
                  load >= 10)
            ? 'CRITICAL'
            : (battery < 25 || maxTemp > 40 || currentAmps > 22 || load >= 9)
            ? 'WARNING'
            : 'NORMAL';

        final safetyColor = safety == 'CRITICAL'
            ? _red
            : safety == 'WARNING'
            ? _amber
            : safety == 'NORMAL'
            ? _green
            : _muted;

        final conditionAvailable =
            batteryValid && currentValid && tempValid && loadValid;

        final condition = conditionAvailable
            ? (100.0 -
                      (battery < 10
                          ? 35.0
                          : battery < 25
                          ? 25.0
                          : battery < 50
                          ? 8.0
                          : 0.0) -
                      (maxTemp >= 50
                          ? 30.0
                          : maxTemp > 40
                          ? 20.0
                          : maxTemp > 35
                          ? 7.0
                          : 0.0) -
                      (currentAmps >= 30
                          ? 20.0
                          : currentAmps > 22
                          ? 10.0
                          : 0.0) -
                      (load >= 9
                          ? 20.0
                          : load >= 7
                          ? 8.0
                          : 0.0))
                  .clamp(0.0, 100.0)
                  .toDouble()
            : 0.0;

        final warnings = <String>[];

        if (isReal && !live) {
          warnings.add(
            'EV-01 live Firestore data is unavailable. '
            'Demo readings are not substituted.',
          );
        } else if (isReal && d != null) {
          if (d.voltagePackMismatch) {
            warnings.add(
              'INA219 voltage is outside the configured measurement '
              'range. Check the sensor wiring and measurement point. '
              'This reading is excluded from power/range calculations.',
            );
          }

          if (d.isStale) {
            warnings.add('Telemetry is stale. Check ESP32 connectivity.');
          } else if (!d.freshnessKnown) {
            warnings.add(
              'lastUpdated is missing; data freshness cannot be verified.',
            );
          }
        }

        final chargingStatus = isReal
            ? (!currentValid
                  ? 'Unknown'
                  : d!.current < 0
                  ? 'Charging'
                  : 'Discharging')
            : vehicle.status;

        return AppNavigationShell(
          selectedIndex: 3,
          title: _isUser ? 'My Battery' : 'Battery Monitoring',
          subtitle:
              'Battery health, 4-point thermal monitoring and intelligent prediction',
          onNavigationSelected: (index) => _navigate(context, index),
          body: Container(
            color: _bg,
            padding: const EdgeInsets.all(14),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _VehicleHeader(
                    vehicle: vehicle,
                    live: live,
                    safety: safety,
                    safetyColor: safetyColor,
                    vehicles: _vehicles,
                    selectedIndex: _selectedIndex,
                    isUser: _isUser,
                    assignedVehicleId: _assignedVehicleId,
                    onChanged: (index) {
                      if (!_isUser) {
                        setState(() => _selectedIndex = index);
                      }
                    },
                  ),
                  if (warnings.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _WarningBanner(messages: warnings),
                  ],
                  const SizedBox(height: 12),

                  _ResponsiveCards(
                    children: [
                      _MetricCard(
                        label: 'State of Charge',
                        value: batteryValid
                            ? '${battery.toStringAsFixed(1)}%'
                            : '--',
                        detail: '(SoC)',
                        icon: Icons.battery_charging_full,
                        color: _green,
                        progress: batteryValid ? battery / 100 : null,
                      ),
                      _MetricCard(
                        label: 'Battery Voltage',
                        value: voltageValid
                            ? '${voltage.toStringAsFixed(2)} V'
                            : '--',
                        detail: 'Pack voltage',
                        icon: Icons.bolt,
                        color: _cyan,
                      ),
                      _MetricCard(
                        label: 'Current',
                        value: currentValid
                            ? '${current.toStringAsFixed(2)} mA'
                            : '--',
                        detail: chargingStatus,
                        icon: Icons.flash_on,
                        color: _teal,
                      ),

                      _MetricCard(
                        label: 'Power',
                        value: powerValid
                            ? '${power.toStringAsFixed(2)} W'
                            : '--',
                        detail: isReal ? 'Live Firestore power' : 'Demo power',
                        icon: Icons.electric_bolt,
                        color: _purple,
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  _ResponsiveCards(
                    children: [
                      _TemperatureMetric(
                        temperatures: temperatures,
                        valid: tempValid,
                      ),
                      _MetricCard(
                        label: 'Load (Cargo Weight)',
                        value: loadValid
                            ? '${load.toStringAsFixed(2)} kg'
                            : '--',
                        detail: 'Load-cell measurement',
                        icon: Icons.scale,
                        color: _amber,
                      ),
                      _MetricCard(
                        label: 'Vehicle Speed',
                        value: speedValid
                            ? '${speed.toStringAsFixed(1)} km/h'
                            : '--',
                        detail: 'Vehicle telemetry',
                        icon: Icons.speed,
                        color: _teal,
                      ),
                      _MetricCard(
                        label: 'Estimated Range',
                        value: rangeValid
                            ? '${range.toStringAsFixed(1)} km'
                            : '--',
                        detail: rangeValid
                            ? 'Estimated from available inputs'
                            : 'Calibration needed',
                        icon: Icons.route,
                        color: _green,
                      ),
                      _MetricCard(
                        label: 'Energy Consumption',
                        value: consumptionValid
                            ? '${consumption.toStringAsFixed(4)} Wh/km'
                            : '--',
                        detail: 'Calibrated consumption',
                        icon: Icons.battery_saver,
                        color: _cyan,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _ResponsivePanels(
                    fractions: const [36, 64],
                    children: [
                      _Panel(
                        title: 'Battery Details',
                        icon: Icons.battery_full,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ValueRow(
                              'Battery Capacity (Nominal)',
                              '${capacityWh.toStringAsFixed(2)} Wh',
                            ),
                            _ValueRow(
                              'Battery Capacity (Ah)',
                              '${capacityAh.toStringAsFixed(2)} Ah',
                            ),
                            _ValueRow(
                              'Remaining Energy',
                              batteryValid
                                  ? '${remainingWh.toStringAsFixed(4)} Wh'
                                  : '--',
                            ),
                            _ValueRow(
                              'Used Energy',
                              batteryValid
                                  ? '${usedWh.toStringAsFixed(4)} Wh'
                                  : '--',
                            ),
                            _ValueRow(
                              'Battery Mass',
                              isReal
                                  ? ((d?.batteryMassKgValid ?? false)
                                        ? '${d!.batteryMassKg.toStringAsFixed(2)} kg'
                                        : (_lastBatteryMassKg == null
                                              ? '--'
                                              : '${_lastBatteryMassKg!.toStringAsFixed(2)} kg'))
                                  : '--',
                            ),
                            _ValueRow(
                              'Battery Volume',
                              isReal
                                  ? ((d?.batteryVolumeLValid ?? false)
                                        ? '${d!.batteryVolumeL.toStringAsFixed(2)} L'
                                        : (_lastBatteryVolumeL == null
                                              ? '--'
                                              : '${_lastBatteryVolumeL!.toStringAsFixed(2)} L'))
                                  : '--',
                            ),
                            _ValueRow(
                              'Operating Condition',
                              safety,
                              valueColor: safetyColor,
                            ),
                          ],
                        ),
                      ),
                      _Panel(
                        title: 'Battery Voltage Trend',
                        icon: Icons.monitor_heart,
                        subtitle: 'Live session readings',
                        child: SizedBox(
                          height: 230,
                          child: _HistoryChart(
                            values: isReal ? _voltageHistory : [],
                            color: _green,
                            unit: 'V',
                            emptyMessage: voltageValid
                                ? 'Collecting voltage readings...'
                                : 'Waiting for valid voltage',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _ResponsivePanels(
                    fractions: const [50, 50],
                    children: [
                      _Panel(
                        title: 'Estimated Range & Efficiency',
                        icon: Icons.speed,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final compact = constraints.maxWidth < 620;
                                final truck = const _RangeTruckIllustration();
                                final metrics = Wrap(
                                  spacing: 14,
                                  runSpacing: 12,
                                  children: [
                                    _RangeMetric(
                                      icon: Icons.location_on,
                                      label: 'Current Range',
                                      value: rangeValid
                                          ? '${range.toStringAsFixed(1)} km'
                                          : '--',
                                      color: _cyan,
                                    ),
                                    _RangeMetric(
                                      icon: Icons.alt_route,
                                      label: 'Full Charge Range',
                                      value: rangeValid && battery > 0
                                          ? '${(range * 100 / battery).toStringAsFixed(1)} km'
                                          : '--',
                                      color: _green,
                                    ),
                                    _RangeMetric(
                                      icon: Icons.bolt,
                                      label: 'Energy per km',
                                      value: consumptionValid
                                          ? '${consumption.toStringAsFixed(4)} Wh/km'
                                          : '--',
                                      color: _teal,
                                    ),
                                  ],
                                );
                                if (compact) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      truck,
                                      const SizedBox(height: 12),
                                      metrics,
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 150,
                                      height: 105,
                                      child: truck,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: metrics),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            const _RouteProgressLine(),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 18,
                              runSpacing: 6,
                              children: [
                                _RangeMeta(
                                  label: 'Vehicle Load',
                                  value: loadValid
                                      ? '${load.toStringAsFixed(2)} kg'
                                      : '--',
                                ),
                                _RangeMeta(
                                  label: 'Condition Score',
                                  value: conditionAvailable
                                      ? '${condition.toStringAsFixed(0)}/100'
                                      : '--',
                                  valueColor: conditionAvailable
                                      ? (condition >= 70 ? _green : _amber)
                                      : _muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isReal
                                  ? (prediction?.detail ??
                                        'Waiting for valid prediction inputs.')
                                  : 'Demo estimates; not live telemetry.',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Panel(
                        title: 'System Status',
                        icon: Icons.verified_user,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StatusRow(
                              'Battery',
                              batteryValid ? safety : 'Unavailable',
                              batteryValid ? safetyColor : _muted,
                            ),
                            _StatusRow(
                              'Motor',
                              currentValid ? 'Data available' : 'Unavailable',
                              currentValid ? _green : _muted,
                            ),
                            _StatusRow(
                              'Sensors',
                              tempValid ? 'Data available' : 'Unavailable',
                              tempValid ? _green : _muted,
                            ),
                            _StatusRow(
                              'Connectivity',
                              live
                                  ? 'Online'
                                  : isReal
                                  ? 'No live data'
                                  : 'Demo',
                              live
                                  ? _green
                                  : isReal
                                  ? _amber
                                  : _cyan,
                            ),
                            const Divider(color: Color(0xFF25415E)),
                            _ValueRow(
                              'Last Updated',
                              isReal
                                  ? _formatTime(
                                      d?.lastUpdated ?? _lastTelemetryUpdated,
                                    )
                                  : 'Demo data',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  BatteryAnalyticsCharts(
                    key: ValueKey(vehicle.id),
                    vehicleId: vehicle.id,
                    stream: _stream,
                    initialData: d,
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VehicleHeader extends StatelessWidget {
  const _VehicleHeader({
    required this.vehicle,
    required this.live,
    required this.safety,
    required this.safetyColor,
    required this.vehicles,
    required this.selectedIndex,
    required this.isUser,
    required this.assignedVehicleId,
    required this.onChanged,
  });

  final VehicleModel vehicle;
  final bool live;
  final String safety;
  final Color safetyColor;
  final List<VehicleModel> vehicles;
  final int selectedIndex;
  final bool isUser;
  final String assignedVehicleId;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF153D60)),
        borderRadius: BorderRadius.circular(15),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final heading = Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.battery_charging_full,
                  color: _teal,
                  size: 30,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.id,
                      style: const TextStyle(
                        color: _white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      vehicle.locationStatus,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    Text(
                      live
                          ? '● Live Data'
                          : vehicle.id == 'EV-01'
                          ? '● Waiting for live data'
                          : '● Demo Data',
                      style: TextStyle(
                        color: live
                            ? _green
                            : vehicle.id == 'EV-01'
                            ? _amber
                            : _cyan,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final controls = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Pill(
                label: vehicle.id == 'EV-01'
                    ? live
                          ? 'FIREBASE'
                          : 'NO LIVE DATA'
                    : 'DEMO',
                color: vehicle.id == 'EV-01' && live ? _green : _cyan,
                icon: Icons.sensors,
              ),
              _Pill(
                label: safety,
                color: safetyColor,
                icon: Icons.check_circle,
              ),
              if (isUser)
                _Pill(
                  label: 'Assigned: $assignedVehicleId',
                  color: _teal,
                  icon: Icons.lock_outline,
                )
              else
                SizedBox(
                  width: 145,
                  child: DropdownButtonFormField<int>(
                    initialValue: selectedIndex,
                    dropdownColor: _panel2,
                    style: const TextStyle(color: _white),
                    decoration: const InputDecoration(
                      labelText: 'Vehicle',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(
                      vehicles.length,
                      (i) => DropdownMenuItem<int>(
                        value: i,
                        child: Text(vehicles[i].id),
                      ),
                    ),
                    onChanged: (value) {
                      if (value != null) onChanged(value);
                    },
                  ),
                ),
            ],
          );

          if (constraints.maxWidth < 800) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 12), controls],
            );
          }

          return Row(
            children: [
              Expanded(child: heading),
              const SizedBox(width: 12),
              Flexible(child: controls),
            ],
          );
        },
      ),
    );
  }
}

class _ResponsiveCards extends StatelessWidget {
  const _ResponsiveCards({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;

        final columns = constraints.maxWidth >= 1200
            ? 6
            : constraints.maxWidth >= 850
            ? 3
            : constraints.maxWidth >= 500
            ? 2
            : 1;

        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
    this.progress,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF12375A)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (progress != null) ...[
                SizedBox(
                  width: 38,
                  height: 38,
                  child: CircularProgressIndicator(
                    value: progress!.clamp(0.0, 1.0),
                    strokeWidth: 5,
                    backgroundColor: const Color(0xFF223A53),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _TemperatureMetric extends StatelessWidget {
  const _TemperatureMetric({required this.temperatures, required this.valid});

  final List<double?> temperatures;
  final bool valid;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF12375A)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.thermostat, color: _red, size: 23),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Temperature (°C)',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(4, (i) {
              final available =
                  i < temperatures.length && temperatures[i] != null;
              final value = available ? temperatures[i]! : 0.0;

              final color = !available
                  ? _muted
                  : value >= 50
                  ? _red
                  : value > 40
                  ? _amber
                  : _green;

              return Expanded(
                child: Column(
                  children: [
                    Text(
                      'T${i + 1}',
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      available ? value.toStringAsFixed(1) : '--',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 5),
          Text(
            valid ? 'Four-point thermal monitoring' : 'No valid readings',
            style: const TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _ResponsivePanels extends StatelessWidget {
  const _ResponsivePanels({required this.children, required this.fractions});

  final List<Widget> children;
  final List<int> fractions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children
                .map(
                  (child) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: child,
                  ),
                )
                .toList(),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(flex: fractions[i], child: children[i]),
            ],
          ],
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF12375A)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _cyan, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(
              subtitle!,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _RangeMetric extends StatelessWidget {
  const _RangeMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 145,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(color: _muted, fontSize: 10),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

class _RangeMeta extends StatelessWidget {
  const _RangeMeta({
    required this.label,
    required this.value,
    this.valueColor = _white,
  });
  final String label;
  final String value;
  final Color valueColor;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$label  ', style: const TextStyle(color: _muted, fontSize: 10)),
      Text(
        value,
        style: TextStyle(
          color: valueColor,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _RangeTruckIllustration extends StatelessWidget {
  const _RangeTruckIllustration();
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: const LinearGradient(
        colors: [Color(0x0020D9E8), Color(0x2220D9E8)],
      ),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 8,
          right: 8,
          bottom: 17,
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .55),
              boxShadow: [
                BoxShadow(color: _cyan.withValues(alpha: .35), blurRadius: 8),
              ],
            ),
          ),
        ),
        const Icon(Icons.local_shipping, size: 88, color: _cyan),
        Positioned(
          top: 10,
          right: 13,
          child: Icon(Icons.eco, size: 20, color: _green.withValues(alpha: .9)),
        ),
      ],
    ),
  );
}

class _RouteProgressLine extends StatelessWidget {
  const _RouteProgressLine();
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.location_on, color: _green, size: 19),
      const SizedBox(width: 4),
      Expanded(
        child: Container(
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0x1820D9E8),
            border: Border.all(color: _cyan.withValues(alpha: .55)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                9,
                (_) => Container(
                  width: 9,
                  height: 2,
                  color: _cyan.withValues(alpha: .7),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 4),
      const Icon(Icons.flag, color: _amber, size: 18),
    ],
  );
}

class _ValueRow extends StatelessWidget {
  const _ValueRow(this.label, this.value, {this.valueColor = _white});

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow(this.label, this.status, this.color);

  final String label;
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 7, color: _muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ),
          Flexible(
            child: Text(
              status,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.messages});

  final List<String> messages;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF4B320B).withValues(alpha: 0.45),
        border: Border.all(color: _amber.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: _amber),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: messages
                  .map(
                    (message) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({
    required this.values,
    required this.color,
    required this.unit,
    required this.emptyMessage,
  });

  final List<double> values;
  final Color color;
  final String unit;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final valid = values.where((v) => v.isFinite).toList();

    if (valid.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 11),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _LineChartPainter(values: valid, color: color),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Older', style: TextStyle(color: _muted, fontSize: 9)),
            Text(
              'Latest: ${valid.last.toStringAsFixed(2)} $unit',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;

    final grid = Paint()
      ..color = const Color(0xFF1A3B59)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = i * size.height / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    if (values.length == 1) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        4,
        Paint()..color = color,
      );
      return;
    }

    final minimum = values.reduce((a, b) => a < b ? a : b);
    final maximum = values.reduce((a, b) => a > b ? a : b);
    final span = maximum - minimum;
    final safeSpan = span.abs() < 0.001 ? 1.0 : span;
    final path = Path();

    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y =
          size.height -
          ((values[i] - minimum) / safeSpan) * (size.height - 12) -
          6;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y =
          size.height -
          ((values[i] - minimum) / safeSpan) * (size.height - 12) -
          6;

      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) => true;
}

// BATTERY ANALYTICS GRAPHS
// All graphs are kept inside this file so the existing Battery page can be
// replaced with one complete file. Graph samples are collected from live
// EV-01 telemetry while this page is open; no ESP32 code is changed.
// ============================================================================

class BatteryAnalyticsCharts extends StatefulWidget {
  const BatteryAnalyticsCharts({
    super.key,
    required this.vehicleId,
    required this.stream,
    this.initialData,
  });

  final String vehicleId;
  final Stream<EvSensorData> stream;
  final EvSensorData? initialData;

  @override
  State<BatteryAnalyticsCharts> createState() => _BatteryAnalyticsChartsState();
}

class _AnalyticsHistoryCache {
  final List<_AnalyticsTimeSample> voltage = [];
  final List<_AnalyticsTimeSample> current = [];
  final List<_AnalyticsTimeSample> power = [];
  final List<_AnalyticsTimeSample> soc = [];
  final List<_AnalyticsTimeSample> temperature = [];
  final List<_AnalyticsTimeSample> load = [];
  final List<_AnalyticsTimeSample> actualConsumption = [];
  final List<_AnalyticsTimeSample> predictedConsumption = [];

  final List<_AnalyticsXYSample> rangeBySpeed = [];
  final List<_AnalyticsXYSample> energyByDistance = [];
  final List<_AnalyticsXYSample> voltageByLoad = [];

  DateTime? lastTime;
  double? lastPowerW;
  double? lastSpeedKmh;
  double? lastLatitude;
  double? lastLongitude;
  double? lastCapacityWh;
  double totalEnergyWh = 0;
  double totalDistanceKm = 0;
  String? lastSignature;
}

class _BatteryAnalyticsChartsState extends State<BatteryAnalyticsCharts> {
  StreamSubscription<EvSensorData>? _subscription;

  static const int _maxSamples = 120;

  // Keep graph history in memory by vehicle. Temporary stream errors,
  // widget rebuilds and route changes must not erase the plotted samples.
  static final Map<String, _AnalyticsHistoryCache> _historyByVehicle = {};

  late _AnalyticsHistoryCache _history;

  List<_AnalyticsTimeSample> get _voltage => _history.voltage;
  List<_AnalyticsTimeSample> get _current => _history.current;
  List<_AnalyticsTimeSample> get _power => _history.power;
  List<_AnalyticsTimeSample> get _soc => _history.soc;
  List<_AnalyticsTimeSample> get _temperature => _history.temperature;
  List<_AnalyticsTimeSample> get _load => _history.load;
  List<_AnalyticsTimeSample> get _actualConsumption =>
      _history.actualConsumption;
  List<_AnalyticsTimeSample> get _predictedConsumption =>
      _history.predictedConsumption;

  List<_AnalyticsXYSample> get _rangeBySpeed => _history.rangeBySpeed;
  List<_AnalyticsXYSample> get _energyByDistance => _history.energyByDistance;
  List<_AnalyticsXYSample> get _voltageByLoad => _history.voltageByLoad;

  @override
  void initState() {
    super.initState();

    _history = _historyByVehicle.putIfAbsent(
      widget.vehicleId,
      () => _AnalyticsHistoryCache(),
    );

    if (widget.vehicleId == 'EV-01' && widget.initialData != null) {
      _record(widget.initialData!, notify: false);
    }

    _subscribe();
  }

  @override
  void didUpdateWidget(covariant BatteryAnalyticsCharts oldWidget) {
    super.didUpdateWidget(oldWidget);

    final vehicleChanged = oldWidget.vehicleId != widget.vehicleId;
    final streamChanged = oldWidget.stream != widget.stream;

    if (vehicleChanged) {
      _subscription?.cancel();
      _history = _historyByVehicle.putIfAbsent(
        widget.vehicleId,
        () => _AnalyticsHistoryCache(),
      );
    }

    if (vehicleChanged || streamChanged) {
      _subscription?.cancel();
      _subscribe();
    }

    // The parent can rebuild with a new initial snapshot. Recording it is
    // safe because _record ignores an identical telemetry signature.
    if (widget.vehicleId == 'EV-01' && widget.initialData != null) {
      _record(widget.initialData!, notify: false);
    }
  }

  void _subscribe() {
    if (widget.vehicleId != 'EV-01') return;

    _subscription = widget.stream.listen(
      (data) => _record(data),
      onError: (_) {
        // Keep existing chart history if Firestore temporarily errors.
      },
    );
  }

  void _addTime(
    List<_AnalyticsTimeSample> target,
    DateTime time,
    double? value,
  ) {
    if (value == null || !value.isFinite) return;
    target.add(_AnalyticsTimeSample(time, value));
    if (target.length > _maxSamples) target.removeAt(0);
  }

  void _addXY(List<_AnalyticsXYSample> target, double? x, double? y) {
    if (x == null || y == null || !x.isFinite || !y.isFinite) return;
    target.add(_AnalyticsXYSample(x, y));
    if (target.length > _maxSamples) target.removeAt(0);
  }

  void _record(EvSensorData data, {bool notify = true}) {
    if (notify && !mounted) return;
    if (widget.vehicleId != 'EV-01' || !data.documentExists) return;

    final voltageIsValid =
        data.voltageValid && !data.voltagePackMismatch && data.voltage > 0;
    final currentIsValid = data.currentValid && data.current.isFinite;
    final powerIsValid =
        data.powerValid &&
        !data.voltagePackMismatch &&
        data.power.isFinite &&
        data.power >= 0 &&
        data.power <= 5000;
    final socIsValid =
        data.batteryPercentageValid &&
        data.batteryPercentage >= 0 &&
        data.batteryPercentage <= 100;
    final speedIsValid =
        data.speedValid && data.speed.isFinite && data.speed >= 0;
    final loadIsValid = data.loadValid && data.load.isFinite && data.load >= 0;

    // Ignore repeated snapshots of exactly the same telemetry. This prevents
    // unchanged data from being plotted repeatedly when another UI rebuilds.
    final signature = <Object?>[
      data.lastUpdated?.millisecondsSinceEpoch,
      voltageIsValid ? data.voltage : null,
      currentIsValid ? data.current : null,
      powerIsValid ? data.power : null,
      socIsValid ? data.batteryPercentage : null,
      data.temperature1Valid ? data.temperature1 : null,
      data.temperature2Valid ? data.temperature2 : null,
      data.temperature3Valid ? data.temperature3 : null,
      data.temperature4Valid ? data.temperature4 : null,
      speedIsValid ? data.speed : null,
      loadIsValid ? data.load : null,
      data.latitudeValid ? data.latitude : null,
      data.longitudeValid ? data.longitude : null,
      data.energyConsumptionWhPerKmValid ? data.energyConsumptionWhPerKm : null,
    ].join('|');

    if (signature == _history.lastSignature) return;
    _history.lastSignature = signature;

    // Use the reported timestamp only if it advances. A missing or repeated
    // lastUpdated field must not compress all graph points into the same time.
    final reportedTime = data.lastUpdated?.toLocal();
    DateTime time;

    if (reportedTime != null &&
        (_history.lastTime == null ||
            reportedTime.isAfter(_history.lastTime!))) {
      time = reportedTime;
    } else {
      time = DateTime.now();
      if (_history.lastTime != null && !time.isAfter(_history.lastTime!)) {
        time = _history.lastTime!.add(const Duration(milliseconds: 1));
      }
    }

    final previousTime = _history.lastTime;
    final elapsedSeconds = previousTime == null
        ? 0.0
        : time.difference(previousTime).inMilliseconds / 1000.0;

    // Estimate energy and distance between consecutive telemetry readings.
    // Ignore large gaps so reconnects do not create unrealistic totals.
    if (elapsedSeconds > 0 && elapsedSeconds <= 300) {
      if (_history.lastPowerW != null && _history.lastPowerW!.isFinite) {
        _history.totalEnergyWh +=
            _history.lastPowerW! * elapsedSeconds / 3600.0;
      }

      double distanceStepKm = 0;

      if (data.latitudeValid &&
          data.longitudeValid &&
          _history.lastLatitude != null &&
          _history.lastLongitude != null) {
        final gpsDistance = _distanceKm(
          _history.lastLatitude!,
          _history.lastLongitude!,
          data.latitude,
          data.longitude,
        );

        if (gpsDistance > 0.001 && gpsDistance < 1.0) {
          distanceStepKm = gpsDistance;
        }
      }

      if (distanceStepKm == 0 && _history.lastSpeedKmh != null) {
        distanceStepKm = _history.lastSpeedKmh! * elapsedSeconds / 3600.0;
      }

      if (distanceStepKm.isFinite &&
          distanceStepKm >= 0 &&
          distanceStepKm < 1.0) {
        _history.totalDistanceKm += distanceStepKm;
      }
    }

    final double? voltageValue = voltageIsValid ? data.voltage : null;
    final double? currentValue = currentIsValid ? data.current.abs() : null;

    final double? powerValue = powerIsValid
        ? data.power
        : (voltageValue != null && currentValue != null
              ? voltageValue * currentValue
              : null);

    // 1. Battery Voltage vs Time
    _addTime(_voltage, time, voltageValue);

    // 2. Battery Current vs Time
    _addTime(_current, time, currentValue);

    // 3. Battery Power vs Time
    _addTime(_power, time, powerValue);

    // 4. Estimated Battery SOC vs Time
    if (socIsValid) {
      _addTime(_soc, time, data.batteryPercentage);
    }

    // 5. Battery Temperature vs Time (average valid DS18B20 readings).
    final validTemperatures = <double>[
      if (data.temperature1Valid &&
          data.temperature1 >= -50 &&
          data.temperature1 <= 125)
        data.temperature1,
      if (data.temperature2Valid &&
          data.temperature2 >= -50 &&
          data.temperature2 <= 125)
        data.temperature2,
      if (data.temperature3Valid &&
          data.temperature3 >= -50 &&
          data.temperature3 <= 125)
        data.temperature3,
      if (data.temperature4Valid &&
          data.temperature4 >= -50 &&
          data.temperature4 <= 125)
        data.temperature4,
    ];

    double? temperatureValue;
    if (validTemperatures.isNotEmpty) {
      temperatureValue =
          validTemperatures.reduce((a, b) => a + b) / validTemperatures.length;
    } else if (data.temperatureValid &&
        data.temperature >= -50 &&
        data.temperature <= 125) {
      temperatureValue = data.temperature;
    }

    _addTime(_temperature, time, temperatureValue);

    final previousSoc = _soc.isNotEmpty ? _soc.last.value : null;
    final socValue = socIsValid ? data.batteryPercentage : (previousSoc ?? 0.0);
    final socAvailable = socIsValid || previousSoc != null;

    final prediction = EvRangePredictor.predict(
      data: data,
      batteryPercentage: socValue,
      batteryPercentageValid: socAvailable,
    );

    // 6. Predicted Driving Range vs Vehicle Speed
    if (speedIsValid && prediction.rangeAvailable) {
      _addXY(_rangeBySpeed, data.speed, prediction.rangeKm);
    }

    // 7. Load vs Time
    if (loadIsValid) {
      _addTime(_load, time, data.load);
    }

    double? actualConsumption;
    if (data.energyConsumptionWhPerKmValid &&
        data.energyConsumptionWhPerKm.isFinite &&
        data.energyConsumptionWhPerKm > 0) {
      actualConsumption = data.energyConsumptionWhPerKm;
    } else if (_history.totalDistanceKm > 0.02 && _history.totalEnergyWh > 0) {
      actualConsumption = _history.totalEnergyWh / _history.totalDistanceKm;
    } else if (powerValue != null && speedIsValid && data.speed > 1) {
      // Fallback estimate: W / (km/h) = Wh/km.
      actualConsumption = powerValue / data.speed;
    }

    // 8. Energy Consumption vs Distance
    if (_history.totalDistanceKm > 0.001 &&
        actualConsumption != null &&
        actualConsumption.isFinite &&
        actualConsumption > 0) {
      final lastDistance = _energyByDistance.isEmpty
          ? -1.0
          : _energyByDistance.last.x;

      if (_history.totalDistanceKm > lastDistance + 0.001) {
        _addXY(_energyByDistance, _history.totalDistanceKm, actualConsumption);
      }
    }

    // 9. Actual vs Predicted Energy Consumption
    _addTime(_actualConsumption, time, actualConsumption);

    final availableCapacityWh =
        data.batteryCapacityWhValid && data.batteryCapacityWh > 0
        ? data.batteryCapacityWh
        : (_history.lastCapacityWh ?? 22.2);

    if (data.batteryCapacityWhValid && data.batteryCapacityWh > 0) {
      _history.lastCapacityWh = data.batteryCapacityWh;
    }

    final remainingEnergyWh = socAvailable
        ? availableCapacityWh * socValue / 100.0
        : null;

    final double? predictedConsumption =
        prediction.rangeAvailable &&
            prediction.rangeKm > 0 &&
            remainingEnergyWh != null
        ? remainingEnergyWh / prediction.rangeKm
        : null;

    _addTime(_predictedConsumption, time, predictedConsumption);

    // 10. Battery Voltage vs Load
    if (voltageValue != null && loadIsValid) {
      _addXY(_voltageByLoad, data.load, voltageValue);
    }

    _history.lastTime = time;

    // Do not erase the last valid power/speed/GPS when the next snapshot
    // temporarily omits one of those fields.
    if (powerValue != null) {
      _history.lastPowerW = powerValue;
    }
    if (speedIsValid) {
      _history.lastSpeedKmh = data.speed;
    }
    if (data.latitudeValid && data.longitudeValid) {
      _history.lastLatitude = data.latitude;
      _history.lastLongitude = data.longitude;
    }

    if (notify && mounted) setState(() {});
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    final lat1Rad = lat1 * math.pi / 180.0;
    final lat2Rad = lat2 * math.pi / 180.0;
    final deltaLat = (lat2 - lat1) * math.pi / 180.0;
    final deltaLon = (lon2 - lon1) * math.pi / 180.0;
    final a =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1Rad) *
            math.cos(lat2Rad) *
            math.pow(math.sin(deltaLon / 2), 2);
    final safeA = a.clamp(0.0, 1.0).toDouble();
    return earthRadiusKm *
        2 *
        math.atan2(math.sqrt(safeA), math.sqrt(1.0 - safeA));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heading = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF153D60)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.query_stats, color: _cyan, size: 22),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Battery Analytics & Performance Graphs',
                  style: TextStyle(
                    color: _white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Live telemetry trends and calculated battery performance.',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );

    if (widget.vehicleId != 'EV-01') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _panel,
              border: Border.all(color: const Color(0xFF153D60)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Historical graphs use live telemetry from EV-01. Other vehicles '
              'currently show demo readings, so historical graphs are not '
              'generated for them.',
              style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 850 ? 2 : 1;
            final cardWidth =
                (constraints.maxWidth - gap * (columns - 1)) / columns;

            final cards = <Widget>[
              _AnalyticsGraphCard(
                title: 'Battery Voltage vs Time',
                subtitle: 'Voltage (V)',
                child: _AnalyticsTimeChart(
                  samples: _voltage,
                  unit: 'V',
                  color: _green,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Battery Current vs Time',
                subtitle: 'Current magnitude (A)',
                child: _AnalyticsTimeChart(
                  samples: _current,
                  unit: 'A',
                  color: _cyan,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Battery Power vs Time',
                subtitle: 'Power (W)',
                child: _AnalyticsTimeChart(
                  samples: _power,
                  unit: 'W',
                  color: _purple,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Estimated Battery SOC vs Time',
                subtitle: 'State of charge (%)',
                child: _AnalyticsTimeChart(
                  samples: _soc,
                  unit: '%',
                  color: _green,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Battery Temperature vs Time',
                subtitle: 'Average valid temperature (°C)',
                child: _AnalyticsTimeChart(
                  samples: _temperature,
                  unit: '°C',
                  color: _red,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Predicted Driving Range vs Vehicle Speed',
                subtitle: 'X: speed (km/h)  •  Y: range (km)',
                child: _AnalyticsXYChart(
                  points: _rangeBySpeed,
                  color: _purple,
                  connectPoints: true,
                  xLabel: 'Speed (km/h)',
                  yLabel: 'Range (km)',
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Load vs Time',
                subtitle: 'Load-cell measurement (kg)',
                child: _AnalyticsTimeChart(
                  samples: _load,
                  unit: 'kg',
                  color: _amber,
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Energy Consumption vs Distance',
                subtitle: 'X: distance (km)  •  Y: consumption (Wh/km)',
                child: _AnalyticsXYChart(
                  points: _energyByDistance,
                  color: _teal,
                  connectPoints: true,
                  xLabel: 'Distance (km)',
                  yLabel: 'Consumption (Wh/km)',
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Actual vs Predicted Energy Consumption',
                subtitle: 'Consumption (Wh/km)',
                child: _AnalyticsDualTimeChart(
                  first: _actualConsumption,
                  second: _predictedConsumption,
                  firstColor: _cyan,
                  secondColor: _amber,
                  firstLabel: 'Actual',
                  secondLabel: 'Predicted',
                  unit: 'Wh/km',
                ),
              ),
              _AnalyticsGraphCard(
                title: 'Battery Voltage vs Load',
                subtitle: 'X: load (kg)  •  Y: voltage (V)',
                child: _AnalyticsXYChart(
                  points: _voltageByLoad,
                  color: _amber,
                  connectPoints: false,
                  xLabel: 'Load (kg)',
                  yLabel: 'Voltage (V)',
                ),
              ),
            ];

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: cards
                  .map((card) => SizedBox(width: cardWidth, child: card))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Graph history retains the latest valid readings in app memory. '
          'Temporary missing fields and stream errors do not clear the charts. '
          'Energy and distance are estimates from available telemetry; '
          'history is not saved to Firebase.',
          style: TextStyle(color: _muted, fontSize: 10, height: 1.5),
        ),
      ],
    );
  }
}

class _AnalyticsTimeSample {
  const _AnalyticsTimeSample(this.time, this.value);
  final DateTime time;
  final double value;
}

class _AnalyticsXYSample {
  const _AnalyticsXYSample(this.x, this.y);
  final double x;
  final double y;
}

class _AnalyticsGraphCard extends StatelessWidget {
  const _AnalyticsGraphCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: const Color(0xFF153D60)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 12),
          SizedBox(height: 190, child: child),
        ],
      ),
    );
  }
}

class _AnalyticsTimeChart extends StatelessWidget {
  const _AnalyticsTimeChart({
    required this.samples,
    required this.unit,
    required this.color,
  });

  final List<_AnalyticsTimeSample> samples;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (samples.isEmpty) {
      return const Center(
        child: Text(
          'Collecting live readings...',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _AnalyticsTimePainter(samples: samples, color: color),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Earlier', style: TextStyle(color: _muted, fontSize: 9)),
            Flexible(
              child: Text(
                'Latest: ${samples.last.value.toStringAsFixed(2)} $unit',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AnalyticsDualTimeChart extends StatelessWidget {
  const _AnalyticsDualTimeChart({
    required this.first,
    required this.second,
    required this.firstColor,
    required this.secondColor,
    required this.firstLabel,
    required this.secondLabel,
    required this.unit,
  });

  final List<_AnalyticsTimeSample> first;
  final List<_AnalyticsTimeSample> second;
  final Color firstColor;
  final Color secondColor;
  final String firstLabel;
  final String secondLabel;
  final String unit;

  @override
  Widget build(BuildContext context) {
    if (first.isEmpty && second.isEmpty) {
      return const Center(
        child: Text(
          'Collecting consumption readings...',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _AnalyticsDualTimePainter(
              first: first,
              second: second,
              firstColor: firstColor,
              secondColor: secondColor,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _AnalyticsLegend(color: firstColor, label: firstLabel),
            _AnalyticsLegend(color: secondColor, label: secondLabel),
          ],
        ),
        const SizedBox(height: 4),
        Text(unit, style: const TextStyle(color: _muted, fontSize: 9)),
      ],
    );
  }
}

class _AnalyticsXYChart extends StatelessWidget {
  const _AnalyticsXYChart({
    required this.points,
    required this.color,
    required this.connectPoints,
    required this.xLabel,
    required this.yLabel,
  });

  final List<_AnalyticsXYSample> points;
  final Color color;
  final bool connectPoints;
  final String xLabel;
  final String yLabel;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const Center(
        child: Text(
          'Collecting data points...',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _AnalyticsXYPainter(
              points: points,
              color: color,
              connectPoints: connectPoints,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$xLabel  •  $yLabel',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 9),
        ),
      ],
    );
  }
}

class _AnalyticsLegend extends StatelessWidget {
  const _AnalyticsLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, color: color, size: 8),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: _muted, fontSize: 9)),
      ],
    );
  }
}

class _AnalyticsTimePainter extends CustomPainter {
  _AnalyticsTimePainter({required this.samples, required this.color});

  final List<_AnalyticsTimeSample> samples;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.isEmpty) return;

    _analyticsDrawGrid(canvas, size);

    var minimum = samples.first.value;
    var maximum = samples.first.value;
    var firstTime = samples.first.time;
    var lastTime = samples.first.time;

    for (final sample in samples) {
      if (sample.value < minimum) minimum = sample.value;
      if (sample.value > maximum) maximum = sample.value;
      if (sample.time.isBefore(firstTime)) firstTime = sample.time;
      if (sample.time.isAfter(lastTime)) lastTime = sample.time;
    }

    if ((maximum - minimum).abs() < 0.000001) {
      minimum -= 1;
      maximum += 1;
    }

    final startMs = firstTime.millisecondsSinceEpoch.toDouble();
    final timeSpan = lastTime.millisecondsSinceEpoch.toDouble() - startMs;

    const left = 7.0;
    const top = 8.0;
    final right = math.max(left + 1, size.width - 7).toDouble();
    final bottom = math.max(top + 1, size.height - 8).toDouble();
    final path = Path();

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final fractionX = timeSpan > 0
          ? (sample.time.millisecondsSinceEpoch - startMs) / timeSpan
          : (samples.length == 1 ? 0.5 : i / (samples.length - 1));
      final x = left + fractionX * (right - left);
      final fractionY = (sample.value - minimum) / (maximum - minimum);
      final y = bottom - fractionY * (bottom - top);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (final sample in samples) {
      final fractionX = timeSpan > 0
          ? (sample.time.millisecondsSinceEpoch - startMs) / timeSpan
          : 0.5;
      final x = left + fractionX * (right - left);
      final fractionY = (sample.value - minimum) / (maximum - minimum);
      final y = bottom - fractionY * (bottom - top);
      canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _AnalyticsTimePainter oldDelegate) => true;
}

class _AnalyticsDualTimePainter extends CustomPainter {
  _AnalyticsDualTimePainter({
    required this.first,
    required this.second,
    required this.firstColor,
    required this.secondColor,
  });

  final List<_AnalyticsTimeSample> first;
  final List<_AnalyticsTimeSample> second;
  final Color firstColor;
  final Color secondColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _analyticsDrawGrid(canvas, size);
    final all = <_AnalyticsTimeSample>[...first, ...second];
    if (all.isEmpty) return;

    var minimum = all.first.value;
    var maximum = all.first.value;
    var firstTime = all.first.time;
    var lastTime = all.first.time;
    for (final sample in all) {
      if (sample.value < minimum) minimum = sample.value;
      if (sample.value > maximum) maximum = sample.value;
      if (sample.time.isBefore(firstTime)) firstTime = sample.time;
      if (sample.time.isAfter(lastTime)) lastTime = sample.time;
    }
    if ((maximum - minimum).abs() < 0.000001) {
      minimum -= 1;
      maximum += 1;
    }
    final startMs = firstTime.millisecondsSinceEpoch.toDouble();
    final timeSpan = lastTime.millisecondsSinceEpoch.toDouble() - startMs;
    _paintLine(
      canvas,
      size,
      first,
      firstColor,
      minimum,
      maximum,
      startMs,
      timeSpan,
    );
    _paintLine(
      canvas,
      size,
      second,
      secondColor,
      minimum,
      maximum,
      startMs,
      timeSpan,
    );
  }

  void _paintLine(
    Canvas canvas,
    Size size,
    List<_AnalyticsTimeSample> samples,
    Color color,
    double minimum,
    double maximum,
    double startMs,
    double timeSpan,
  ) {
    if (samples.isEmpty) return;
    const left = 7.0;
    const top = 8.0;
    final right = math.max(left + 1, size.width - 7).toDouble();
    final bottom = math.max(top + 1, size.height - 8).toDouble();
    final path = Path();

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final fractionX = timeSpan > 0
          ? (sample.time.millisecondsSinceEpoch - startMs) / timeSpan
          : (samples.length == 1 ? 0.5 : i / (samples.length - 1));
      final x = left + fractionX * (right - left);
      final fractionY = (sample.value - minimum) / (maximum - minimum);
      final y = bottom - fractionY * (bottom - top);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final fractionX = timeSpan > 0
          ? (sample.time.millisecondsSinceEpoch - startMs) / timeSpan
          : (samples.length == 1 ? 0.5 : i / (samples.length - 1));
      final x = left + fractionX * (right - left);
      final fractionY = (sample.value - minimum) / (maximum - minimum);
      final y = bottom - fractionY * (bottom - top);
      canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _AnalyticsDualTimePainter oldDelegate) => true;
}

class _AnalyticsXYPainter extends CustomPainter {
  _AnalyticsXYPainter({
    required this.points,
    required this.color,
    required this.connectPoints,
  });

  final List<_AnalyticsXYSample> points;
  final Color color;
  final bool connectPoints;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.isEmpty) return;
    _analyticsDrawGrid(canvas, size);
    final plotted = List<_AnalyticsXYSample>.from(points);
    if (connectPoints) plotted.sort((a, b) => a.x.compareTo(b.x));

    var minX = plotted.first.x;
    var maxX = plotted.first.x;
    var minY = plotted.first.y;
    var maxY = plotted.first.y;
    for (final point in plotted) {
      if (point.x < minX) minX = point.x;
      if (point.x > maxX) maxX = point.x;
      if (point.y < minY) minY = point.y;
      if (point.y > maxY) maxY = point.y;
    }
    if ((maxX - minX).abs() < 0.000001) {
      minX -= 1;
      maxX += 1;
    }
    if ((maxY - minY).abs() < 0.000001) {
      minY -= 1;
      maxY += 1;
    }

    const left = 7.0;
    const top = 8.0;
    final right = math.max(left + 1, size.width - 7).toDouble();
    final bottom = math.max(top + 1, size.height - 8).toDouble();
    final path = Path();

    for (var i = 0; i < plotted.length; i++) {
      final point = plotted[i];
      final x = left + ((point.x - minX) / (maxX - minX)) * (right - left);
      final y = bottom - ((point.y - minY) / (maxY - minY)) * (bottom - top);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    if (connectPoints && plotted.length > 1) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final point in plotted) {
      final x = left + ((point.x - minX) / (maxX - minX)) * (right - left);
      final y = bottom - ((point.y - minY) / (maxY - minY)) * (bottom - top);
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _AnalyticsXYPainter oldDelegate) => true;
}

void _analyticsDrawGrid(Canvas canvas, Size size) {
  final grid = Paint()
    ..color = const Color(0xFF1A3B59)
    ..strokeWidth = 1;

  for (var i = 0; i < 4; i++) {
    final y = i * size.height / 3;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
  }
}
