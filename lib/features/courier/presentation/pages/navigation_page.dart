import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:math' as math;
import '../../domain/entities/order.dart';
import '../../domain/entities/location.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/routing_service.dart';
import '../../../../shared/services/cached_tile_provider.dart';

class NavigationPage extends StatefulWidget {
  final Order order;
  final bool isPickup; // true если едем на забор, false если на доставку

  const NavigationPage({
    super.key,
    required this.order,
    this.isPickup = true,
  });

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  final RoutingService _routingService = RoutingService();

  Location? _currentLocation;
  RouteResult? _routeResult;
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _initializeNavigation();
  }

  Future<void> _initializeNavigation() async {
    await _getCurrentLocation();
    if (_currentLocation != null) {
      await _buildRoute();
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final location = await _locationService.getCurrentLocation();
      if (location != null && mounted) {
        setState(() {
          _currentLocation = location;
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  Future<void> _buildRoute() async {
    if (_currentLocation == null) return;

    setState(() {
      _isLoadingRoute = true;
    });

    final destination = widget.isPickup
        ? widget.order.pickupLocation
        : widget.order.dropoffLocation;

    try {
      // Используем OSRM для построения маршрута по дорогам
      final result = await _routingService.getRoute(
        start: LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
        end: LatLng(destination.latitude, destination.longitude),
      );

      if (mounted) {
        setState(() {
          _routeResult = result;
          _isLoadingRoute = false;
        });

        if (result != null) {
          debugPrint('Route built with ${result.points.length} points, distance: ${result.distanceKm.toStringAsFixed(2)} km, duration: ${result.durationMinutes.toStringAsFixed(1)} min');
          _centerOnRoute();
        } else {
          debugPrint('Failed to build route with OSRM');
        }
      }
    } catch (e) {
      debugPrint('Exception building route: $e');
      if (mounted) {
        setState(() {
          _isLoadingRoute = false;
        });
      }
    }
  }

  void _centerOnRoute() {
    if (_routeResult == null || _routeResult!.points.isEmpty) return;

    final bounds = LatLngBounds.fromPoints(_routeResult!.points);

    // Добавляем padding для лучшего отображения
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(50),
      ),
    );
  }

  double _calculateDirectDistance() {
    if (_currentLocation == null) return 0.0;

    final destination = widget.isPickup
        ? widget.order.pickupLocation
        : widget.order.dropoffLocation;

    // Формула Haversine для расчета прямого расстояния
    const double earthRadius = 6371; // км

    final lat1 = _currentLocation!.latitude * (math.pi / 180);
    final lat2 = destination.latitude * (math.pi / 180);
    final dLat = (destination.latitude - _currentLocation!.latitude) * (math.pi / 180);
    final dLon = (destination.longitude - _currentLocation!.longitude) * (math.pi / 180);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.isPickup
        ? widget.order.pickupAddress
        : widget.order.dropoffAddress;

    final destinationLocation = widget.isPickup
        ? widget.order.pickupLocation
        : widget.order.dropoffLocation;

    // Используем расстояние от маршрута, если доступно
    final distance = _routeResult?.distanceKm ?? _calculateDirectDistance();
    final duration = _routeResult?.durationMinutes ?? (distance * 3); // Fallback: ~20км/ч

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isPickup ? 'Навигация к забору' : 'Навигация к доставке'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Stack(
        children: [
          // Карта с OpenStreetMap
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation != null
                  ? LatLng(_currentLocation!.latitude, _currentLocation!.longitude)
                  : LatLng(destinationLocation.latitude, destinationLocation.longitude),
              initialZoom: 14.0,
              minZoom: 5.0,
              maxZoom: 18.0,
            ),
            children: [
              // CartoDB Positron @2x - высокое разрешение для четкости
              TileLayer(
                urlTemplate: 'https://a.basemaps.cartocdn.com/light_all/{z}/{x}/{y}@2x.png',
                userAgentPackageName: 'com.example.logistics_courier',
                maxZoom: 20,
                minZoom: 8,
                tileSize: 512, // Увеличенный размер для retina
                retinaMode: true, // Включаем для четкости
                keepBuffer: 3,
                panBuffer: 2,
                evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                // Используем кастомный провайдер с кэшированием
                tileProvider: CachedTileProvider(),
              ),

              // Линия маршрута - плавная с закругленными углами
              if (_routeResult != null && _routeResult!.points.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routeResult!.points,
                      strokeWidth: 5.0,
                      color: const Color(0xFF2196F3),
                      borderStrokeWidth: 2.0,
                      borderColor: Colors.white,
                      useStrokeWidthInMeter: false,
                      // Плавные закругленные углы на поворотах
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                  ],
                ),

              // Маркеры - компактные и элегантные
              MarkerLayer(
                markers: [
                  // Текущая позиция курьера - маленький круг с тенью
                  if (_currentLocation != null)
                    Marker(
                      point: LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
                      width: 24,
                      height: 24,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Точка назначения - компактный маркер
                  Marker(
                    point: LatLng(destinationLocation.latitude, destinationLocation.longitude),
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: widget.isPickup ? const Color(0xFFFF6F00) : const Color(0xFF388E3C),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Информационная панель сверху
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: widget.isPickup
                              ? const Color(0xFFFF6F00)
                              : const Color(0xFF2E7D32),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          destination,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _isLoadingRoute
                      ? Row(
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Строим маршрут...',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            const Icon(Icons.navigation, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              '${distance.toStringAsFixed(1)} км',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Icon(Icons.access_time, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              '~${duration.toStringAsFixed(0)} мин',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),

          // Кнопка центрирования на маршруте
          Positioned(
            top: 120,
            right: 16,
            child: FloatingActionButton.small(
              onPressed: _centerOnRoute,
              backgroundColor: Colors.white,
              heroTag: 'center_route',
              child: const Icon(Icons.zoom_out_map, color: Colors.blue),
            ),
          ),

          // Кнопка обновления локации
          Positioned(
            top: 170,
            right: 16,
            child: FloatingActionButton.small(
              onPressed: () async {
                await _getCurrentLocation();
                await _buildRoute();
              },
              backgroundColor: Colors.white,
              heroTag: 'refresh_location',
              child: const Icon(Icons.my_location, color: Colors.blue),
            ),
          ),
        ],
      ),
    );
  }
}
