class ChargingStation {
  final int id;
  final String name;
  final double latitude;
  final double longitude;

  const ChargingStation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  factory ChargingStation.fromJson(Map<String, dynamic> json) {
    // Read the OpenStreetMap ID safely.
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    if (id == null) {
      throw const FormatException('Invalid charging station ID.');
    }

    // Read station tags safely.
    final rawTags = json['tags'];
    final Map<String, dynamic> tags = rawTags is Map
        ? Map<String, dynamic>.from(rawTags)
        : <String, dynamic>{};

    // Read coordinates safely.
    final rawLatitude = json['lat'];
    final rawLongitude = json['lon'];

    final latitude = rawLatitude is num
        ? rawLatitude.toDouble()
        : double.tryParse(rawLatitude?.toString() ?? '');

    final longitude = rawLongitude is num
        ? rawLongitude.toDouble()
        : double.tryParse(rawLongitude?.toString() ?? '');

    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw const FormatException('Invalid charging station coordinates.');
    }

    // Prefer the station name, then operator, then brand.
    final name = _firstNonEmpty([
      tags['name'],
      tags['operator'],
      tags['brand'],
    ]);

    return ChargingStation(
      id: id,
      name: name ?? 'EV Charging Station',
      latitude: latitude,
      longitude: longitude,
    );
  }

  static String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim();

      if (text != null && text.isNotEmpty) {
        return text;
      }
    }

    return null;
  }
}
