class EvSensorData {
  final String vehicleId;

  final double batteryPercentage;
  final double voltage;
  final double current;
  final double power;

  final double temperature;
  final double temperature1;
  final double temperature2;
  final double temperature3;
  final double temperature4;

  final double load;
  final double latitude;
  final double longitude;
  final double speed;

  final double batteryCapacityWh;
  final double batteryCapacityAh;
  final double batteryMassKg;
  final double batteryVolumeL;
  final double energyConsumptionWhPerKm;

  final double plannedRoutePowerW;
  final double motorTorqueNm;
  final double motorRpm;
  final double motorEfficiencyPercent;
  final double vehicleMassKg;
  final double plannedRouteGradePercent;
  final double plannedRouteDistanceKm;
  final double drivetrainEfficiencyPercent;
  final double rollingResistanceCoefficient;
  final double dragCoefficient;
  final double frontalAreaM2;

  final String status;
  final String location;
  final String dataSource;
  final DateTime? lastUpdated;

  final bool documentExists;
  final bool batteryPercentageValid;
  final bool voltageValid;
  final bool voltagePackMismatch;
  final bool currentValid;
  final bool powerValid;

  final bool temperatureValid;
  final bool temperature1Valid;
  final bool temperature2Valid;
  final bool temperature3Valid;
  final bool temperature4Valid;

  final bool loadValid;
  final bool latitudeValid;
  final bool longitudeValid;
  final bool speedValid;

  final bool batteryCapacityWhValid;
  final bool batteryCapacityAhValid;
  final bool batteryMassKgValid;
  final bool batteryVolumeLValid;
  final bool energyConsumptionWhPerKmValid;

  final bool plannedRoutePowerWValid;
  final bool motorTorqueNmValid;
  final bool motorRpmValid;
  final bool motorEfficiencyPercentValid;
  final bool vehicleMassKgValid;
  final bool plannedRouteGradePercentValid;
  final bool plannedRouteDistanceKmValid;
  final bool drivetrainEfficiencyPercentValid;
  final bool rollingResistanceCoefficientValid;
  final bool dragCoefficientValid;
  final bool frontalAreaM2Valid;

  final bool freshnessKnown;
  final bool isStale;

  const EvSensorData({
    required this.vehicleId,
    this.batteryPercentage = 0,
    this.voltage = 0,
    this.current = 0,
    this.power = 0,
    this.temperature = 0,
    this.temperature1 = 0,
    this.temperature2 = 0,
    this.temperature3 = 0,
    this.temperature4 = 0,
    this.load = 0,
    this.latitude = 0,
    this.longitude = 0,
    this.speed = 0,
    this.batteryCapacityWh = 0,
    this.batteryCapacityAh = 0,
    this.batteryMassKg = 0,
    this.batteryVolumeL = 0,
    this.energyConsumptionWhPerKm = 0,
    this.plannedRoutePowerW = 0,
    this.motorTorqueNm = 0,
    this.motorRpm = 0,
    this.motorEfficiencyPercent = 0,
    this.vehicleMassKg = 0,
    this.plannedRouteGradePercent = 0,
    this.plannedRouteDistanceKm = 0,
    this.drivetrainEfficiencyPercent = 0,
    this.rollingResistanceCoefficient = 0,
    this.dragCoefficient = 0,
    this.frontalAreaM2 = 0,
    this.status = 'Offline',
    this.location = 'Unknown',
    this.dataSource = 'OFFLINE',
    this.lastUpdated,
    this.documentExists = false,
    this.batteryPercentageValid = false,
    this.voltageValid = false,
    this.voltagePackMismatch = false,
    this.currentValid = false,
    this.powerValid = false,
    this.temperatureValid = false,
    this.temperature1Valid = false,
    this.temperature2Valid = false,
    this.temperature3Valid = false,
    this.temperature4Valid = false,
    this.loadValid = false,
    this.latitudeValid = false,
    this.longitudeValid = false,
    this.speedValid = false,
    this.batteryCapacityWhValid = false,
    this.batteryCapacityAhValid = false,
    this.batteryMassKgValid = false,
    this.batteryVolumeLValid = false,
    this.energyConsumptionWhPerKmValid = false,
    this.plannedRoutePowerWValid = false,
    this.motorTorqueNmValid = false,
    this.motorRpmValid = false,
    this.motorEfficiencyPercentValid = false,
    this.vehicleMassKgValid = false,
    this.plannedRouteGradePercentValid = false,
    this.plannedRouteDistanceKmValid = false,
    this.drivetrainEfficiencyPercentValid = false,
    this.rollingResistanceCoefficientValid = false,
    this.dragCoefficientValid = false,
    this.frontalAreaM2Valid = false,
    this.freshnessKnown = false,
    this.isStale = false,
  });
}
