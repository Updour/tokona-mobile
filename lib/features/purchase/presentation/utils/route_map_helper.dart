import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:tokona/features/purchase/data/services/shipment_city_geocoder.dart';

class RouteMapMetrics {
  final double totalKm;
  final String distanceLabel;
  final String etaLabel;

  const RouteMapMetrics({
    required this.totalKm,
    required this.distanceLabel,
    required this.etaLabel,
  });
}

class RouteMapHelper {
  RouteMapHelper._();

  static const Distance _distance = Distance();
  static final Map<String, List<LatLng>> _roadCache = {};

  static RouteMapMetrics? estimateMetrics(
    List<GeoRouteStop> stops, {
    required bool isCargo,
    required bool isDelivered,
  }) {
    if (stops.length < 2) return null;
    double km = 0;
    for (int i = 0; i < stops.length - 1; i++) {
      km += _distance.as(LengthUnit.Kilometer, stops[i].point, stops[i + 1].point);
    }
    if (km < 1) return null;
    final distText = km >= 100 ? '~${km.round()} km' : '~${km.toStringAsFixed(1)} km';
    if (isDelivered) {
      return RouteMapMetrics(totalKm: km, distanceLabel: distText, etaLabel: 'Sudah tiba');
    }
    final minDays = isCargo ? (km / 320).ceil().clamp(2, 7) : (km / 450).ceil().clamp(1, 5);
    return RouteMapMetrics(
      totalKm: km,
      distanceLabel: distText,
      etaLabel: 'Estimasi $minDays–${minDays + 1} hari',
    );
  }

  /// Fetches the actual driving road geometry via free public OSRM API (no API key).
  /// Falls back cleanly to a curved arc when offline or unreachable.
  static Future<List<LatLng>> fetchRoadRoute(List<LatLng> stops) async {
    if (stops.length < 2) return stops;
    final key = stops.map((p) => '${p.latitude.toStringAsFixed(3)},${p.longitude.toStringAsFixed(3)}').join(';');
    if (_roadCache.containsKey(key)) return _roadCache[key]!;

    try {
      final coords = stops.map((p) => '${p.longitude},${p.latitude}').join(';');
      final uri = Uri.parse('https://router.project-osrm.org/route/v1/driving/$coords?overview=full&geometries=geojson');
      final resp = await http.get(uri, headers: {'User-Agent': 'TokonaPOS/1.0'}).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>? ?? [];
        if (routes.isNotEmpty) {
          final geom = (routes.first as Map<String, dynamic>)['geometry'] as Map<String, dynamic>?;
          final rawCoords = geom?['coordinates'] as List<dynamic>? ?? [];
          final pts = rawCoords
              .whereType<List<dynamic>>()
              .where((c) => c.length >= 2)
              .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          if (pts.length >= 2) {
            _roadCache[key] = pts;
            return pts;
          }
        }
      }
    } catch (_) {}

    return buildCurvedRoute(stops);
  }

  static List<LatLng> buildCurvedRoute(List<LatLng> points, {int segmentsPerLeg = 18}) {
    if (points.length < 2) return points;
    final curved = <LatLng>[];
    for (int i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final midLat = (a.latitude + b.latitude) / 2;
      final midLng = (a.longitude + b.longitude) / 2;
      final dLat = b.latitude - a.latitude;
      final dLng = b.longitude - a.longitude;
      final len = math.sqrt(dLat * dLat + dLng * dLng);
      final offset = len * 0.16 * (i.isEven ? 1.0 : -1.0);
      final ctrlLat = midLat + (len > 0 ? (-dLng / len) * offset : 0);
      final ctrlLng = midLng + (len > 0 ? (dLat / len) * offset : 0);

      for (int s = 0; s < segmentsPerLeg; s++) {
        final t = s / segmentsPerLeg;
        final inv = 1 - t;
        curved.add(LatLng(
          inv * inv * a.latitude + 2 * inv * t * ctrlLat + t * t * b.latitude,
          inv * inv * a.longitude + 2 * inv * t * ctrlLng + t * t * b.longitude,
        ));
      }
    }
    curved.add(points.last);
    return curved;
  }

  static LatLng interpolatePolyline(List<LatLng> poly, double rawT) {
    if (poly.isEmpty) return const LatLng(-6.2088, 106.8456);
    if (poly.length == 1) return poly.first;
    final t = rawT.clamp(0.0, 1.0);
    final scaled = t * (poly.length - 1);
    final idx = scaled.floor().clamp(0, poly.length - 2);
    final frac = scaled - idx;
    final a = poly[idx];
    final b = poly[idx + 1];
    return LatLng(a.latitude + (b.latitude - a.latitude) * frac, a.longitude + (b.longitude - a.longitude) * frac);
  }

  static double headingAtPolyline(List<LatLng> poly, double rawT) {
    if (poly.length < 2) return 0;
    final idx = (rawT.clamp(0.0, 1.0) * (poly.length - 1)).floor().clamp(0, poly.length - 2);
    final a = poly[idx];
    final b = poly[idx + 1];
    final dx = b.longitude - a.longitude;
    final dy = -(b.latitude - a.latitude);
    if (dx.abs() < 1e-7 && dy.abs() < 1e-7) return 0;
    return math.atan2(dy, dx).clamp(-0.6, 0.6);
  }

  /// Computes progress in [0, target] that moves smoothly between checkpoints
  /// and pauses briefly at each intermediate hub/dropship before continuing.
  static double stopAndGoProgress(double rawT, int waypointCount, double target) {
    final t = rawT.clamp(0.0, 1.0);
    if (waypointCount <= 2 || target <= 0.05) return _easeInOut(t) * target;
    final legs = waypointCount - 1;
    final activeLegs = (target * legs).clamp(0.0, legs.toDouble()).ceil().clamp(1, legs);
    final slot = 1.0 / activeLegs;
    final legIndex = (t / slot).floor().clamp(0, activeLegs - 1);
    final localT = ((t - legIndex * slot) / slot).clamp(0.0, 1.0);
    final eased = localT < 0.72 ? _easeInOut(localT / 0.72) : 1.0;
    final legStart = legIndex / legs;
    final legEnd = ((legIndex + 1) / legs).clamp(0.0, target);
    return (legStart + (legEnd - legStart) * eased).clamp(0.0, target);
  }

  static double _easeInOut(double x) => x < 0.5 ? 2 * x * x : 1 - math.pow(-2 * x + 2, 2) / 2;
}
