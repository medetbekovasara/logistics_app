import 'package:latlong2/latlong.dart';

class RouteInfo {
  final List<LatLng> points;
  final int etaMinutes;

  const RouteInfo({
    required this.points,
    required this.etaMinutes,
  });
}
