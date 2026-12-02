class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.status,
    required this.batteryPercentage,
    required this.temperature,
    required this.load,
    required this.locationStatus,
  });

  final String id;
  final String status;
  final int batteryPercentage;
  final double temperature;
  final double load;
  final String locationStatus;
}
