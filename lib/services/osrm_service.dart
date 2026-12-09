import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class OsrmService {
  static const String _osrmBaseUrl = 'https://router.project-osrm.org/route/v1/driving';

  /// Fetches road-locked route geometry between two coordinates using OSRM
  static Future<List<LatLng>> getRoadPath(LatLng start, LatLng end) async {
    final String url =
        '$_osrmBaseUrl/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';

    try {
      final response = await http
          .get(Uri.parse(url), headers: {'User-Agent': 'AplikasiSupirPintar/1.0'})
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final List<dynamic> coords = data['routes'][0]['geometry']['coordinates'];
          return coords.map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
        }
      }
    } catch (e) {
      debugPrint("OSRM Route API exception: $e. Falling back to direct line.");
    }

    // Fallback: direct line if OSRM is unreachable
    return [start, end];
  }

  /// Fetches road-locked route geometry across multiple waypoints using OSRM
  static Future<List<LatLng>> getMultiPointRoadPath(List<LatLng> points) async {
    if (points.length < 2) return points;

    // Limit to max 25 points per OSRM request to prevent URL overflow
    final sampledPoints = points.length > 20
        ? _samplePoints(points, 20)
        : points;

    final String waypointsStr = sampledPoints
        .map((p) => '${p.longitude},${p.latitude}')
        .join(';');
    final String url = '$_osrmBaseUrl/$waypointsStr?overview=full&geometries=geojson';

    try {
      final response = await http
          .get(Uri.parse(url), headers: {'User-Agent': 'AplikasiSupirPintar/1.0'})
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final List<dynamic> coords = data['routes'][0]['geometry']['coordinates'];
          return coords.map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
        }
      }
    } catch (e) {
      debugPrint("OSRM MultiPoint API exception: $e. Falling back to raw coordinates.");
    }

    return points;
  }

  static List<LatLng> _samplePoints(List<LatLng> points, int maxCount) {
    if (points.length <= maxCount) return points;
    List<LatLng> sampled = [points.first];
    double step = (points.length - 1) / (maxCount - 1);
    for (int i = 1; i < maxCount - 1; i++) {
      int index = (i * step).round();
      sampled.add(points[index]);
    }
    sampled.add(points.last);
    return sampled;
  }
}
