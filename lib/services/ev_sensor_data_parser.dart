import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ev_sensor_data.dart';

class EvSensorDataParser {
  static const Duration staleAfter = Duration(seconds: 30);

  static const double ev01NominalPackVoltage = 11.1;
  static const double ev01CellCapacityAh = 2.0;
  static const double ev01MinimumPackVoltage = 8.0;
  static const double ev01MaximumPackVoltage = 13.0;
  static const double ev01FullVoltage = 12.6;
  static const double ev01LowBatteryWarningVoltage = 9.0;

  static EvSensorData parse({
    required String vehicleId,
    required bool exists,
    required Map<String, dynamic>? data,
  }) {
    if (!exists || data == null) {
      return EvSensorData(
        vehicleId: vehicleId,
        status: 'Offline',
        location: 'Unknown',
        dataSource: 'OFFLINE',
        documentExists: false,
      );
    }

    // Read nested ESP32 battery data.
    final batteryData = data['battery'] is Map
        ? Map<String, dynamic>.from(data['battery'] as Map)
        : <String, dynamic>{};

    final suppliedBattery = _number(
      data['batteryPercentage'] ?? batteryData['batteryPercentage'],
    );

    final rawVoltage = _number(data['voltage'] ?? batteryData['voltage_V']);

    // Current is stored in Firestore as current_mA (milliamps).
    // Support both nested battery.current_mA and top-level current_mA.
    // Convert to amperes exactly once for the app model.
    final currentMilliAmps = _number(
      data['current_mA'] ?? batteryData['current_mA'],
    );

    // Legacy `current` is treated as amperes only when no explicit mA
    // field exists. This avoids interpreting milliamps as whole amps.
    final current = currentMilliAmps != null
        ? currentMilliAmps / 1000.0
        : _number(data['current']);

    final suppliedPower = _number(data['power'] ?? batteryData['power_W']);

    final voltagePackMismatch =
        vehicleId == 'EV-01' &&
        rawVoltage != null &&
        (rawVoltage < ev01MinimumPackVoltage ||
            rawVoltage > ev01MaximumPackVoltage);

    final voltageValid =
        rawVoltage != null &&
        rawVoltage > 0 &&
        (vehicleId != 'EV-01' ||
            (rawVoltage >= ev01MinimumPackVoltage &&
                rawVoltage <= ev01MaximumPackVoltage));

    final currentValid = current != null;

    final suppliedBatteryValid =
        suppliedBattery != null &&
        suppliedBattery >= 0 &&
        suppliedBattery <= 100;

    final calculatedBatteryPercentage = vehicleId == 'EV-01' && voltageValid
        ? ((rawVoltage / ev01FullVoltage) * 100).clamp(0.0, 100.0).toDouble()
        : null;

    final batteryPercentage = vehicleId == 'EV-01'
        ? calculatedBatteryPercentage
        : (suppliedBatteryValid ? suppliedBattery : null);

    final batteryPercentageValid = batteryPercentage != null;

    // Battery capacity.
    final rawCapacityWh = _number(
      data['batteryCapacityWh'] ?? data['packCapacityWh'],
    );

    final suppliedCapacityAh = _number(
      data['batteryCapacityAh'] ?? data['packCapacityAh'],
    );

    final suppliedCapacityAhValid =
        suppliedCapacityAh != null &&
        suppliedCapacityAh > 0 &&
        suppliedCapacityAh <= 10000;

    final explicitCapacityWhValid =
        rawCapacityWh != null && rawCapacityWh > 0 && rawCapacityWh <= 10000000;

    final useEv01CellSpec =
        vehicleId == 'EV-01' &&
        !suppliedCapacityAhValid &&
        !explicitCapacityWhValid;

    final capacityAh = suppliedCapacityAhValid
        ? suppliedCapacityAh
        : (useEv01CellSpec ? ev01CellCapacityAh : null);

    final batteryCapacityAhValid =
        capacityAh != null && capacityAh > 0 && capacityAh <= 10000;

    final capacityWh = explicitCapacityWhValid
        ? rawCapacityWh
        : (batteryCapacityAhValid ? capacityAh * ev01NominalPackVoltage : null);

    final batteryCapacityWhValid = capacityWh != null && capacityWh > 0;

    // Battery and vehicle parameters.
    final batteryMassKg = _number(data['batteryMassKg'] ?? data['packMassKg']);

    final batteryVolumeL = _number(
      data['batteryVolumeL'] ?? data['packVolumeL'],
    );

    final suppliedWhPerKm = _number(
      data['energyConsumptionWhPerKm'] ??
          data['whPerKm'] ??
          data['energyPerKm'],
    );

    final plannedRoutePowerW = _number(
      data['plannedRoutePowerW'] ?? data['routePowerW'],
    );

    final motorTorqueNm = _number(data['motorTorqueNm'] ?? data['torqueNm']);

    final motorRpm = _number(data['motorRpm'] ?? data['rpm']);

    final motorEfficiencyPercent = _number(data['motorEfficiencyPercent']);

    final vehicleMassKg = _number(
      data['vehicleMassKg'] ?? data['curbWeightKg'],
    );

    final plannedRouteGradePercent = _number(
      data['plannedRouteGradePercent'] ?? data['routeGradePercent'],
    );

    final plannedRouteDistanceKm = _number(
      data['plannedRouteDistanceKm'] ?? data['routeDistanceKm'],
    );

    final drivetrainEfficiencyPercent = _number(
      data['drivetrainEfficiencyPercent'],
    );

    final rollingResistanceCoefficient = _number(
      data['rollingResistanceCoefficient'],
    );

    final dragCoefficient = _number(
      data['dragCoefficient'] ?? data['vehicleDragCoefficient'],
    );

    final frontalAreaM2 = _number(
      data['frontalAreaM2'] ?? data['vehicleFrontalAreaM2'],
    );

    // Temperature sensors.
    final t1 = _temperature(data['temperature1'], data['temperature1Valid']);

    final t2 = _temperature(data['temperature2'], data['temperature2Valid']);

    final t3 = _temperature(data['temperature3'], data['temperature3Valid']);

    final t4 = _temperature(data['temperature4'], data['temperature4Valid']);

    final validTemps = [t1, t2, t3, t4].whereType<double>().toList();

    final suppliedAverage = _temperature(
      data['temperature'],
      data['temperatureValid'],
    );

    final average = validTemps.isNotEmpty
        ? validTemps.reduce((a, b) => a + b) / validTemps.length
        : suppliedAverage;

    // Load, GPS and speed.
    final rawLoad = _number(
      data.containsKey('load') ? data['load'] : data['loadweight'],
    );

    final loadValid = rawLoad != null && rawLoad.abs() <= 10;

    final latitude = _number(data['latitude']);
    final longitude = _number(data['longitude']);
    final speed = _number(data['speed']);

    final latitudeValid = latitude != null && latitude.abs() <= 90;

    final longitudeValid = longitude != null && longitude.abs() <= 180;

    final speedValid = speed != null && speed >= 0 && speed <= 200;

    // Validity checks.
    final batteryMassKgValid =
        batteryMassKg != null && batteryMassKg > 0 && batteryMassKg <= 10000;

    final batteryVolumeLValid =
        batteryVolumeL != null &&
        batteryVolumeL > 0 &&
        batteryVolumeL <= 100000;

    final plannedRoutePowerWValid =
        plannedRoutePowerW != null &&
        plannedRoutePowerW > 0 &&
        plannedRoutePowerW <= 10000000;

    final motorTorqueNmValid =
        motorTorqueNm != null && motorTorqueNm >= 0 && motorTorqueNm <= 100000;

    final motorRpmValid =
        motorRpm != null && motorRpm > 0 && motorRpm <= 1000000;

    final motorEfficiencyPercentValid =
        motorEfficiencyPercent != null &&
        motorEfficiencyPercent > 0 &&
        motorEfficiencyPercent <= 100;

    final vehicleMassKgValid =
        vehicleMassKg != null && vehicleMassKg > 0 && vehicleMassKg <= 100000;

    final plannedRouteGradePercentValid =
        plannedRouteGradePercent != null &&
        plannedRouteGradePercent >= -50 &&
        plannedRouteGradePercent <= 50;

    final plannedRouteDistanceKmValid =
        plannedRouteDistanceKm != null &&
        plannedRouteDistanceKm > 0 &&
        plannedRouteDistanceKm <= 1000000;

    final drivetrainEfficiencyPercentValid =
        drivetrainEfficiencyPercent != null &&
        drivetrainEfficiencyPercent > 0 &&
        drivetrainEfficiencyPercent <= 100;

    final rollingResistanceCoefficientValid =
        rollingResistanceCoefficient != null &&
        rollingResistanceCoefficient > 0 &&
        rollingResistanceCoefficient <= 0.2;

    final dragCoefficientValid =
        dragCoefficient != null && dragCoefficient > 0 && dragCoefficient <= 3;

    final frontalAreaM2Valid =
        frontalAreaM2 != null && frontalAreaM2 > 0 && frontalAreaM2 <= 30;

    // Timestamp and freshness.
    final lastUpdated = _dateTime(data['lastUpdated'] ?? data['timestamp']);

    final isStale =
        lastUpdated != null &&
        DateTime.now().difference(lastUpdated.toLocal()) > staleAfter;

    final status = isStale ? 'Stale' : _string(data['status'], 'Active');

    // EXISTING POWER CALCULATION - UNCHANGED.
    // Prefer power_W from ESP32; calculate only as fallback.
    final calculatedPower = voltageValid && currentValid
        ? rawVoltage * current.abs()
        : null;

    final power =
        suppliedPower != null && suppliedPower.isFinite && suppliedPower >= 0
        ? suppliedPower
        : calculatedPower;

    final powerValid = power != null && power.isFinite && power >= 0;

    // ENERGY CONSUMPTION CALCULATION.
    // Wh/km = Power (W) / Speed (km/h).
    final suppliedWhPerKmValid =
        suppliedWhPerKm != null &&
        suppliedWhPerKm.isFinite &&
        suppliedWhPerKm > 0 &&
        suppliedWhPerKm <= 100000;

    final calculatedWhPerKm = powerValid && speedValid && speed > 0
        ? power / speed
        : null;

    // Prefer supplied energy consumption when valid.
    // Otherwise calculate it using power and speed.
    final energyConsumptionWhPerKm = suppliedWhPerKmValid
        ? suppliedWhPerKm
        : calculatedWhPerKm;

    final energyConsumptionWhPerKmValid =
        energyConsumptionWhPerKm != null &&
        energyConsumptionWhPerKm.isFinite &&
        energyConsumptionWhPerKm >= 0 &&
        energyConsumptionWhPerKm <= 100000;

    return EvSensorData(
      vehicleId: _string(data['vehicleId'], vehicleId),

      batteryPercentage: _orZero(batteryPercentage),
      voltage: voltageValid ? _orZero(rawVoltage) : 0.0,
      current: _orZero(current),
      power: powerValid ? _orZero(power) : 0.0,

      temperature: _orZero(average),
      temperature1: _orZero(t1),
      temperature2: _orZero(t2),
      temperature3: _orZero(t3),
      temperature4: _orZero(t4),

      load: loadValid ? _orZero(rawLoad).abs() : 0.0,
      latitude: latitudeValid ? _orZero(latitude) : 0.0,
      longitude: longitudeValid ? _orZero(longitude) : 0.0,
      speed: speedValid ? _orZero(speed) : 0.0,

      batteryCapacityWh: _orZero(capacityWh),
      batteryCapacityAh: _orZero(capacityAh),
      batteryMassKg: _orZero(batteryMassKg),
      batteryVolumeL: _orZero(batteryVolumeL),

      energyConsumptionWhPerKm: _orZero(energyConsumptionWhPerKm),

      plannedRoutePowerW: _orZero(plannedRoutePowerW),
      motorTorqueNm: _orZero(motorTorqueNm),
      motorRpm: _orZero(motorRpm),
      motorEfficiencyPercent: _orZero(motorEfficiencyPercent),
      vehicleMassKg: _orZero(vehicleMassKg),
      plannedRouteGradePercent: _orZero(plannedRouteGradePercent),
      plannedRouteDistanceKm: _orZero(plannedRouteDistanceKm),
      drivetrainEfficiencyPercent: _orZero(drivetrainEfficiencyPercent),
      rollingResistanceCoefficient: _orZero(rollingResistanceCoefficient),
      dragCoefficient: _orZero(dragCoefficient),
      frontalAreaM2: _orZero(frontalAreaM2),

      status: status,
      location: _string(data['location'], 'Unknown'),
      dataSource: _string(data['dataSource'], 'FIREBASE'),
      lastUpdated: lastUpdated,

      documentExists: true,

      batteryPercentageValid: batteryPercentageValid,
      voltageValid: voltageValid,
      voltagePackMismatch: voltagePackMismatch,
      currentValid: currentValid,
      powerValid: powerValid,

      temperatureValid: average != null,
      temperature1Valid: t1 != null,
      temperature2Valid: t2 != null,
      temperature3Valid: t3 != null,
      temperature4Valid: t4 != null,

      loadValid: loadValid,
      latitudeValid: latitudeValid,
      longitudeValid: longitudeValid,
      speedValid: speedValid,

      batteryCapacityWhValid: batteryCapacityWhValid,
      batteryCapacityAhValid: batteryCapacityAhValid,
      batteryMassKgValid: batteryMassKgValid,
      batteryVolumeLValid: batteryVolumeLValid,
      energyConsumptionWhPerKmValid: energyConsumptionWhPerKmValid,

      plannedRoutePowerWValid: plannedRoutePowerWValid,
      motorTorqueNmValid: motorTorqueNmValid,
      motorRpmValid: motorRpmValid,
      motorEfficiencyPercentValid: motorEfficiencyPercentValid,
      vehicleMassKgValid: vehicleMassKgValid,
      plannedRouteGradePercentValid: plannedRouteGradePercentValid,
      plannedRouteDistanceKmValid: plannedRouteDistanceKmValid,
      drivetrainEfficiencyPercentValid: drivetrainEfficiencyPercentValid,
      rollingResistanceCoefficientValid: rollingResistanceCoefficientValid,
      dragCoefficientValid: dragCoefficientValid,
      frontalAreaM2Valid: frontalAreaM2Valid,

      freshnessKnown: lastUpdated != null,
      isStale: isStale,
    );
  }

  static double _orZero(double? value) => value ?? 0.0;

  static bool isLowBatteryWarning({
    required String vehicleId,
    required double voltage,
  }) {
    return vehicleId == 'EV-01' &&
        voltage > 0 &&
        voltage <= ev01LowBatteryWarningVoltage;
  }

  static double? _temperature(dynamic value, dynamic validFlag) {
    final explicitValid = _bool(validFlag);

    if (explicitValid == false) return null;

    final parsed = _number(value);

    if (parsed == null || parsed <= -50 || parsed > 125) {
      return null;
    }

    if (parsed == 0 && explicitValid != true) {
      return null;
    }

    return parsed;
  }

  static double? _number(dynamic value) {
    if (value is num) {
      final number = value.toDouble();
      return number.isFinite ? number : null;
    }

    if (value is String) {
      final number = double.tryParse(value.trim());
      return number != null && number.isFinite ? number : null;
    }

    return null;
  }

  static bool? _bool(dynamic value) {
    if (value is bool) return value;

    if (value is num && (value == 0 || value == 1)) {
      return value == 1;
    }

    if (value is String) {
      final v = value.trim().toLowerCase();

      if (v == 'true' || v == '1') return true;
      if (v == 'false' || v == '0') return false;
    }

    return null;
  }

  static String _string(dynamic value, [String fallback = '']) {
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? fallback : result;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        value < 100000000000 ? value * 1000 : value,
      );
    }

    if (value is num) {
      final integer = value.toInt();

      return DateTime.fromMillisecondsSinceEpoch(
        integer < 100000000000 ? integer * 1000 : integer,
      );
    }

    if (value is String) {
      final text = value.trim();
      final parsedDate = DateTime.tryParse(text);

      if (parsedDate != null) return parsedDate;

      final epoch = int.tryParse(text);

      if (epoch != null) {
        return DateTime.fromMillisecondsSinceEpoch(
          epoch < 100000000000 ? epoch * 1000 : epoch,
        );
      }
    }

    return null;
  }
}
