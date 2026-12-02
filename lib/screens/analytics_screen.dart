import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ev_sensor_data.dart';
import '../services/ev_data_service.dart';
import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

class AnalyticsScreen extends StatefulWidget {
  static const String routeName = '/analytics';

  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final EvDataService _evDataService = EvDataService();

  StreamSubscription<EvSensorData>? _sensorSubscription;

  EvSensorData? _latestData;

  String selectedPeriod = 'Today';

  // ============================================================
  // TIME SERIES HISTORY
  // ============================================================

  final List<_TimedValue> _batteryHistory = [];

  final List<_TimedValue> _temperatureHistory = [];

  final List<_TimedValue> _loadHistory = [];

  final List<_TimedValue> _powerHistory = [];

  final List<_TimedValue> _speedHistory = [];

  final List<_TimedValue> _distanceHistory = [];

  final List<_TimedValue> _rangeHistory = [];

  final List<_TimedValue> _voltageHistory = [];

  final List<_TimedValue> _currentHistory = [];

  final List<_TimedValue> _routeEfficiencyHistory = [];

  // ============================================================
  // GPS / TRIP
  // ============================================================

  double _totalDistanceKm = 0;

  double? _lastLatitude;
  double? _lastLongitude;

  DateTime? _sessionStart;

  // ============================================================
  // ROLE
  // ============================================================

  bool get _isEvUser => SessionService.instance.isUser;

  String get _assignedVehicleId => SessionService.instance.assignedVehicleId;

  @override
  void initState() {
    super.initState();

    _sensorSubscription = _evDataService.getSensorStream().listen(
      (data) {
        _recordSensorData(data);

        if (!mounted) {
          return;
        }

        setState(() {
          _latestData = data;
        });
      },
      onError: (_) {
        // Leave live metrics unavailable if Firestore cannot be read.
      },
    );
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();

    super.dispose();
  }

  // ============================================================
  // PHYSICAL LOAD
  // ============================================================

  double _physicalLoad(double rawLoad) {
    // ESP32 data is already calibrated in kilograms; reject invalid values.
    if (rawLoad < 0 || rawLoad > 10) return 0;
    return rawLoad;
  }

  // ============================================================
  // HISTORY
  // ============================================================

  void _addPoint(List<_TimedValue> list, DateTime time, double value) {
    list.add(_TimedValue(time: time, value: value));

    // Keep last 180 samples in memory.
    if (list.length > 180) {
      list.removeAt(0);
    }
  }

  // ============================================================
  // GPS DISTANCE
  // ============================================================

  bool _validGps(double latitude, double longitude) {
    return latitude.abs() > 0.01 && longitude.abs() > 0.01;
  }

  double _gpsDistanceKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const earthRadiusKm = 6371.0;

    final latitude1 = lat1 * math.pi / 180;

    final latitude2 = lat2 * math.pi / 180;

    final deltaLatitude = (lat2 - lat1) * math.pi / 180;

    final deltaLongitude = (lon2 - lon1) * math.pi / 180;

    final a =
        math.sin(deltaLatitude / 2) * math.sin(deltaLatitude / 2) +
        math.cos(latitude1) *
            math.cos(latitude2) *
            math.sin(deltaLongitude / 2) *
            math.sin(deltaLongitude / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadiusKm * c;
  }

  // ============================================================
  // VEHICLE DATA
  // ============================================================

  double _vehicleBattery(String id) {
    switch (id) {
      case 'EV-01':
        return 82;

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

  double _vehicleTemperature(String id) {
    switch (id) {
      case 'EV-01':
        return 31;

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

  double _vehicleLoad(String id) {
    switch (id) {
      case 'EV-01':
        return 4.2;

      case 'EV-02':
        return 0;

      case 'EV-03':
        return 9.6;

      case 'EV-04':
        return 6.8;

      default:
        return 0;
    }
  }

  // ============================================================
  // HEALTH
  // ============================================================

  double _fleetHealthScore({
    required double battery,
    required double temperature,
    required double load,
  }) {
    double score = 100;

    if (battery < 25) {
      score -= 30;
    } else if (battery < 50) {
      score -= 12;
    }

    if (temperature > 40) {
      score -= 25;
    } else if (temperature > 35) {
      score -= 8;
    }

    if (load >= 9) {
      score -= 25;
    } else if (load >= 7) {
      score -= 10;
    }

    return score.clamp(0.0, 100.0).toDouble();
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
  // ENERGY / RANGE
  // ============================================================

  double _energyImpactFromLoad(double load) {
    final loadPercentage = (load / 10) * 100;

    if (loadPercentage < 40) {
      return loadPercentage * 0.05;
    }

    if (loadPercentage < 70) {
      return 2 + ((loadPercentage - 40) * 0.12);
    }

    return 5.6 + ((loadPercentage - 70) * 0.20);
  }

  double _routeEfficiency({required double load, required double temperature}) {
    double efficiency = 96;

    efficiency -= _energyImpactFromLoad(load);

    if (temperature > 40) {
      efficiency -= 6;
    }

    return efficiency.clamp(50.0, 100.0).toDouble();
  }

  // ============================================================
  // RECORD LIVE DATA
  // ============================================================

  void _recordSensorData(EvSensorData data) {
    if (!data.documentExists || data.isStale) return;
    final now = DateTime.now();
    _sessionStart ??= now;

    if (data.batteryPercentageValid) {
      _addPoint(_batteryHistory, now, data.batteryPercentage);
    }
    if (data.temperatureValid) {
      _addPoint(_temperatureHistory, now, data.temperature);
    }
    if (data.loadValid) {
      _addPoint(_loadHistory, now, _physicalLoad(data.load));
    }
    if (data.speedValid) {
      _addPoint(_speedHistory, now, data.speed);
    }
    if (data.voltageValid && data.currentValid) {
      final powerKw = (data.voltage * data.current.abs()) / 1000;
      _addPoint(_powerHistory, now, powerKw);
      _addPoint(_voltageHistory, now, data.voltage);
      _addPoint(_currentHistory, now, data.current);
    }

    if (data.latitudeValid && data.longitudeValid && _validGps(data.latitude, data.longitude)) {
      if (_lastLatitude != null && _lastLongitude != null) {
        final incrementalDistance = _gpsDistanceKm(
          lat1: _lastLatitude!,
          lon1: _lastLongitude!,
          lat2: data.latitude,
          lon2: data.longitude,
        );
        if (incrementalDistance > 0.001 && incrementalDistance < 5) {
          _totalDistanceKm += incrementalDistance;
        }
      }
      _lastLatitude = data.latitude;
      _lastLongitude = data.longitude;
      _addPoint(_distanceHistory, now, _totalDistanceKm);
    }

    // Range is intentionally not recorded until EV-01's pack capacity and
    // measured Wh/km baseline are configured.
    if (data.loadValid && data.temperatureValid) {
      _addPoint(_routeEfficiencyHistory, now,
          _routeEfficiency(load: data.load, temperature: data.temperature));
    }
  }

  // ============================================================
  // PERIOD FILTER
  // ============================================================

  Duration get _selectedDuration {
    switch (selectedPeriod) {
      case 'This Week':
        return const Duration(days: 7);

      case 'This Month':
        return const Duration(days: 30);

      default:
        return const Duration(days: 1);
    }
  }

  List<_TimedValue> _visible(List<_TimedValue> source) {
    final cutoff = DateTime.now().subtract(_selectedDuration);

    return source.where((point) => point.time.isAfter(cutoff)).toList();
  }

  // ============================================================
  // TRIP ANALYTICS
  // ============================================================

  double get _averageSpeed {
    final values = _visible(_speedHistory);

    if (values.isEmpty) {
      return 0;
    }

    final sum = values.fold<double>(0, (total, point) => total + point.value);

    return sum / values.length;
  }

  double get _batteryUsed {
    final values = _visible(_batteryHistory);

    if (values.length < 2) {
      return 0;
    }

    return math.max(0, values.first.value - values.last.value);
  }

  double get _energyUsedKwh {
    final values = _visible(_powerHistory);

    if (values.length < 2) {
      return 0;
    }

    double energy = 0;

    for (int i = 1; i < values.length; i++) {
      final previous = values[i - 1];

      final current = values[i];

      final hours =
          current.time.difference(previous.time).inMilliseconds / 3600000;

      final averagePower = (previous.value + current.value) / 2;

      energy += averagePower * hours;
    }

    return energy;
  }

  double get _distanceEfficiency {
    final energy = _energyUsedKwh;

    if (energy <= 0.001) {
      return 0;
    }

    return _totalDistanceKm / energy;
  }

  Duration get _sessionDuration {
    if (_sessionStart == null) {
      return Duration.zero;
    }

    return DateTime.now().difference(_sessionStart!);
  }

  String _durationText(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h '
          '${duration.inMinutes.remainder(60)}m';
    }

    return '${duration.inMinutes} min';
  }

  // ============================================================
  // ALERTS
  // ============================================================

  int _criticalAlerts({
    required double battery,
    required double temperature,
    required double load,
  }) {
    int count = 0;

    if (battery <= 10) {
      count++;
    }

    if (temperature >= 50) {
      count++;
    }

    if (load >= 9) {
      count++;
    }

    if (battery <= 20 && temperature >= 40) {
      count++;
    }

    return count;
  }

  int _warningAlerts({
    required double battery,
    required double temperature,
    required double load,
  }) {
    int count = 0;

    if (battery > 10 && battery < 25) {
      count++;
    }

    if (temperature >= 40 && temperature < 50) {
      count++;
    }

    if (load >= 7 && load < 9) {
      count++;
    }

    return count;
  }

  // ============================================================
  // TOP RISK VEHICLE
  // ============================================================

  String _topRiskVehicle() {
    const vehicleIds = ['EV-01', 'EV-02', 'EV-03', 'EV-04'];

    String riskVehicle = vehicleIds.first;

    double lowestScore = double.infinity;

    for (final id in vehicleIds) {
      final score = _fleetHealthScore(
        battery: _vehicleBattery(id),
        temperature: _vehicleTemperature(id),
        load: _vehicleLoad(id),
      );

      if (score < lowestScore) {
        lowestScore = score;

        riskVehicle = id;
      }
    }

    return riskVehicle;
  }

  // ============================================================
  // SMART INSIGHT
  // ============================================================

  String _smartInsight({
    required double battery,
    required double temperature,
    required double load,
    required double health,
  }) {
    if (battery < 25 && temperature >= 40 && load >= 7) {
      return 'High-priority condition detected: low battery, high temperature and elevated vehicle load are occurring together.';
    }

    if (battery < 25) {
      return 'Battery level is low. Charging should be planned before a long route.';
    }

    if (temperature >= 40) {
      return 'Battery temperature requires attention. Reduce heavy operation and continue thermal monitoring.';
    }

    if (load >= 9) {
      return 'Vehicle load is near the prototype overload limit. Reducing cargo can improve energy efficiency.';
    }

    if (health < 70) {
      return 'Vehicle health score is below the preferred operating range. Review battery, temperature and load conditions.';
    }

    if (_totalDistanceKm > 0 && _batteryUsed > 0) {
      return 'Vehicle operation is normal. Distance and battery-use trends are now available for efficiency analysis.';
    }

    return 'Current EV data indicates normal operation with acceptable battery, temperature and load conditions.';
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final data = _latestData;
    final liveConnected = data?.documentExists == true && !(data?.isStale ?? false);
    final batteryAvailable = data?.batteryPercentageValid ?? false;
    final voltageAvailable = data?.voltageValid ?? false;
    final currentAvailable = data?.currentValid ?? false;
    final temperatureAvailable = data?.temperatureValid ?? false;
    final loadAvailable = data?.loadValid ?? false;
    final speedAvailable = data?.speedValid ?? false;
    final powerAvailable = voltageAvailable && currentAvailable;
    final healthAvailable = batteryAvailable && temperatureAvailable && loadAvailable;

    final battery = batteryAvailable ? data!.batteryPercentage : 0.0;
    final voltage = voltageAvailable ? data!.voltage : 0.0;
    final current = currentAvailable ? data!.current : 0.0;
    final temperature = temperatureAvailable ? data!.temperature : 0.0;
    final speed = speedAvailable ? data!.speed : 0.0;
    final load = loadAvailable ? _physicalLoad(data!.load) : 0.0;
    final powerKw = powerAvailable ? (voltage * current.abs()) / 1000 : 0.0;

    final healthScore = healthAvailable
        ? _fleetHealthScore(battery: battery, temperature: temperature, load: load)
        : 0.0;
    final healthLabel = healthAvailable ? _healthLabel(healthScore) : 'Unavailable';
    final healthColor = healthAvailable ? _healthColor(healthScore) : const Color(0xFF94A3B8);

    // No range result is shown until the actual pack capacity and measured
    // energy-per-distance baseline are configured for this prototype.
    const double estimatedRange = -1.0;
    final routeEfficiency = loadAvailable && temperatureAvailable
        ? _routeEfficiency(load: load, temperature: temperature)
        : 0.0;
    final criticalAlerts = (batteryAvailable || temperatureAvailable || loadAvailable)
        ? _criticalAlerts(battery: batteryAvailable ? battery : 100,
            temperature: temperatureAvailable ? temperature : 0,
            load: loadAvailable ? load : 0)
        : 0;
    final warningAlerts = (batteryAvailable || temperatureAvailable || loadAvailable)
        ? _warningAlerts(battery: batteryAvailable ? battery : 100,
            temperature: temperatureAvailable ? temperature : 0,
            load: loadAvailable ? load : 0)
        : 0;
    final smartInsight = !healthAvailable
        ? 'EV-01 telemetry is incomplete. Battery-health and range predictions are withheld until valid sensor readings and battery calibration are available.'
        : _smartInsight(battery: battery, temperature: temperature, load: load, health: healthScore);

    final topRiskVehicle = _isEvUser ? _assignedVehicleId : _topRiskVehicle();

    return AppNavigationShell(
      selectedIndex: 7,

      title: _isEvUser ? 'My EV Analytics' : 'Analytics',

      subtitle: _isEvUser
          ? 'Performance, energy, distance and time-based trends for $_assignedVehicleId'
          : 'Fleet performance, energy, distance and operational intelligence',

      onNavigationSelected: (index) {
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
            Navigator.of(context).pushReplacementNamed('/route-optimization');
            break;

          case 6:
            Navigator.of(context).pushReplacementNamed('/alerts');
            break;

          case 7:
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
      },

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            // ==================================================
            // HEADER
            // ==================================================
            _AnalyticsHeader(
              selectedPeriod: selectedPeriod,

              liveConnected: liveConnected,

              healthScore: healthScore,

              healthColor: healthColor,

              isUser: _isEvUser,

              assignedVehicleId: _assignedVehicleId,

              onChanged: (value) {
                setState(() {
                  selectedPeriod = value;
                });
              },
            ),

            if (!liveConnected || !healthAvailable || !(data?.freshnessKnown ?? false)) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF78350F).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.6)),
                ),
                child: Text(
                  data == null || !data.documentExists
                      ? 'EV-01 Firestore document is unavailable. No demo telemetry is substituted.'
                      : data.isStale
                          ? 'EV-01 telemetry is stale. Check the ESP32 connection.'
                          : !(data.freshnessKnown)
                              ? 'The Firestore document has no lastUpdated timestamp. Freshness cannot be verified yet.'
                              : 'Some EV-01 fields are missing. Unavailable readings and uncalibrated predictions are shown as --.',
                  style: const TextStyle(color: Color(0xFFFDE68A), height: 1.35),
                ),
              ),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 14),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // ==========================================
                    // CURRENT METRICS
                    // ==========================================
                    _SummaryMetrics(
                      battery: battery,

                      temperature: temperature,

                      load: load,

                      speed: speed,

                      powerKw: powerKw,

                      estimatedRange: estimatedRange,

                      healthScore: healthScore,

                      routeEfficiency: routeEfficiency,

                      liveConnected: liveConnected,
                      batteryAvailable: batteryAvailable,
                      temperatureAvailable: temperatureAvailable,
                      loadAvailable: loadAvailable,
                      speedAvailable: speedAvailable,
                      powerAvailable: powerAvailable,
                      rangeAvailable: false,
                      healthAvailable: healthAvailable,
                      isUser: _isEvUser,
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // TRIP SUMMARY
                    // ==========================================
                    _TripSummary(
                      distanceKm: _totalDistanceKm,

                      averageSpeed: _averageSpeed,

                      batteryUsed: _batteryUsed,

                      energyUsed: _energyUsedKwh,

                      efficiency: _distanceEfficiency,

                      sessionDuration: _durationText(_sessionDuration),
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // BATTERY VS TIME + DISTANCE VS TIME
                    // ==========================================
                    _ChartPair(
                      first: _TimeSeriesCard(
                        title: 'Battery Level vs Time',

                        subtitle: 'Battery SoC change over time',

                        icon: Icons.battery_5_bar,

                        points: _visible(_batteryHistory),

                        suffix: '%',

                        minimumY: 0,

                        maximumY: 100,
                      ),

                      second: _TimeSeriesCard(
                        title: 'Distance Travelled vs Time',

                        subtitle: 'Cumulative GPS distance',

                        icon: Icons.route,

                        points: _visible(_distanceHistory),

                        suffix: ' km',

                        minimumY: 0,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // SPEED VS TIME + TEMP VS TIME
                    // ==========================================
                    _ChartPair(
                      first: _TimeSeriesCard(
                        title: 'Speed vs Time',

                        subtitle: 'Vehicle speed profile',

                        icon: Icons.speed,

                        points: _visible(_speedHistory),

                        suffix: ' km/h',

                        minimumY: 0,

                        maximumY: 120,
                      ),

                      second: _TimeSeriesCard(
                        title: 'Temperature vs Time',

                        subtitle: 'Battery thermal behaviour',

                        icon: Icons.thermostat,

                        points: _visible(_temperatureHistory),

                        suffix: '°C',

                        minimumY: 0,

                        maximumY: 60,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // LOAD VS TIME + POWER VS TIME
                    // ==========================================
                    _ChartPair(
                      first: _TimeSeriesCard(
                        title: 'Load vs Time',

                        subtitle: '10 kg prototype load-cell reading',

                        icon: Icons.scale,

                        points: _visible(_loadHistory),

                        suffix: ' kg',

                        minimumY: 0,

                        maximumY: 10,
                      ),

                      second: _TimeSeriesCard(
                        title: 'Power vs Time',

                        subtitle: 'Instant EV power demand',

                        icon: Icons.bolt,

                        points: _visible(_powerHistory),

                        suffix: ' kW',

                        minimumY: 0,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // RANGE VS TIME + VOLTAGE VS TIME
                    // ==========================================
                    _ChartPair(
                      first: _TimeSeriesCard(
                        title: 'Estimated Range vs Time',

                        subtitle: 'Predicted remaining range',

                        icon: Icons.alt_route,

                        points: _visible(_rangeHistory),

                        suffix: ' km',

                        minimumY: 0,
                      ),

                      second: _TimeSeriesCard(
                        title: 'Battery Voltage vs Time',

                        subtitle: 'Battery voltage behaviour',

                        icon: Icons.electric_bolt_outlined,

                        points: _visible(_voltageHistory),

                        suffix: ' V',

                        minimumY: 0,

                        maximumY: 60,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // CURRENT VS TIME + EFFICIENCY VS TIME
                    // ==========================================
                    _ChartPair(
                      first: _TimeSeriesCard(
                        title: 'Battery Current vs Time',

                        subtitle: 'Charging / discharging current',

                        icon: Icons.flash_on,

                        points: _visible(_currentHistory),

                        suffix: ' A',
                      ),

                      second: _TimeSeriesCard(
                        title: 'Route Efficiency vs Time',

                        subtitle: 'Estimated operating efficiency',

                        icon: Icons.energy_savings_leaf_outlined,

                        points: _visible(_routeEfficiencyHistory),

                        suffix: '%',

                        minimumY: 0,

                        maximumY: 100,
                      ),
                    ),

                    // ==========================================
                    // FLEET OWNER COMPARISON
                    // ==========================================
                    if (!_isEvUser) ...[
                      const SizedBox(height: 14),

                      _FleetComparisonCard(
                        liveBattery: battery,

                        liveTemperature: temperature,

                        liveLoad: load,

                        liveSpeed: speed,

                        healthCalculator: _fleetHealthScore,
                      ),
                    ],

                    const SizedBox(height: 14),

                    // ==========================================
                    // ENERGY + ALERT ANALYTICS
                    // ==========================================
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 950;

                        final energy = _EnergyAnalyticsCard(
                          voltage: voltage,
                          current: current,
                          powerKw: powerKw,
                          voltageAvailable: voltageAvailable,
                          currentAvailable: currentAvailable,
                          powerAvailable: powerAvailable,
                          rangeAvailable: false,

                          loadImpact: _energyImpactFromLoad(load),

                          routeEfficiency: routeEfficiency,

                          estimatedRange: estimatedRange,

                          energyUsed: _energyUsedKwh,

                          distance: _totalDistanceKm,
                        );

                        final alerts = _AlertAnalyticsCard(
                          critical: criticalAlerts,

                          warnings: warningAlerts,

                          healthy: criticalAlerts == 0 && warningAlerts == 0,

                          topRiskVehicle: topRiskVehicle,

                          isUser: _isEvUser,

                          vehicleId: _assignedVehicleId,
                        );

                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              Expanded(child: energy),

                              const SizedBox(width: 14),

                              Expanded(child: alerts),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            energy,

                            const SizedBox(height: 14),

                            alerts,
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 14),

                    // ==========================================
                    // INTELLIGENCE
                    // ==========================================
                    _FleetIntelligenceCard(
                      healthScore: healthScore,

                      healthLabel: healthLabel,

                      healthColor: healthColor,

                      battery: battery,

                      temperature: temperature,

                      load: load,

                      speed: speed,

                      estimatedRange: estimatedRange,

                      routeEfficiency: routeEfficiency,

                      topRiskVehicle: topRiskVehicle,

                      smartInsight: smartInsight,

                      isUser: _isEvUser,

                      vehicleId: _assignedVehicleId,

                      distance: _totalDistanceKm,

                      averageSpeed: _averageSpeed,

                      energyUsed: _energyUsedKwh,
                      batteryAvailable: batteryAvailable,
                      temperatureAvailable: temperatureAvailable,
                      loadAvailable: loadAvailable,
                      speedAvailable: speedAvailable,
                      rangeAvailable: false,
                      healthAvailable: healthAvailable,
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
  }
}

// ============================================================
// HEADER
// ============================================================

class _AnalyticsHeader extends StatelessWidget {
  const _AnalyticsHeader({
    required this.selectedPeriod,
    required this.liveConnected,
    required this.healthScore,
    required this.healthColor,
    required this.isUser,
    required this.assignedVehicleId,
    required this.onChanged,
  });

  final String selectedPeriod;

  final bool liveConnected;

  final double healthScore;

  final Color healthColor;

  final bool isUser;

  final String assignedVehicleId;

  final ValueChanged<String> onChanged;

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

                  child: const Icon(
                    Icons.analytics_outlined,

                    color: Color(0xFF5EEAD4),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        isUser
                            ? 'My EV Intelligence'
                            : 'Fleet Intelligence Dashboard',

                        style: const TextStyle(
                          color: Colors.white,

                          fontSize: 17,

                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        isUser
                            ? 'Time-based battery, GPS, energy and performance analytics of $assignedVehicleId'
                            : 'Fleet battery, distance, energy and operational analytics',

                        style: const TextStyle(
                          color: Color(0xFF94A3B8),

                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final controls = <Widget>[
              if (liveConnected)
                const _AnalyticsBadge(
                  label: 'LIVE',

                  icon: Icons.sensors,

                  color: Color(0xFF22C55E),
                ),

              _AnalyticsBadge(
                label: 'HEALTH ${healthScore.toStringAsFixed(0)}%',

                icon: Icons.health_and_safety_outlined,

                color: healthColor,
              ),
            ];

            if (isUser) {
              controls.add(
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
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

            controls.add(
              SizedBox(
                width: 145,

                child: DropdownButtonFormField<String>(
                  initialValue: selectedPeriod,

                  dropdownColor: const Color(0xFF111C2E),

                  style: const TextStyle(color: Colors.white),

                  decoration: const InputDecoration(
                    labelText: 'Period',

                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,

                      vertical: 8,
                    ),
                  ),

                  items: const [
                    DropdownMenuItem(value: 'Today', child: Text('Today')),

                    DropdownMenuItem(
                      value: 'This Week',

                      child: Text('This Week'),
                    ),

                    DropdownMenuItem(
                      value: 'This Month',

                      child: Text('This Month'),
                    ),
                  ],

                  onChanged: (value) {
                    if (value != null) {
                      onChanged(value);
                    }
                  },
                ),
              ),
            );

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
// CURRENT METRICS
// ============================================================

class _SummaryMetrics extends StatelessWidget {
  const _SummaryMetrics({
    required this.battery,
    required this.temperature,
    required this.load,
    required this.speed,
    required this.powerKw,
    required this.estimatedRange,
    required this.healthScore,
    required this.routeEfficiency,
    required this.liveConnected,
    required this.batteryAvailable,
    required this.temperatureAvailable,
    required this.loadAvailable,
    required this.speedAvailable,
    required this.powerAvailable,
    required this.rangeAvailable,
    required this.healthAvailable,
    required this.isUser,
  });

  final double battery;
  final double temperature;
  final double load;
  final double speed;
  final double powerKw;
  final double estimatedRange;
  final double healthScore;
  final double routeEfficiency;

  final bool liveConnected;
  final bool batteryAvailable;
  final bool temperatureAvailable;
  final bool loadAvailable;
  final bool speedAvailable;
  final bool powerAvailable;
  final bool rangeAvailable;
  final bool healthAvailable;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 1200
            ? (constraints.maxWidth - 70) / 6
            : 180.0;

        return Wrap(
          spacing: 14,
          runSpacing: 14,

          children: [
            _MetricCard(
              width: width,

              label: 'Battery SoC',

              value: batteryAvailable ? '${battery.toStringAsFixed(1)}%' : '--',

              icon: Icons.battery_5_bar,

              color: battery < 25
                  ? const Color(0xFFEF4444)
                  : const Color(0xFF22C55E),

              live: liveConnected,
            ),

            _MetricCard(
              width: width,

              label: 'Temperature',

              value: temperatureAvailable ? '${temperature.toStringAsFixed(1)}°C' : '--',

              icon: Icons.thermostat,

              color: temperature >= 40
                  ? const Color(0xFFEF4444)
                  : const Color(0xFF38BDF8),

              live: liveConnected,
            ),

            _MetricCard(
              width: width,

              label: 'Physical Load',

              value: loadAvailable ? '${load.toStringAsFixed(2)} kg' : '--',

              icon: Icons.scale,

              color: load >= 9
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFF59E0B),

              live: liveConnected,
            ),

            _MetricCard(
              width: width,

              label: 'Current Speed',

              value: speedAvailable ? '${speed.toStringAsFixed(1)} km/h' : '--',

              icon: Icons.speed,

              color: const Color(0xFF5EEAD4),

              live: liveConnected,
            ),

            _MetricCard(
              width: width,

              label: 'Power',

              value: powerAvailable ? '${powerKw.toStringAsFixed(3)} kW' : '--',

              icon: Icons.bolt,

              color: const Color(0xFFA78BFA),

              live: liveConnected,
            ),

            _MetricCard(
              width: width,

              label: 'Estimated Range',

              value: rangeAvailable ? '${estimatedRange.toStringAsFixed(0)} km' : '-- (calibration needed)',

              icon: Icons.route,

              color: const Color(0xFF22C55E),
            ),

            _MetricCard(
              width: width,

              label: isUser ? 'Vehicle Health' : 'Fleet Health',

              value: healthAvailable ? '${healthScore.toStringAsFixed(0)}%' : '--',

              icon: Icons.health_and_safety_outlined,

              color: healthScore >= 70
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFF59E0B),
            ),

            _MetricCard(
              width: width,

              label: 'Route Efficiency',

              value: '${routeEfficiency.toStringAsFixed(0)}%',

              icon: Icons.alt_route,

              color: const Color(0xFF38BDF8),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// TRIP SUMMARY
// ============================================================

class _TripSummary extends StatelessWidget {
  const _TripSummary({
    required this.distanceKm,
    required this.averageSpeed,
    required this.batteryUsed,
    required this.energyUsed,
    required this.efficiency,
    required this.sessionDuration,
  });

  final double distanceKm;

  final double averageSpeed;

  final double batteryUsed;

  final double energyUsed;

  final double efficiency;

  final String sessionDuration;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Row(
              children: [
                Icon(Icons.insights_outlined, color: Color(0xFF5EEAD4)),

                SizedBox(width: 9),

                Text(
                  'Trip Analytics',

                  style: TextStyle(
                    color: Colors.white,

                    fontSize: 16,

                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 12,
              runSpacing: 12,

              children: [
                _SmallMetric(
                  title: 'Distance Travelled',

                  value: '${distanceKm.toStringAsFixed(2)} km',

                  icon: Icons.route,
                ),

                _SmallMetric(
                  title: 'Average Speed',

                  value: '${averageSpeed.toStringAsFixed(1)} km/h',

                  icon: Icons.speed,
                ),

                _SmallMetric(
                  title: 'Battery Used',

                  value: '${batteryUsed.toStringAsFixed(2)}%',

                  icon: Icons.battery_alert_outlined,
                ),

                _SmallMetric(
                  title: 'Energy Used',

                  value: '${energyUsed.toStringAsFixed(3)} kWh',

                  icon: Icons.bolt,
                ),

                _SmallMetric(
                  title: 'Distance Efficiency',

                  value: efficiency <= 0
                      ? '--'
                      : '${efficiency.toStringAsFixed(1)} km/kWh',

                  icon: Icons.energy_savings_leaf_outlined,
                ),

                _SmallMetric(
                  title: 'Session Duration',

                  value: sessionDuration,

                  icon: Icons.timer_outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallMetric extends StatelessWidget {
  const _SmallMetric({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;

  final String value;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 185,

      padding: const EdgeInsets.all(13),

      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),

        borderRadius: BorderRadius.circular(11),

        border: Border.all(color: const Color(0xFF334155)),
      ),

      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF5EEAD4), size: 20),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9),
                ),

                const SizedBox(height: 3),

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

// ============================================================
// METRIC CARD
// ============================================================

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.live = false,
  });

  final double width;

  final String label;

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
          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 20),

                  const Spacer(),

                  if (live)
                    const Icon(
                      Icons.sensors,

                      color: Color(0xFF22C55E),

                      size: 13,
                    ),
                ],
              ),

              const SizedBox(height: 9),

              Text(
                label,

                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
              ),

              const SizedBox(height: 4),

              Text(
                value,

                overflow: TextOverflow.ellipsis,

                style: TextStyle(
                  color: color,

                  fontSize: 17,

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
// TWO CHART RESPONSIVE LAYOUT
// ============================================================

class _ChartPair extends StatelessWidget {
  const _ChartPair({required this.first, required this.second});

  final Widget first;

  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1000) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(child: first),

              const SizedBox(width: 14),

              Expanded(child: second),
            ],
          );
        }

        return Column(children: [first, const SizedBox(height: 14), second]);
      },
    );
  }
}

// ============================================================
// TIME SERIES CHART
// ============================================================

class _TimeSeriesCard extends StatelessWidget {
  const _TimeSeriesCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.points,
    required this.suffix,
    this.minimumY,
    this.maximumY,
  });

  final String title;

  final String subtitle;

  final IconData icon;

  final List<_TimedValue> points;

  final String suffix;

  final double? minimumY;

  final double? maximumY;

  @override
  Widget build(BuildContext context) {
    final latest = points.isNotEmpty ? points.last.value : 0.0;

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

                Text(
                  points.isEmpty ? '--' : '${latest.toStringAsFixed(1)}$suffix',

                  style: const TextStyle(
                    color: Color(0xFF5EEAD4),

                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            Text(
              subtitle,

              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 220,

              width: double.infinity,

              child: CustomPaint(
                painter: _TimeSeriesPainter(
                  points: points,

                  minimumY: minimumY,

                  maximumY: maximumY,

                  suffix: suffix,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Text(
              points.length < 2
                  ? 'Collecting live readings...'
                  : '${points.length} readings • X-axis = time',

              style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TIME SERIES PAINTER
// ============================================================

class _TimeSeriesPainter extends CustomPainter {
  const _TimeSeriesPainter({
    required this.points,
    required this.suffix,
    this.minimumY,
    this.maximumY,
  });

  final List<_TimedValue> points;

  final String suffix;

  final double? minimumY;

  final double? maximumY;

  String _timeLabel(DateTime time, Duration span) {
    String twoDigits(int value) {
      return value.toString().padLeft(2, '0');
    }

    if (span.inHours < 1) {
      return '${twoDigits(time.hour)}:'
          '${twoDigits(time.minute)}:'
          '${twoDigits(time.second)}';
    }

    if (span.inDays < 1) {
      return '${twoDigits(time.hour)}:'
          '${twoDigits(time.minute)}';
    }

    return '${twoDigits(time.day)}/'
        '${twoDigits(time.month)}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    const leftPadding = 48.0;
    const rightPadding = 12.0;
    const topPadding = 10.0;
    const bottomPadding = 28.0;

    final chartWidth = size.width - leftPadding - rightPadding;

    final chartHeight = size.height - topPadding - bottomPadding;

    final gridPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 1;

    final axisPaint = Paint()
      ..color = const Color(0xFF475569)
      ..strokeWidth = 1;

    canvas.drawLine(
      const Offset(leftPadding, topPadding),

      Offset(leftPadding, topPadding + chartHeight),

      axisPaint,
    );

    canvas.drawLine(
      Offset(leftPadding, topPadding + chartHeight),

      Offset(leftPadding + chartWidth, topPadding + chartHeight),

      axisPaint,
    );

    for (int i = 0; i <= 4; i++) {
      final y = topPadding + chartHeight * i / 4;

      canvas.drawLine(
        Offset(leftPadding, y),

        Offset(leftPadding + chartWidth, y),

        gridPaint,
      );
    }

    if (points.isEmpty) {
      final painter = TextPainter(
        text: const TextSpan(
          text: 'Waiting for data...',

          style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),

        textDirection: TextDirection.ltr,
      );

      painter.layout();

      painter.paint(
        canvas,

        Offset(
          leftPadding + chartWidth / 2 - painter.width / 2,

          topPadding + chartHeight / 2,
        ),
      );

      return;
    }

    double minValue =
        minimumY ?? points.map((point) => point.value).reduce(math.min);

    double maxValue =
        maximumY ?? points.map((point) => point.value).reduce(math.max);

    if ((maxValue - minValue).abs() < 0.001) {
      maxValue += 1;

      minValue -= 1;
    }

    // ==========================================================
    // Y AXIS LABELS
    // ==========================================================

    for (int i = 0; i <= 4; i++) {
      final value = maxValue - (maxValue - minValue) * i / 4;

      final painter = TextPainter(
        text: TextSpan(
          text: value.toStringAsFixed(value.abs() >= 100 ? 0 : 1),

          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9),
        ),

        textDirection: TextDirection.ltr,
      );

      painter.layout();

      final y = topPadding + chartHeight * i / 4 - painter.height / 2;

      painter.paint(canvas, Offset(leftPadding - painter.width - 7, y));
    }

    final firstTime = points.first.time;

    final lastTime = points.last.time;

    Duration span = lastTime.difference(firstTime);

    if (span.inMilliseconds <= 0) {
      span = const Duration(seconds: 1);
    }

    final path = Path();

    for (int i = 0; i < points.length; i++) {
      final point = points[i];

      final elapsed = point.time.difference(firstTime).inMilliseconds;

      final total = span.inMilliseconds;

      final ratioX = total == 0 ? 0 : elapsed / total;

      final ratioY = (point.value - minValue) / (maxValue - minValue);

      final x = leftPadding + chartWidth * ratioX;

      final y = topPadding + chartHeight - chartHeight * ratioY;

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

    final pointPaint = Paint()..color = const Color(0xFF5EEAD4);

    for (final point in points) {
      final elapsed = point.time.difference(firstTime).inMilliseconds;

      final ratioX = elapsed / span.inMilliseconds;

      final ratioY = (point.value - minValue) / (maxValue - minValue);

      final x = leftPadding + chartWidth * ratioX;

      final y = topPadding + chartHeight - chartHeight * ratioY;

      canvas.drawCircle(Offset(x, y), 3.2, pointPaint);
    }

    // ==========================================================
    // TIME LABELS
    // ==========================================================

    final timePositions = <DateTime>[
      firstTime,

      firstTime.add(Duration(milliseconds: span.inMilliseconds ~/ 2)),

      lastTime,
    ];

    final xPositions = <double>[
      leftPadding,

      leftPadding + chartWidth / 2,

      leftPadding + chartWidth,
    ];

    for (int i = 0; i < 3; i++) {
      final painter = TextPainter(
        text: TextSpan(
          text: _timeLabel(timePositions[i], span),

          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9),
        ),

        textDirection: TextDirection.ltr,
      );

      painter.layout();

      double x = xPositions[i];

      if (i == 1) {
        x -= painter.width / 2;
      }

      if (i == 2) {
        x -= painter.width;
      }

      painter.paint(canvas, Offset(x, topPadding + chartHeight + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _TimeSeriesPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.minimumY != minimumY ||
        oldDelegate.maximumY != maximumY;
  }
}

// ============================================================
// FLEET COMPARISON
// ============================================================

class _FleetComparisonCard extends StatelessWidget {
  const _FleetComparisonCard({
    required this.liveBattery,
    required this.liveTemperature,
    required this.liveLoad,
    required this.liveSpeed,
    required this.healthCalculator,
  });

  final double liveBattery;

  final double liveTemperature;

  final double liveLoad;

  final double liveSpeed;

  final double Function({
    required double battery,
    required double temperature,
    required double load,
  })
  healthCalculator;

  @override
  Widget build(BuildContext context) {
    final vehicles = <_VehicleAnalytics>[
      _VehicleAnalytics(
        id: 'EV-01',

        battery: liveBattery,

        temperature: liveTemperature,

        load: liveLoad,

        speed: liveSpeed,
      ),

      const _VehicleAnalytics(
        id: 'EV-02',

        battery: 36,

        temperature: 29,

        load: 0,

        speed: 0,
      ),

      const _VehicleAnalytics(
        id: 'EV-03',

        battery: 18,

        temperature: 42,

        load: 9.6,

        speed: 35,
      ),

      const _VehicleAnalytics(
        id: 'EV-04',

        battery: 74,

        temperature: 30,

        load: 6.8,

        speed: 46,
      ),
    ];

    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Row(
              children: [
                Icon(Icons.compare_arrows, color: Color(0xFF5EEAD4)),

                SizedBox(width: 9),

                Text(
                  'Vehicle-wise Fleet Comparison',

                  style: TextStyle(
                    color: Colors.white,

                    fontSize: 16,

                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,

              child: DataTable(
                headingTextStyle: const TextStyle(
                  color: Color(0xFF94A3B8),

                  fontWeight: FontWeight.w700,
                ),

                dataTextStyle: const TextStyle(color: Colors.white),

                columns: const [
                  DataColumn(label: Text('Vehicle')),

                  DataColumn(label: Text('Battery')),

                  DataColumn(label: Text('Temp')),

                  DataColumn(label: Text('Load')),

                  DataColumn(label: Text('Speed')),

                  DataColumn(label: Text('Health')),

                  DataColumn(label: Text('Status')),
                ],

                rows: vehicles.map((vehicle) {
                  final health = healthCalculator(
                    battery: vehicle.battery,

                    temperature: vehicle.temperature,

                    load: vehicle.load,
                  );

                  final color = health >= 70
                      ? const Color(0xFF22C55E)
                      : health >= 50
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFFEF4444);

                  final status = health >= 70
                      ? 'Healthy'
                      : health >= 50
                      ? 'Attention'
                      : 'Critical';

                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          vehicle.id,

                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),

                      DataCell(Text('${vehicle.battery.toStringAsFixed(0)}%')),

                      DataCell(
                        Text('${vehicle.temperature.toStringAsFixed(1)}°C'),
                      ),

                      DataCell(Text('${vehicle.load.toStringAsFixed(1)} kg')),

                      DataCell(
                        Text('${vehicle.speed.toStringAsFixed(0)} km/h'),
                      ),

                      DataCell(
                        Text(
                          '${health.toStringAsFixed(0)}%',

                          style: TextStyle(
                            color: color,

                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      DataCell(
                        _AnalyticsBadge(
                          label: status,

                          icon: status == 'Healthy'
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,

                          color: color,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ENERGY ANALYTICS
// ============================================================

class _EnergyAnalyticsCard extends StatelessWidget {
  const _EnergyAnalyticsCard({
    required this.voltage,
    required this.current,
    required this.powerKw,
    required this.voltageAvailable,
    required this.currentAvailable,
    required this.powerAvailable,
    required this.rangeAvailable,
    required this.loadImpact,
    required this.routeEfficiency,
    required this.estimatedRange,
    required this.energyUsed,
    required this.distance,
  });

  final double voltage;
  final double current;
  final double powerKw;
  final bool voltageAvailable;
  final bool currentAvailable;
  final bool powerAvailable;
  final bool rangeAvailable;
  final double loadImpact;
  final double routeEfficiency;
  final double estimatedRange;
  final double energyUsed;
  final double distance;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsInfoCard(
      title: 'Energy Analytics',

      icon: Icons.electric_bolt,

      child: Column(
        children: [
          _AnalyticsRow(
            label: 'Battery Voltage',

            value: voltageAvailable ? '${voltage.toStringAsFixed(2)} V' : '--',
          ),

          _AnalyticsRow(
            label: 'Battery Current',

            value: currentAvailable ? '${current.toStringAsFixed(2)} A' : '--',
          ),

          _AnalyticsRow(
            label: 'Instant Power',

            value: powerAvailable ? '${powerKw.toStringAsFixed(3)} kW' : '--',
          ),

          _AnalyticsRow(
            label: 'Energy Used',

            value: '${energyUsed.toStringAsFixed(3)} kWh',
          ),

          _AnalyticsRow(
            label: 'Distance Travelled',

            value: '${distance.toStringAsFixed(2)} km',
          ),

          _AnalyticsRow(
            label: 'Load Energy Impact',

            value: '+${loadImpact.toStringAsFixed(1)}%',
          ),

          _AnalyticsRow(
            label: 'Route Efficiency',

            value: '${routeEfficiency.toStringAsFixed(1)}%',
          ),

          _AnalyticsRow(
            label: 'Estimated Range',

            value: rangeAvailable && estimatedRange >= 0 ? '${estimatedRange.toStringAsFixed(0)} km' : 'Not calibrated',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ALERT ANALYTICS
// ============================================================

class _AlertAnalyticsCard extends StatelessWidget {
  const _AlertAnalyticsCard({
    required this.critical,
    required this.warnings,
    required this.healthy,
    required this.topRiskVehicle,
    required this.isUser,
    required this.vehicleId,
  });

  final int critical;

  final int warnings;

  final bool healthy;

  final String topRiskVehicle;

  final bool isUser;

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsInfoCard(
      title: isUser ? 'My Alert Analytics' : 'Alert Analytics',

      icon: Icons.notifications_active_outlined,

      child: Column(
        children: [
          _AlertStatRow(
            label: 'Critical Alerts',

            value: '$critical',

            color: const Color(0xFFEF4444),
          ),

          const SizedBox(height: 10),

          _AlertStatRow(
            label: 'Warnings',

            value: '$warnings',

            color: const Color(0xFFF59E0B),
          ),

          const SizedBox(height: 10),

          _AlertStatRow(
            label: 'Healthy Status',

            value: healthy ? 'YES' : 'NO',

            color: healthy ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
          ),

          const SizedBox(height: 10),

          _AlertStatRow(
            label: isUser ? 'Vehicle' : 'Top Risk Vehicle',

            value: isUser ? vehicleId : topRiskVehicle,

            color: isUser ? const Color(0xFF5EEAD4) : const Color(0xFFF59E0B),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INTELLIGENCE
// ============================================================

class _FleetIntelligenceCard extends StatelessWidget {
  const _FleetIntelligenceCard({
    required this.healthScore,
    required this.healthLabel,
    required this.healthColor,
    required this.battery,
    required this.temperature,
    required this.load,
    required this.speed,
    required this.estimatedRange,
    required this.routeEfficiency,
    required this.topRiskVehicle,
    required this.smartInsight,
    required this.isUser,
    required this.vehicleId,
    required this.distance,
    required this.averageSpeed,
    required this.energyUsed,
    required this.batteryAvailable,
    required this.temperatureAvailable,
    required this.loadAvailable,
    required this.speedAvailable,
    required this.rangeAvailable,
    required this.healthAvailable,
  });

  final double healthScore;

  final String healthLabel;

  final Color healthColor;

  final double battery;

  final double temperature;

  final double load;

  final double speed;

  final double estimatedRange;

  final double routeEfficiency;

  final String topRiskVehicle;

  final String smartInsight;

  final bool isUser;

  final String vehicleId;

  final double distance;

  final double averageSpeed;

  final double energyUsed;
  final bool batteryAvailable;
  final bool temperatureAvailable;
  final bool loadAvailable;
  final bool speedAvailable;
  final bool rangeAvailable;
  final bool healthAvailable;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsInfoCard(
      title: isUser ? 'My EV Intelligence' : 'Smart Fleet Intelligence',

      icon: Icons.psychology_alt_outlined,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Wrap(
            spacing: 9,

            runSpacing: 9,

            children: [
              _AnalyticsBadge(
                label: 'HEALTH: $healthLabel',

                icon: Icons.health_and_safety,

                color: healthColor,
              ),

              if (isUser)
                _AnalyticsBadge(
                  label: vehicleId,

                  icon: Icons.electric_car_outlined,

                  color: const Color(0xFF5EEAD4),
                ),

              if (!isUser)
                _AnalyticsBadge(
                  label: 'TOP RISK: $topRiskVehicle',

                  icon: Icons.warning_amber_rounded,

                  color: const Color(0xFFF59E0B),
                ),
            ],
          ),

          const SizedBox(height: 16),

          _AnalyticsRow(
            label: isUser ? '$vehicleId Health Score' : 'Fleet Health Score',

            value: healthAvailable ? '${healthScore.toStringAsFixed(0)}%' : 'Unavailable',
          ),

          _AnalyticsRow(
            label: isUser ? '$vehicleId Battery' : 'EV-01 Battery',

            value: batteryAvailable ? '${battery.toStringAsFixed(1)}%' : '--',
          ),

          _AnalyticsRow(
            label: 'Battery Temperature',

            value: temperatureAvailable ? '${temperature.toStringAsFixed(1)}°C' : '--',
          ),

          _AnalyticsRow(
            label: 'Physical Load',

            value: loadAvailable ? '${load.toStringAsFixed(2)} kg' : '--',
          ),

          _AnalyticsRow(
            label: 'Vehicle Speed',

            value: speedAvailable ? '${speed.toStringAsFixed(1)} km/h' : '--',
          ),

          _AnalyticsRow(
            label: 'Average Speed',

            value: '${averageSpeed.toStringAsFixed(1)} km/h',
          ),

          _AnalyticsRow(
            label: 'Distance Travelled',

            value: '${distance.toStringAsFixed(2)} km',
          ),

          _AnalyticsRow(
            label: 'Energy Used',

            value: '${energyUsed.toStringAsFixed(3)} kWh',
          ),

          _AnalyticsRow(
            label: 'Estimated Range',

            value: rangeAvailable && estimatedRange >= 0 ? '${estimatedRange.toStringAsFixed(0)} km' : 'Not calibrated',
          ),

          _AnalyticsRow(
            label: 'Route Efficiency',

            value: '${routeEfficiency.toStringAsFixed(0)}%',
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
                        'Smart Insight',

                        style: TextStyle(
                          color: Color(0xFF5EEAD4),

                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        smartInsight,

                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),

                          height: 1.45,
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
// INFO CARD
// ============================================================

class _AnalyticsInfoCard extends StatelessWidget {
  const _AnalyticsInfoCard({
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

// ============================================================
// ROW
// ============================================================

class _AnalyticsRow extends StatelessWidget {
  const _AnalyticsRow({required this.label, required this.value});

  final String label;

  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),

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

// ============================================================
// ALERT ROW
// ============================================================

class _AlertStatRow extends StatelessWidget {
  const _AlertStatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;

  final String value;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),

        borderRadius: BorderRadius.circular(9),
      ),

      child: Row(
        children: [
          Container(
            width: 9,

            height: 9,

            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              label,

              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
          ),

          Text(
            value,

            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BADGE
// ============================================================

class _AnalyticsBadge extends StatelessWidget {
  const _AnalyticsBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;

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
            label,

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
// TIME VALUE MODEL
// ============================================================

class _TimedValue {
  const _TimedValue({required this.time, required this.value});

  final DateTime time;

  final double value;
}

// ============================================================
// VEHICLE ANALYTICS MODEL
// ============================================================

class _VehicleAnalytics {
  const _VehicleAnalytics({
    required this.id,
    required this.battery,
    required this.temperature,
    required this.load,
    required this.speed,
  });

  final String id;

  final double battery;

  final double temperature;

  final double load;

  final double speed;
}
