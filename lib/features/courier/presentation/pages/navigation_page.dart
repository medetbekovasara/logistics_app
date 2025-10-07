import 'package:flutter/material.dart';
import 'package:yandex_mapkit/yandex_mapkit.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:math';
import '../../domain/entities/order.dart';
import '../../domain/entities/location.dart';
import '../../../../shared/services/location_service.dart';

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
  late YandexMapController _mapController;
  final LocationService _locationService = LocationService();
  Location? _currentLocation;
  bool _isMapReady = false;
  List<Point> _routePoints = [];
  DrivingSession? _drivingSession;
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
      // Создаем запрос на построение маршрута
      final startPoint = Point(
        latitude: _currentLocation!.latitude,
        longitude: _currentLocation!.longitude,
      );
      final endPoint = Point(
        latitude: destination.latitude,
        longitude: destination.longitude,
      );

      // Используем Yandex Driving Router для построения маршрута по дорогам
      final resultWithSession = await YandexDriving.requestRoutes(
        points: [
          RequestPoint(point: startPoint, requestPointType: RequestPointType.wayPoint),
          RequestPoint(point: endPoint, requestPointType: RequestPointType.wayPoint),
        ],
        drivingOptions: const DrivingOptions(
          routesCount: 1,
        ),
      );

      final session = resultWithSession.$1;
      final result = await resultWithSession.$2;

      _drivingSession = session;

      // Обрабатываем результат
      if (mounted) {
        if (result.error != null) {
          debugPrint('Error building route: ${result.error}');
          // Fallback на прямую линию
          setState(() {
            _routePoints = [startPoint, endPoint];
            _isLoadingRoute = false;
          });
        } else if (result.routes != null && result.routes!.isNotEmpty) {
          final route = result.routes!.first;
          final geometry = route.geometry;

          setState(() {
            _routePoints = geometry.points;
            _isLoadingRoute = false;
          });

          debugPrint('Route built with ${_routePoints.length} points');
        } else {
          debugPrint('No routes found');
          setState(() {
            _routePoints = [startPoint, endPoint];
            _isLoadingRoute = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Exception building route: $e');
      // Fallback на прямую линию
      setState(() {
        _routePoints = [
          Point(
            latitude: _currentLocation!.latitude,
            longitude: _currentLocation!.longitude,
          ),
          Point(
            latitude: destination.latitude,
            longitude: destination.longitude,
          ),
        ];
        _isLoadingRoute = false;
      });
    }
  }

  Future<Uint8List> _createCircleIcon(Color color, {double size = 60}) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - 4, paint);
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - 4, strokePaint);

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<List<MapObject>> _buildMapObjects() async {
    final mapObjects = <MapObject>[];

    if (_currentLocation == null) return mapObjects;

    // Текущая позиция курьера (темно-синий)
    final courierIcon = await _createCircleIcon(const Color(0xFF0D47A1));
    mapObjects.add(
      PlacemarkMapObject(
        mapId: const MapObjectId('current_location'),
        point: Point(
          latitude: _currentLocation!.latitude,
          longitude: _currentLocation!.longitude,
        ),
        icon: PlacemarkIcon.single(
          PlacemarkIconStyle(
            image: BitmapDescriptor.fromBytes(courierIcon),
            scale: 1.0,
          ),
        ),
      ),
    );

    // Точка назначения
    final destination = widget.isPickup
        ? widget.order.pickupLocation
        : widget.order.dropoffLocation;

    final destinationColor =
        widget.isPickup ? const Color(0xFFFF6F00) : const Color(0xFF2E7D32);
    final destinationIcon = await _createCircleIcon(destinationColor);

    mapObjects.add(
      PlacemarkMapObject(
        mapId: const MapObjectId('destination'),
        point: Point(
          latitude: destination.latitude,
          longitude: destination.longitude,
        ),
        icon: PlacemarkIcon.single(
          PlacemarkIconStyle(
            image: BitmapDescriptor.fromBytes(destinationIcon),
            scale: 1.0,
          ),
        ),
      ),
    );

    // Линия маршрута
    if (_routePoints.isNotEmpty) {
      mapObjects.add(
        PolylineMapObject(
          mapId: const MapObjectId('route'),
          polyline: Polyline(points: _routePoints),
          strokeColor: Colors.blue,
          strokeWidth: 4.0,
        ),
      );
    }

    return mapObjects;
  }

  void _centerOnRoute() {
    if (_routePoints.isEmpty || !_isMapReady) return;

    // Вычисляем границы для всех точек маршрута
    double minLat = _routePoints[0].latitude;
    double maxLat = _routePoints[0].latitude;
    double minLon = _routePoints[0].longitude;
    double maxLon = _routePoints[0].longitude;

    for (final point in _routePoints) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLon) minLon = point.longitude;
      if (point.longitude > maxLon) maxLon = point.longitude;
    }

    // Центр карты
    final centerLat = (minLat + maxLat) / 2;
    final centerLon = (minLon + maxLon) / 2;

    // Вычисляем подходящий зум
    final latDiff = maxLat - minLat;
    final lonDiff = maxLon - minLon;
    final maxDiff = latDiff > lonDiff ? latDiff : lonDiff;

    double zoom = 15.0;
    if (maxDiff > 0.1) {
      zoom = 11.0;
    } else if (maxDiff > 0.05) {
      zoom = 12.0;
    } else if (maxDiff > 0.02) {
      zoom = 13.0;
    } else if (maxDiff > 0.01) {
      zoom = 14.0;
    }

    _mapController.moveCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: Point(latitude: centerLat, longitude: centerLon),
          zoom: zoom,
        ),
      ),
      animation: const MapAnimation(
        type: MapAnimationType.smooth,
        duration: 0.5,
      ),
    );
  }

  double _calculateDistance() {
    if (_currentLocation == null) return 0.0;

    final destination = widget.isPickup
        ? widget.order.pickupLocation
        : widget.order.dropoffLocation;

    // Формула Haversine для расчета расстояния
    const double earthRadius = 6371; // км

    final lat1 = _currentLocation!.latitude * (pi / 180);
    final lat2 = destination.latitude * (pi / 180);
    final dLat = (destination.latitude - _currentLocation!.latitude) * (pi / 180);
    final dLon = (destination.longitude - _currentLocation!.longitude) * (pi / 180);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.isPickup
        ? widget.order.pickupAddress
        : widget.order.dropoffAddress;

    final distance = _calculateDistance();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isPickup ? 'Навигация к забору' : 'Навигация к доставке'),
      ),
      body: FutureBuilder<List<MapObject>>(
        future: _buildMapObjects(),
        builder: (context, snapshot) {
          final mapObjects = snapshot.data ?? [];

          return Stack(
            children: [
              // Карта
              YandexMap(
                onMapCreated: (controller) async {
                  _mapController = controller;
                  setState(() => _isMapReady = true);

                  await Future.delayed(const Duration(milliseconds: 300));
                  _centerOnRoute();
                },
                mapObjects: mapObjects,
                nightModeEnabled: false,
                rotateGesturesEnabled: true,
                scrollGesturesEnabled: true,
                tiltGesturesEnabled: false,
                zoomGesturesEnabled: true,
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
                        color: Colors.black.withValues(alpha: 0.1),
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
                                  '~${(distance * 3).toStringAsFixed(0)} мин',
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
                    _centerOnRoute();
                  },
                  backgroundColor: Colors.white,
                  heroTag: 'refresh_location',
                  child: const Icon(Icons.my_location, color: Colors.blue),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _drivingSession?.cancel();
    super.dispose();
  }
}
