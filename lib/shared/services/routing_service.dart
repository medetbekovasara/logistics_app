import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RoutingService {
  // Free OSRM demo server
  static const String _baseUrl = 'https://router.project-osrm.org';

  /// Get route between two points using OSRM
  Future<RouteResult?> getRoute({
    required LatLng start,
    required LatLng end,
  }) async {
    try {
      // OSRM format: /route/v1/{profile}/{coordinates}
      final url = Uri.parse(
        '$_baseUrl/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List;

          // Convert GeoJSON coordinates to LatLng
          final points = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          final distance = route['distance'] as num; // meters
          final duration = route['duration'] as num; // seconds

          return RouteResult(
            points: points,
            distanceMeters: distance.toDouble(),
            durationSeconds: duration.toDouble(),
          );
        }
      }

      return null;
    } catch (e) {
      print('Error getting route from OSRM: $e');
      return null;
    }
  }

  /// Get route with multiple waypoints
  Future<RouteResult?> getRouteWithWaypoints({
    required List<LatLng> waypoints,
  }) async {
    if (waypoints.length < 2) return null;

    try {
      // Format coordinates for OSRM
      final coordsString = waypoints
          .map((point) => '${point.longitude},${point.latitude}')
          .join(';');

      final url = Uri.parse(
        '$_baseUrl/route/v1/driving/$coordsString?overview=full&geometries=geojson'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List;

          final points = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          final distance = route['distance'] as num;
          final duration = route['duration'] as num;

          return RouteResult(
            points: points,
            distanceMeters: distance.toDouble(),
            durationSeconds: duration.toDouble(),
          );
        }
      }

      return null;
    } catch (e) {
      print('Error getting route with waypoints from OSRM: $e');
      return null;
    }
  }
}

class RouteResult {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;

  RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  double get distanceKm => distanceMeters / 1000;
  double get durationMinutes => durationSeconds / 60;
}
