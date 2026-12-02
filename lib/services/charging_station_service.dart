import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/charging_station.dart';

class ChargingStationService {
  // Pass the Open Charge Map key using --dart-define.
  static const String _apiKey = String.fromEnvironment(
    'OPEN_CHARGE_MAP_API_KEY',
  );

  static const double _maxRadiusMeters = 25000;

  static const Duration _apiTimeout = Duration(seconds: 12);

  // Fresh cache is reused for 7 days.
  // Expired data is still available as a fallback.
  static const Duration _cacheDuration = Duration(days: 7);

  static const String _storagePrefix = 'ev_fleet_charging_stations_v1_';

  static final Map<String, _CacheEntry> _memoryCache = {};

  Future<List<ChargingStation>> getNearbyStations({
    required double latitude,
    required double longitude,
    double radiusMeters = 25000,
  }) async {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      debugPrint('Charging stations: Invalid coordinates.');
      return [];
    }

    final radius = radiusMeters.clamp(1000.0, _maxRadiusMeters).toDouble();

    final cacheKey =
        '${latitude.toStringAsFixed(3)}_'
        '${longitude.toStringAsFixed(3)}_'
        '${radius.round()}';

    // 1. Check memory first, then persistent storage.
    _CacheEntry? saved = _memoryCache[cacheKey];

    if (saved == null) {
      saved = await _loadPersistentCache(cacheKey);

      if (saved != null) {
        _memoryCache[cacheKey] = saved;
      }
    }

    // 2. If saved data is fresh, display it without waiting
    // for another API request.
    if (saved != null &&
        saved.stations.isNotEmpty &&
        DateTime.now().isBefore(saved.expiresAt)) {
      debugPrint('Loaded ${saved.stations.length} saved charging stations.');

      return _filterAndSort(saved.stations, latitude, longitude, radius);
    }

    // 3. If the API key is missing, use any saved data.
    if (_apiKey.trim().isEmpty) {
      debugPrint(
        'Open Charge Map API key is missing. '
        'Checking saved charging stations.',
      );

      if (saved != null && saved.stations.isNotEmpty) {
        return _filterAndSort(saved.stations, latitude, longitude, radius);
      }

      return [];
    }

    // 4. Fetch fresh results from Open Charge Map.
    try {
      debugPrint('Searching Open Charge Map...');

      final fetched = await _fetchOpenChargeMap(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radius,
      );

      final stations = _filterAndSort(fetched, latitude, longitude, radius);

      // Never replace useful saved results with an empty response.
      if (stations.isNotEmpty) {
        final entry = _CacheEntry(
          stations: stations,
          expiresAt: DateTime.now().add(_cacheDuration),
        );

        _memoryCache[cacheKey] = entry;

        // Save to disk-backed preferences for future app launches.
        await _savePersistentCache(cacheKey, entry);

        debugPrint(
          'SUCCESS: Found and saved ${stations.length} '
          'charging stations.',
        );

        return stations;
      }

      debugPrint(
        'Open Charge Map returned no stations. '
        'Keeping existing saved data if available.',
      );
    } catch (e) {
      debugPrint('Open Charge Map request failed: $e');
    }

    // 5. API failed or returned no useful results:
    // use the previous successful search, even if it has expired.
    if (saved != null && saved.stations.isNotEmpty) {
      debugPrint('Using ${saved.stations.length} previously saved stations.');

      return _filterAndSort(saved.stations, latitude, longitude, radius);
    }

    debugPrint('No saved charging stations available for this location.');

    return [];
  }

  // ============================================================
  // OPEN CHARGE MAP API
  // ============================================================

  Future<List<ChargingStation>> _fetchOpenChargeMap({
    required double latitude,
    required double longitude,
    required double radiusMeters,
  }) async {
    final uri = Uri.https('api.openchargemap.io', '/v3/poi/', {
      'output': 'json',
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'distance': (radiusMeters / 1000).toStringAsFixed(1),
      'distanceunit': 'KM',
      'countrycode': 'IN',
      'maxresults': '100',
      'compact': 'false',
      'verbose': 'false',
      'client': 'EVFleetMonitoring',
    });

    final response = await http
        .get(
          uri,
          headers: {
            'X-API-Key': _apiKey.trim(),
            'Accept': 'application/json',
            'User-Agent': 'EVFleetMonitoring/1.0',
          },
        )
        .timeout(_apiTimeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Open Charge Map HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw const FormatException('Invalid Open Charge Map response.');
    }

    final stations = <ChargingStation>[];

    for (final raw in decoded) {
      final item = _asMap(raw);
      final address = _asMap(item['AddressInfo']);
      final operatorInfo = _asMap(item['OperatorInfo']);

      final id = _asInt(item['ID']);
      final lat = _asDouble(address['Latitude']);
      final lon = _asDouble(address['Longitude']);

      if (id == null || lat == null || lon == null) {
        continue;
      }

      final title = (address['Title'] ?? '').toString().trim();
      final operatorName = (operatorInfo['Title'] ?? '').toString().trim();

      final tags = <String, dynamic>{
        'name': title.isNotEmpty ? title : 'EV Charging Station',
        'operator': operatorName,
        'addr:street': address['AddressLine1'] ?? '',
        'addr:city': address['Town'] ?? '',
      };

      stations.add(
        ChargingStation.fromJson({
          'id': id,
          'lat': lat,
          'lon': lon,
          'tags': tags,
        }),
      );
    }

    return stations;
  }

  // ============================================================
  // PERSISTENT LOCAL CACHE
  // ============================================================

  Future<_CacheEntry?> _loadPersistentCache(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final raw = prefs.getString('$_storagePrefix$cacheKey');

      if (raw == null || raw.isEmpty) {
        return null;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! Map) {
        return null;
      }

      final rawStations = decoded['stations'];

      if (rawStations is! List) {
        return null;
      }

      final stations = <ChargingStation>[];

      for (final rawStation in rawStations) {
        try {
          if (rawStation is Map) {
            stations.add(ChargingStation.fromJson(_asMap(rawStation)));
          }
        } catch (e) {
          debugPrint('Skipping invalid saved station: $e');
        }
      }

      if (stations.isEmpty) {
        return null;
      }

      final expiry =
          DateTime.tryParse((decoded['expiresAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0);

      debugPrint('Persistent cache loaded: ${stations.length} stations.');

      return _CacheEntry(
        stations: List<ChargingStation>.unmodifiable(stations),
        expiresAt: expiry,
      );
    } catch (e) {
      debugPrint('Could not read charging station cache: $e');
      return null;
    }
  }

  Future<void> _savePersistentCache(String cacheKey, _CacheEntry entry) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final payload = <String, dynamic>{
        'expiresAt': entry.expiresAt.toIso8601String(),
        'stations': entry.stations.map(_stationToCacheJson).toList(),
      };

      await prefs.setString('$_storagePrefix$cacheKey', jsonEncode(payload));

      debugPrint('Charging station cache saved successfully.');
    } catch (e) {
      // The current search can still work if disk caching fails.
      debugPrint('Could not save charging station cache: $e');
    }
  }

  // Keep the stored format compatible with ChargingStation.fromJson.
  Map<String, dynamic> _stationToCacheJson(ChargingStation station) {
    return {
      'id': station.id,
      'lat': station.latitude,
      'lon': station.longitude,
      'tags': {'name': station.name},
    };
  }

  // ============================================================
  // FILTERING AND DISTANCE
  // ============================================================

  List<ChargingStation> _filterAndSort(
    List<ChargingStation> stations,
    double latitude,
    double longitude,
    double radiusMeters,
  ) {
    final filtered = stations.where((station) {
      if (!station.latitude.isFinite || !station.longitude.isFinite) {
        return false;
      }

      final distance = _calculateDistance(
        latitude,
        longitude,
        station.latitude,
        station.longitude,
      );

      return distance <= radiusMeters;
    }).toList();

    filtered.sort((a, b) {
      final distanceA = _calculateDistance(
        latitude,
        longitude,
        a.latitude,
        a.longitude,
      );

      final distanceB = _calculateDistance(
        latitude,
        longitude,
        b.latitude,
        b.longitude,
      );

      return distanceA.compareTo(distanceB);
    });

    return List<ChargingStation>.unmodifiable(filtered);
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0;

    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;

    final lat1Rad = lat1 * math.pi / 180;
    final lat2Rad = lat2 * math.pi / 180;

    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) * math.pow(math.sin(dLon / 2), 2);

    final safeA = a.clamp(0.0, 1.0).toDouble();

    return 2 * earthRadius * math.asin(math.sqrt(safeA));
  }

  // ============================================================
  // HELPERS
  // ============================================================

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }

    return {};
  }

  double? _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '');
  }

  int? _asInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '');
  }
}

class _CacheEntry {
  final List<ChargingStation> stations;
  final DateTime expiresAt;

  const _CacheEntry({required this.stations, required this.expiresAt});
}
