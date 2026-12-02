import 'dart:math' as math;

import '../models/ev_sensor_data.dart';

/// Conservative range estimate for the EV-01 3S Li-ion prototype.
///
/// Live electrical power / live speed is preferred because it reflects the
/// current load and road conditions. Route power and motor torque/RPM can be
/// used when supplied by a route planner or motor controller. No capacity or
/// motor values are invented when the corresponding Firestore fields are absent.
class EvRangePrediction {
  final bool rangeAvailable;
  final double rangeKm;
  final bool consumptionAvailable;
  final double consumptionWhPerKm;
  final double usableEnergyWh;
  final String basis;
  final String detail;

  const EvRangePrediction({
    required this.rangeAvailable,
    required this.rangeKm,
    required this.consumptionAvailable,
    required this.consumptionWhPerKm,
    required this.usableEnergyWh,
    required this.basis,
    required this.detail,
  });
}

class EvRangePredictor {
  static const double nominalVoltageFor3S = 11.1;
  static const double reserveSocPercent = 10.0;
  static const double defaultBuckEfficiencyPercent = 90.0;
  static const double gravity = 9.80665;

  static EvRangePrediction predict({
    required EvSensorData? data,
    required double batteryPercentage,
    required bool batteryPercentageValid,
  }) {
    if (data == null || !data.documentExists) {
      return _unavailable('Waiting for live EV-01 telemetry.');
    }
    if (!batteryPercentageValid) {
      return _unavailable('A valid battery percentage is required.');
    }

    final capacityWh = data.batteryCapacityWhValid && data.batteryCapacityWh > 0
        ? data.batteryCapacityWh
        : (data.batteryCapacityAhValid && data.batteryCapacityAh > 0
            ? data.batteryCapacityAh * nominalVoltageFor3S
            : 0.0);
    final capacityAvailable = capacityWh > 0;
    final remainingSoc = math.max(0.0, batteryPercentage - reserveSocPercent).toDouble();
    final usableEnergyWh = capacityAvailable ? capacityWh * remainingSoc / 100.0 : 0.0;

    double? consumption;
    var basis = '';
    var detail = '';

    final speedIsUseful = data.speedValid && data.speed > 1.0;

    // A route planner's average power is best for a planned route because it
    // can include expected gradients, speed limits and stop/start demand.
    if (data.plannedRoutePowerWValid && speedIsUseful) {
      consumption = data.plannedRoutePowerW / data.speed;
      basis = 'Route power + speed';
      detail = 'Uses plannedRoutePowerW at ${data.speed.toStringAsFixed(1)} km/h. The route planner should include grade, stops and current payload.';
    }

    // INA219 is assumed to measure the 3–5 V buck-converter output feeding
    // the small DC motor. Convert output power to estimated pack-side power
    // using a visible default efficiency until it is measured/calibrated.
    // P_battery ~= P_motor_supply / buck efficiency.
    final isDischargingOrDirectionUnknown = !data.currentValid || data.current >= 0;
    if (consumption == null &&
        data.powerValid &&
        data.power > 0 &&
        speedIsUseful &&
        isDischargingOrDirectionUnknown) {
      final buckEfficiency = defaultBuckEfficiencyPercent / 100.0;
      final estimatedBatteryPowerW = data.power / buckEfficiency;
      consumption = estimatedBatteryPowerW / data.speed;
      basis = 'Buck output power + GPS speed';
      detail = 'Uses INA219 motor-supply output power and GPS speed. Battery-side consumption assumes ${defaultBuckEfficiencyPercent.toStringAsFixed(0)}% buck efficiency until the converter is calibrated; load and road demand are reflected only to the extent they affect measured power.';
    }

    // Torque × angular velocity gives mechanical motor power. Only use this
    // fallback when the controller supplies torque, RPM and motor efficiency.
    if (consumption == null &&
        speedIsUseful &&
        data.motorTorqueNmValid &&
        data.motorRpmValid &&
        data.motorEfficiencyPercentValid &&
        data.motorEfficiencyPercent > 0) {
      final mechanicalPowerW = data.motorTorqueNm *
          data.motorRpm *
          (2 * math.pi / 60.0);
      final electricalPowerW = mechanicalPowerW /
          (data.motorEfficiencyPercent / 100.0);
      if (electricalPowerW > 0 && electricalPowerW.isFinite) {
        consumption = electricalPowerW / data.speed;
        basis = 'Motor torque/RPM model';
        detail = 'Uses motor torque, RPM, efficiency and GPS speed; verify controller units.';
      }
    }

    // A calibrated drive-test value is a fallback when instantaneous power is
    // unavailable. Add uphill energy only when mass and drivetrain efficiency
    // are explicitly configured. Downhill regeneration is not assumed.
    if (consumption == null &&
        data.energyConsumptionWhPerKmValid &&
        data.energyConsumptionWhPerKm > 0) {
      consumption = data.energyConsumptionWhPerKm;
      basis = 'Calibrated drive-test consumption';
      detail = 'Uses calibrated Wh/km; route-grade correction is applied only when its inputs are supplied.';

      if (data.plannedRouteGradePercentValid &&
          data.plannedRouteGradePercent > 0 &&
          data.vehicleMassKgValid &&
          data.drivetrainEfficiencyPercentValid &&
          data.drivetrainEfficiencyPercent > 0) {
        final totalMassKg = data.vehicleMassKg + (data.loadValid ? data.load : 0.0);
        final gradeFraction = data.plannedRouteGradePercent / 100.0;
        final drivetrainEfficiency = data.drivetrainEfficiencyPercent / 100.0;
        final uphillWhPerKm = totalMassKg * gravity * gradeFraction /
            (3.6 * drivetrainEfficiency);
        consumption += uphillWhPerKm;
        basis = 'Calibrated consumption + route grade';
        detail = 'Adds estimated uphill energy for a ${data.plannedRouteGradePercent.toStringAsFixed(1)}% grade; downhill regeneration is not credited.';
      }
    }

    // Optional physics fallback. It is enabled only when the user has supplied
    // all vehicle parameters, so the app does not silently invent vehicle mass,
    // drag, rolling resistance or drivetrain efficiency.
    if (consumption == null &&
        speedIsUseful &&
        data.vehicleMassKgValid &&
        data.rollingResistanceCoefficientValid &&
        data.drivetrainEfficiencyPercentValid &&
        data.drivetrainEfficiencyPercent > 0 &&
        data.dragCoefficientValid &&
        data.frontalAreaM2Valid) {
      final totalMassKg = data.vehicleMassKg + (data.loadValid ? data.load : 0.0);
      final speedMps = data.speed / 3.6;
      final rollingForceN = totalMassKg * gravity * data.rollingResistanceCoefficient;
      const airDensityKgPerM3 = 1.225;
      final aerodynamicForceN = 0.5 * airDensityKgPerM3 * data.dragCoefficient * data.frontalAreaM2 * speedMps * speedMps;
      final gradeFraction = data.plannedRouteGradePercentValid
          ? math.max(0.0, data.plannedRouteGradePercent / 100.0).toDouble()
          : 0.0;
      final gradeForceN = totalMassKg * gravity * gradeFraction;
      final wheelPowerW = (rollingForceN + aerodynamicForceN + gradeForceN) * speedMps;
      final drivetrainEfficiency = data.drivetrainEfficiencyPercent / 100.0;
      final batteryPowerW = wheelPowerW / drivetrainEfficiency;
      consumption = batteryPowerW / data.speed;
      basis = 'Vehicle/route physics model';
      detail = 'Uses mass, payload, speed, drag, rolling resistance, route grade and drivetrain efficiency. Calibrate against drive tests.';
    }

    if (consumption == null || !consumption.isFinite || consumption <= 0) {
      return EvRangePrediction(
        rangeAvailable: false,
        rangeKm: 0,
        consumptionAvailable: false,
        consumptionWhPerKm: 0,
        usableEnergyWh: usableEnergyWh,
        basis: 'Prediction inputs needed',
        detail: capacityAvailable
            ? 'Supply valid speed and power, torque/RPM plus motor efficiency, or calibrated Wh/km.'
            : 'Supply valid speed and power, torque/RPM plus motor efficiency, or calibrated Wh/km; also configure the real pack capacity.',
      );
    }

    if (!capacityAvailable) {
      return EvRangePrediction(
        rangeAvailable: false,
        rangeKm: 0,
        consumptionAvailable: true,
        consumptionWhPerKm: consumption,
        usableEnergyWh: 0,
        basis: basis,
        detail: '$detail Add batteryCapacityAh (or batteryCapacityWh) to Firestore to calculate range.',
      );
    }

    final rangeKm = usableEnergyWh / consumption;
    if (!rangeKm.isFinite || rangeKm < 0) {
      return _unavailable('Range calculation is invalid; verify sensor units and calibration.');
    }

    return EvRangePrediction(
      rangeAvailable: true,
      rangeKm: rangeKm,
      consumptionAvailable: true,
      consumptionWhPerKm: consumption,
      usableEnergyWh: usableEnergyWh,
      basis: basis,
      detail: detail,
    );
  }

  static EvRangePrediction _unavailable(String detail) {
    return EvRangePrediction(
      rangeAvailable: false,
      rangeKm: 0,
      consumptionAvailable: false,
      consumptionWhPerKm: 0,
      usableEnergyWh: 0,
      basis: 'Calibration needed',
      detail: detail,
    );
  }
}
