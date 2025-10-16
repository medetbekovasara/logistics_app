import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../courier/domain/entities/route_info.dart';
import '../../../courier/domain/repositories/routing_repo.dart';
import '../../../../shared/services/api_service.dart';

class BackendRoutingRepo implements RoutingRepo {
  final ApiService _apiService;

  BackendRoutingRepo(this._apiService);

  @override
  Future<RouteInfo?> buildRoute(List<LatLng> points) async {
    if (points.length < 2) return null;

    try {
      final serializedPoints = points
          .map((point) => [point.latitude, point.longitude])
          .toList();

      final Response response = await _apiService.get(
        ApiConstants.route,
        queryParameters: {
          'points': jsonEncode(serializedPoints),
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return null;
      }

      final encoded = data['polyline'] as String?;
      final eta = data['eta_minutes'];

      if (encoded == null || eta == null) {
        return null;
      }

      final decodedPoints = _decodePolyline(encoded);

      return RouteInfo(
        points: decodedPoints,
        etaMinutes: (eta as num).round(),
      );
    } catch (e, stack) {
      debugPrint('Failed to build route: $e');
      debugPrint('$stack');
      return null;
    }
  }

  List<LatLng> _decodePolyline(String polyline) {
    final List<LatLng> coordinates = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < polyline.length) {
      final resultLat = _decodeValue(polyline, index);
      index = resultLat.nextIndex;
      lat += resultLat.shifted;

      final resultLng = _decodeValue(polyline, index);
      index = resultLng.nextIndex;
      lng += resultLng.shifted;

      coordinates.add(
        LatLng(lat / 1e5, lng / 1e5),
      );
    }

    return coordinates;
  }

  _DecodeResult _decodeValue(String polyline, int startIndex) {
    int result = 0;
    int shift = 0;
    int index = startIndex;

    while (index < polyline.length) {
      final b = polyline.codeUnitAt(index) - 63;
      index += 1;
      result |= (b & 0x1F) << shift;
      shift += 5;
      if (b < 0x20) break;
    }

    final delta = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

    return _DecodeResult(
      shifted: delta,
      nextIndex: index,
    );
  }
}

class _DecodeResult {
  final int shifted;
  final int nextIndex;

  _DecodeResult({required this.shifted, required this.nextIndex});
}
