import 'package:latlong2/latlong.dart';

import '../entities/route_info.dart';

abstract class RoutingRepo {
  Future<RouteInfo?> buildRoute(List<LatLng> points);
}
