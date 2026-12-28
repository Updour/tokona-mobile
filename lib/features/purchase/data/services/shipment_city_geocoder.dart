import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';

class GeoRouteStop {
  final String label;
  final String? time;
  final LatLng point;
  final bool reached;
  final bool isCurrent;

  const GeoRouteStop({
    required this.label,
    this.time,
    required this.point,
    required this.reached,
    this.isCurrent = false,
  });
}

class ShipmentCityGeocoder {
  ShipmentCityGeocoder._();

  static const String _cachePrefix = 'geo_city_';
  static final Map<String, LatLng> _memory = {};

  static const Map<String, LatLng> _knownCities = {
    'jakarta': LatLng(-6.2088, 106.8456),
    'jakarta utara': LatLng(-6.1384, 106.8639),
    'jakarta barat': LatLng(-6.1674, 106.7637),
    'jakarta timur': LatLng(-6.2250, 106.9004),
    'jakarta selatan': LatLng(-6.2615, 106.8106),
    'jakarta pusat': LatLng(-6.1865, 106.8341),
    'tangerang': LatLng(-6.1783, 106.6319),
    'tangerang selatan': LatLng(-6.2886, 106.7179),
    'bekasi': LatLng(-6.2383, 106.9756),
    'depok': LatLng(-6.4025, 106.7942),
    'bogor': LatLng(-6.5971, 106.8060),
    'cikarang': LatLng(-6.2611, 107.1528),
    'karawang': LatLng(-6.3227, 107.3376),
    'serang': LatLng(-6.1149, 106.1503),
    'cilegon': LatLng(-6.0025, 106.0111),
    'bandung': LatLng(-6.9175, 107.6191),
    'cimahi': LatLng(-6.8722, 107.5422),
    'cirebon': LatLng(-6.7063, 108.5570),
    'tasikmalaya': LatLng(-7.3274, 108.2207),
    'garut': LatLng(-7.2279, 107.9087),
    'purwokerto': LatLng(-7.4243, 109.2396),
    'tegal': LatLng(-6.8797, 109.1256),
    'pekalongan': LatLng(-6.8898, 109.6746),
    'semarang': LatLng(-6.9667, 110.4167),
    'salatiga': LatLng(-7.3305, 110.5084),
    'solo': LatLng(-7.5755, 110.8243),
    'surakarta': LatLng(-7.5755, 110.8243),
    'yogyakarta': LatLng(-7.7956, 110.3695),
    'jogja': LatLng(-7.7956, 110.3695),
    'magelang': LatLng(-7.4797, 110.2177),
    'kudus': LatLng(-6.8048, 110.8405),
    'surabaya': LatLng(-7.2575, 112.7521),
    'sidoarjo': LatLng(-7.4478, 112.7183),
    'gresik': LatLng(-7.1566, 112.6555),
    'malang': LatLng(-7.9666, 112.6326),
    'kediri': LatLng(-7.8480, 112.0178),
    'madiun': LatLng(-7.6298, 111.5239),
    'mojokerto': LatLng(-7.4722, 112.4336),
    'pasuruan': LatLng(-7.6453, 112.9075),
    'probolinggo': LatLng(-7.7543, 113.2159),
    'jorongan': LatLng(-7.8322, 113.2261),
    'leces': LatLng(-7.8339, 113.2372),
    'kraksaan': LatLng(-7.7618, 113.4139),
    'lumajang': LatLng(-8.1335, 113.2248),
    'situbondo': LatLng(-7.7063, 114.0098),
    'bondowoso': LatLng(-7.9135, 113.8214),
    'jember': LatLng(-8.1845, 113.6681),
    'banyuwangi': LatLng(-8.2192, 114.3691),
    'lamongan': LatLng(-7.1193, 112.4150),
    'tuban': LatLng(-6.8976, 112.0649),
    'bojonegoro': LatLng(-7.1502, 111.8817),
    'denpasar': LatLng(-8.6705, 115.2126),
    'bali': LatLng(-8.4095, 115.1889),
    'medan': LatLng(3.5952, 98.6722),
    'palembang': LatLng(-2.9761, 104.7754),
    'pekanbaru': LatLng(0.5071, 101.4478),
    'padang': LatLng(-0.9471, 100.4172),
    'lampung': LatLng(-5.4500, 105.2667),
    'bandar lampung': LatLng(-5.4500, 105.2667),
    'batam': LatLng(1.0456, 104.0305),
    'jambi': LatLng(-1.6101, 103.6131),
    'makassar': LatLng(-5.1477, 119.4327),
    'manado': LatLng(1.4748, 124.8421),
    'balikpapan': LatLng(-1.2379, 116.8529),
    'samarinda': LatLng(-0.5022, 117.1536),
    'banjarmasin': LatLng(-3.3194, 114.5908),
    'pontianak': LatLng(-0.0263, 109.3425),
    'mataram': LatLng(-8.5833, 116.1167),
  };

  static bool _isMasked(String? s) {
    if (s == null || s.trim().isEmpty) return true;
    return s.contains('***');
  }

  static String? extractCityHint(String text) {
    final lower = text.toLowerCase();
    final sortedKeys = _knownCities.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final city in sortedKeys) {
      if (lower.contains(city)) return city;
    }
    return null;
  }

  /// Extracts a human-readable hub/location name from courier tracking descriptions
  /// (SPX Express, Anteraja, J&T Express, J&T Cargo).
  static String? extractHubName(String description, {bool short = false}) {
    final text = description.trim();
    if (text.isEmpty) return null;

    final patterns = [
      RegExp(r'(?:lokasi\s+(?:transit|sortir)|diproses\s+di|disortir\s+di|tiba\s+di|dikirim\s+dari)\s+([^.]+?)(?:\s+(?:ke|via|dengan)\b|\.|$)', caseSensitive: false),
      RegExp(r'\b(hub\s+[^.,]+)', caseSensitive: false),
      RegExp(r'\b([A-Za-z0-9\s]+?(?:First Mile Hub|Last Mile Hub|Sorting Center|Transit Point|DC))\b', caseSensitive: false),
    ];

    String? raw;
    for (final re in patterns) {
      final m = re.firstMatch(text);
      if (m != null) {
        final candidate = (m.group(1) ?? '').trim().replaceAll(RegExp(r'[.,]+$'), '').trim();
        if (candidate.length >= 4) {
          raw = candidate;
          break;
        }
      }
    }

    if (raw == null) {
      final city = extractCityHint(text);
      return city != null ? _titleCase(city) : null;
    }

    raw = raw.replaceFirst(RegExp(r'^(?:lokasi\s+(?:transit|sortir)\s+)', caseSensitive: false), '').trim();
    if (short && raw.contains(',')) {
      final parts = raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      if (parts.length >= 2) raw = parts.last;
    }
    if (short && raw.length > 22) {
      raw = '${raw.substring(0, 21).trim()}…';
    }
    return raw;
  }

  static String _titleCase(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  static Future<LatLng?> resolve(String rawPlace) async {
    final clean = rawPlace.trim();
    if (clean.isEmpty || _isMasked(clean)) return null;
    final lower = clean.toLowerCase();

    final knownHit = extractCityHint(lower);
    if (knownHit != null) return _knownCities[knownHit];

    if (_memory.containsKey(lower)) return _memory[lower];

    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('$_cachePrefix$lower');
      if (cached != null && cached.contains(',')) {
        final parts = cached.split(',');
        final lat = double.tryParse(parts[0]);
        final lng = double.tryParse(parts[1]);
        if (lat != null && lng != null) {
          final ll = LatLng(lat, lng);
          _memory[lower] = ll;
          return ll;
        }
      }

      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': '$clean, Indonesia',
        'format': 'json',
        'limit': '1',
      });
      final resp = await http
          .get(uri, headers: {'User-Agent': 'TokonaPOS/1.0'})
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        if (list.isNotEmpty && list.first is Map<String, dynamic>) {
          final m = list.first as Map<String, dynamic>;
          final lat = double.tryParse(m['lat']?.toString() ?? '');
          final lng = double.tryParse(m['lon']?.toString() ?? '');
          if (lat != null && lng != null) {
            final ll = LatLng(lat, lng);
            _memory[lower] = ll;
            await prefs.setString('$_cachePrefix$lower', '$lat,$lng');
            return ll;
          }
        }
      }
    } catch (e) {
      debugPrint('[Geocoder] Skip $clean: $e');
    }
    return null;
  }

  static Future<List<GeoRouteStop>> resolveRouteStops(ShipmentTrackingResult res) async {
    final stops = <GeoRouteStop>[];

    Future<void> tryAdd(String? raw, {String? time, bool reached = true, bool isCurrent = false}) async {
      if (raw == null || raw.trim().isEmpty || _isMasked(raw)) return;
      final hint = extractCityHint(raw);
      final label = hint != null ? _titleCase(hint) : raw.trim();
      if (stops.any((s) => s.label.toLowerCase() == label.toLowerCase())) return;
      final coord = await resolve(label);
      if (coord != null) {
        stops.add(GeoRouteStop(label: label, time: time, point: coord, reached: reached, isCurrent: isCurrent));
      }
    }

    await tryAdd(res.originCity);
    final chrono = res.timeline.reversed.toList();
    for (int i = 0; i < chrono.length; i++) {
      final p = chrono[i];
      final source = (p.location != null && p.location!.trim().isNotEmpty)
          ? p.location!
          : p.description;
      final hint = extractCityHint(source);
      if (hint != null) {
        await tryAdd(hint, time: p.scanTime, reached: true, isCurrent: i == chrono.length - 1);
      }
    }
    await tryAdd(res.destinationCity, reached: res.isDelivered, isCurrent: res.isDelivered);

    if (stops.isEmpty) {
      stops.add(const GeoRouteStop(label: 'Jakarta (Indonesia)', point: LatLng(-6.2088, 106.8456), reached: true, isCurrent: true));
    } else if (stops.every((s) => !s.isCurrent)) {
      final last = stops.removeLast();
      stops.add(GeoRouteStop(label: last.label, time: last.time, point: last.point, reached: last.reached, isCurrent: true));
    }
    return stops;
  }
}
