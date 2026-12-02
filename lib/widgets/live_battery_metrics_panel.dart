import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ======================================================
// BATTERY SPECIFICATIONS
// ======================================================
class _BatterySpecifications {
  static const double capacityAh = 2.0;
  static const double nominalVoltageV = 11.1;

  static const double nominalEnergyWh = capacityAh * nominalVoltageV;
}

// ======================================================
// LIVE FIRESTORE BATTERY PANEL
// ======================================================
class LiveBatteryMetricsPanel extends StatefulWidget {
  const LiveBatteryMetricsPanel({super.key});

  @override
  State<LiveBatteryMetricsPanel> createState() =>
      _LiveBatteryMetricsPanelState();
}

class _LiveBatteryMetricsPanelState extends State<LiveBatteryMetricsPanel> {
  // Read the same Firestore document written by the ESP32.
  final DocumentReference<Map<String, dynamic>> _reference = FirebaseFirestore
      .instance
      .collection('vehicles')
      .doc('EV-01');

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  // Last valid battery readings.
  double _voltageV = 0.0;
  double _currentA = 0.0;
  double _powerW = 0.0;

  double _batteryPercentage = 0.0;
  double _energyConsumedWh = 0.0;
  double _remainingEnergyWh = _BatterySpecifications.nominalEnergyWh;
  double _capacityAh = _BatterySpecifications.capacityAh;

  double? _maximumTemperature;
  DateTime? _lastUpdated;

  bool _hasReading = false;
  String? _error;

  // ====================================================
  // DERIVED VALUES
  // ====================================================

  double get _remainingCapacityAh {
    return _capacityAh * _batteryPercentage / 100.0;
  }

  double get _estimatedRuntimeHours {
    if (_powerW.abs() <= 0.01) {
      return 0.0;
    }

    return _remainingEnergyWh / _powerW.abs();
  }

  // ====================================================
  // INITIALIZE FIRESTORE LISTENER
  // ====================================================

  @override
  void initState() {
    super.initState();

    _subscription = _reference.snapshots().listen(
      _handleFirebaseEvent,
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          _error = 'Firestore read failed: $error';
        });
      },
    );
  }

  // ====================================================
  // CONVERT FIREBASE VALUES
  // ====================================================

  double? _toDouble(dynamic value) {
    if (value is num && value.isFinite) {
      return value.toDouble();
    }

    if (value is String) {
      final parsed = double.tryParse(value.trim());

      if (parsed != null && parsed.isFinite) {
        return parsed;
      }
    }

    return null;
  }

  DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value.trim());
    }

    if (value is num && value.isFinite) {
      final timestamp = value.toInt();

      // Support Unix timestamps in seconds or milliseconds.
      if (timestamp.abs() < 100000000000) {
        return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
      }

      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }

    return null;
  }

  // ====================================================
  // HANDLE FIRESTORE UPDATES
  // ====================================================

  void _handleFirebaseEvent(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    try {
      final root = snapshot.data();

      if (!snapshot.exists || root == null) {
        throw const FormatException('No data found at vehicles/EV-01');
      }

      // Fields written by the ESP32 firmware.
      final rawVoltage = _toDouble(root['voltage']);
      final rawCurrent = _toDouble(root['current']);
      final rawPower = _toDouble(root['power']);

      final rawSoc = _toDouble(root['batteryPercentage']);
      final rawEnergyUsed = _toDouble(root['energyUsedWh']);
      final rawEnergyRemaining = _toDouble(root['energyRemainingWh']);
      final rawCapacityAh = _toDouble(root['batteryCapacityAh']);

      final rawUpdated = _toDateTime(root['lastUpdated']);

      // Validate values individually.
      // Invalid or missing values will not erase previous readings.
      final voltage =
          rawVoltage != null && rawVoltage >= 8.0 && rawVoltage <= 13.0
          ? rawVoltage
          : null;

      final current = rawCurrent != null && rawCurrent.abs() <= 1000
          ? rawCurrent
          : null;

      final suppliedPower = rawPower != null && rawPower.abs() <= 100000
          ? rawPower
          : null;

      final calculatedPower = voltage != null && current != null
          ? voltage * current.abs()
          : null;

      // Prefer the power value stored in Firestore.
      // Calculate it from voltage and current only as a fallback.
      final power = suppliedPower ?? calculatedPower;

      final soc = rawSoc != null && rawSoc >= 0 && rawSoc <= 100
          ? rawSoc
          : null;

      final energyUsed =
          rawEnergyUsed != null &&
              rawEnergyUsed >= 0 &&
              rawEnergyUsed <= 100000000
          ? rawEnergyUsed
          : null;

      final energyRemaining =
          rawEnergyRemaining != null &&
              rawEnergyRemaining >= 0 &&
              rawEnergyRemaining <= 100000000
          ? rawEnergyRemaining
          : null;

      final capacityAh =
          rawCapacityAh != null && rawCapacityAh > 0 && rawCapacityAh <= 10000
          ? rawCapacityAh
          : null;

      // Read the four temperature fields.
      final temperatures = <double>[];

      for (int i = 1; i <= 4; i++) {
        final temperature = _toDouble(root['temperature$i']);

        if (temperature != null && temperature >= -50 && temperature <= 125) {
          temperatures.add(temperature);
        }
      }

      final maximumTemperature = temperatures.isEmpty
          ? null
          : temperatures.reduce((a, b) => a > b ? a : b);

      final hasValidValue =
          voltage != null ||
          current != null ||
          power != null ||
          soc != null ||
          energyUsed != null ||
          energyRemaining != null ||
          capacityAh != null ||
          maximumTemperature != null;

      if (!hasValidValue) {
        throw const FormatException('No valid battery readings in Firestore');
      }

      if (!mounted) return;

      setState(() {
        // Update only values that are valid.
        // Never replace a missing field with zero.

        if (voltage != null) {
          _voltageV = voltage;
        }

        if (current != null) {
          _currentA = current;
        }

        if (power != null) {
          _powerW = power;
        }

        if (soc != null) {
          _batteryPercentage = soc;
        }

        if (energyUsed != null) {
          _energyConsumedWh = energyUsed;
        }

        if (energyRemaining != null) {
          _remainingEnergyWh = energyRemaining;
        } else if (soc != null) {
          // Fallback when remaining energy is not supplied.
          _remainingEnergyWh =
              _BatterySpecifications.nominalEnergyWh * soc / 100.0;
        }

        if (capacityAh != null) {
          _capacityAh = capacityAh;
        }

        if (maximumTemperature != null) {
          _maximumTemperature = maximumTemperature;
        }

        if (rawUpdated != null) {
          _lastUpdated = rawUpdated;
        }

        _hasReading = true;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        // Keep all previously displayed readings.
        _error = error.toString();
      });
    }
  }

  // ====================================================
  // BATTERY STATUS
  // ====================================================

  String get _batteryStatus {
    if (!_hasReading) {
      return 'WAITING FOR DATA';
    }

    if (_batteryPercentage <= 10) {
      return 'LOW BATTERY';
    }

    if (_maximumTemperature != null && _maximumTemperature! >= 50) {
      return 'TEMPERATURE CRITICAL';
    }

    if (_batteryPercentage < 20 ||
        (_maximumTemperature != null && _maximumTemperature! > 40)) {
      return 'WARNING';
    }

    return 'NORMAL';
  }

  Color get _statusColor {
    switch (_batteryStatus) {
      case 'LOW BATTERY':
      case 'TEMPERATURE CRITICAL':
        return const Color(0xFFEF4444);

      case 'WARNING':
        return const Color(0xFFF59E0B);

      default:
        return const Color(0xFF22C55E);
    }
  }

  // ====================================================
  // FORMAT RUNTIME
  // ====================================================

  String _formatRuntime() {
    if (!_hasReading) {
      return '--';
    }

    if (_powerW.abs() <= 0.01) {
      return 'Waiting for load';
    }

    final minutes = (_estimatedRuntimeHours * 60).round();

    if (minutes < 60) {
      return '$minutes min';
    }

    return '${minutes ~/ 60}h ${minutes % 60}m';
  }

  // ====================================================
  // METRIC CARD
  // ====================================================

  Widget _metric(String label, String value, IconData icon, Color color) {
    return SizedBox(
      width: 190,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF172236),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====================================================
  // DISPOSE FIRESTORE LISTENER
  // ====================================================

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // ====================================================
  // BUILD UI
  // ====================================================

  @override
  Widget build(BuildContext context) {
    final soc = _batteryPercentage;
    final status = _batteryStatus;

    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Heading
            const Row(
              children: [
                Icon(
                  Icons.battery_charging_full,
                  color: Color(0xFF5EEAD4),
                  size: 26,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Live Battery Calculations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            const Text(
              'EV-01 • Cloud Firestore',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),

            const SizedBox(height: 14),

            // Error message; last valid readings remain visible.
            if (_error != null) ...[
              Text(
                'Data warning: $_error',
                style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 12),
              ),
              const SizedBox(height: 12),
            ],

            // Battery metrics
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _metric(
                  'Battery Voltage',
                  _hasReading ? '${_voltageV.toStringAsFixed(2)} V' : '--',
                  Icons.electric_bolt,
                  const Color(0xFF38BDF8),
                ),

                _metric(
                  'Battery Current',
                  _hasReading ? '${_currentA.toStringAsFixed(3)} A' : '--',
                  Icons.bolt,
                  const Color(0xFF5EEAD4),
                ),

                _metric(
                  'Measured Power',
                  _hasReading ? '${_powerW.toStringAsFixed(2)} W' : '--',
                  Icons.flash_on,
                  const Color(0xFFA78BFA),
                ),

                _metric(
                  'Battery Percentage',
                  _hasReading ? '${soc.toStringAsFixed(1)}%' : '--',
                  Icons.battery_5_bar,
                  soc < 20 ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                ),

                _metric(
                  'Energy Consumed',
                  _hasReading
                      ? '${_energyConsumedWh.toStringAsFixed(3)} Wh'
                      : '--',
                  Icons.trending_down,
                  const Color(0xFFF59E0B),
                ),

                _metric(
                  'Remaining Energy',
                  _hasReading
                      ? '${_remainingEnergyWh.toStringAsFixed(2)} Wh'
                      : '--',
                  Icons.battery_charging_full,
                  const Color(0xFF22C55E),
                ),

                _metric(
                  'Remaining Capacity',
                  _hasReading
                      ? '${_remainingCapacityAh.toStringAsFixed(2)} Ah'
                      : '--',
                  Icons.battery_std,
                  const Color(0xFF38BDF8),
                ),

                _metric(
                  'Estimated Runtime',
                  _formatRuntime(),
                  Icons.schedule,
                  const Color(0xFFA78BFA),
                ),

                _metric(
                  'Maximum Temperature',
                  _maximumTemperature == null
                      ? '--'
                      : '${_maximumTemperature!.toStringAsFixed(1)} °C',
                  Icons.thermostat,
                  (_maximumTemperature ?? 0) >= 50
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF5EEAD4),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Battery status
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _statusColor.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: _statusColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Battery status: $status',
                      style: TextStyle(
                        color: _statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Pack: 3S1P • 12.6 V fully charged • '
              '11.1 V nominal • 2.0 Ah • 22.2 Wh nominal energy.',
              style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
            ),

            const SizedBox(height: 8),

            const Text(
              'Battery percentage and energy readings are obtained '
              'from Firestore. The panel retains previous valid '
              'readings during temporary data gaps. Runtime is an '
              'estimate based on the latest available power and '
              'remaining energy.',
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 11,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 8),

            // Last updated timestamp
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _lastUpdated == null
                    ? 'Last updated: Timestamp unavailable'
                    : 'Last updated: '
                          '${_lastUpdated!.toLocal()}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
