import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yandex_mapkit/yandex_mapkit.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import '../../domain/entities/order.dart';
import '../../domain/entities/courier_status.dart';
import '../providers/order_provider.dart';
import '../providers/courier_status_provider.dart';
import 'order_detail_page.dart';
import '../../../../shared/services/location_service.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late YandexMapController _mapController;
  final LocationService _locationService = LocationService();
  Point? _currentLocation;
  bool _isMapReady = false;

  // Создание иконки-круга фиксированного размера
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

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {

    try {
      final location = await _locationService.getCurrentLocation();

      if (location != null && mounted) {
        setState(() {
          _currentLocation = Point(
            latitude: location.latitude,
            longitude: location.longitude,
          );
        });

        // Если карта готова, переместим камеру
        if (_isMapReady) {
          _mapController.moveCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(
                target: _currentLocation!,
                zoom: 14.0,
              ),
            ),
          );
        }
      } else if (mounted) {
        // Bishkek по умолчанию
        setState(() {
          _currentLocation = const Point(
            latitude: 42.8746,
            longitude: 74.6074,
          );
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() {
          _currentLocation = const Point(
            latitude: 42.8746,
            longitude: 74.6074,
          );
        });
      }
    }
  }

  // Центрировать карту на текущей позиции пользователя
  void _centerOnUserLocation() {
    if (_currentLocation != null && _isMapReady) {
      _mapController.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _currentLocation!,
            zoom: 15.0,
          ),
        ),
        animation: const MapAnimation(
          type: MapAnimationType.smooth,
          duration: 0.5,
        ),
      );
    }
  }

  Future<List<MapObject>> _buildPlacemarks(
    List<Order> orders,
    CourierStatus courierStatus,
  ) async {
    final mapObjects = <MapObject>[];

    debugPrint('MapPage: Building placemarks - shift status: ${courierStatus.shiftStatus}, orders count: ${orders.length}');

    // Если смена не начата, не показываем метки
    if (courierStatus.shiftStatus != ShiftStatus.online) {
      debugPrint('MapPage: Shift is offline, not showing markers');
      return mapObjects;
    }

    debugPrint('MapPage: Shift is online, building ${orders.length} order markers');

    // Метка курьера (темно-синий круг)
    if (_currentLocation != null) {
      final courierIcon = await _createCircleIcon(const Color(0xFF0D47A1)); // Темно-синий
      mapObjects.add(
        PlacemarkMapObject(
          mapId: const MapObjectId('courier'),
          point: _currentLocation!,
          icon: PlacemarkIcon.single(
            PlacemarkIconStyle(
              image: BitmapDescriptor.fromBytes(courierIcon),
              scale: 1.0,
            ),
          ),
        ),
      );
    }

    // Метки заказов
    for (final order in orders) {
      debugPrint('MapPage: Order ${order.id} pickup coords: lat=${order.pickupLocation.latitude}, lon=${order.pickupLocation.longitude}');
      debugPrint('MapPage: Order ${order.id} dropoff coords: lat=${order.dropoffLocation.latitude}, lon=${order.dropoffLocation.longitude}');

      // Метка получения (оранжевый круг)
      final pickupIcon = await _createCircleIcon(const Color(0xFFFF6F00)); // Оранжевый
      mapObjects.add(
        PlacemarkMapObject(
          mapId: MapObjectId('pickup_${order.id}'),
          point: Point(
            latitude: order.pickupLocation.latitude,
            longitude: order.pickupLocation.longitude,
          ),
          icon: PlacemarkIcon.single(
            PlacemarkIconStyle(
              image: BitmapDescriptor.fromBytes(pickupIcon),
              scale: 1.0,
            ),
          ),
          onTap: (mapObject, point) {
            _showPickupInfo(order);
          },
        ),
      );

      // Метка доставки (зеленый круг)
      final deliveryIcon = await _createCircleIcon(const Color(0xFF2E7D32)); // Зеленый
      mapObjects.add(
        PlacemarkMapObject(
          mapId: MapObjectId('delivery_${order.id}'),
          point: Point(
            latitude: order.dropoffLocation.latitude,
            longitude: order.dropoffLocation.longitude,
          ),
          icon: PlacemarkIcon.single(
            PlacemarkIconStyle(
              image: BitmapDescriptor.fromBytes(deliveryIcon),
              scale: 1.0,
            ),
          ),
          onTap: (mapObject, point) {
            _showDeliveryInfo(order);
          },
        ),
      );
    }

    debugPrint('MapPage: Created ${mapObjects.length} map objects');
    return mapObjects;
  }

  void _showPickupInfo(Order order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Color(0xFFFF6F00),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text('Точка забора'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.pickupAddress,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(
              'Заказ #${order.id}',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => OrderDetailPage(order: order),
                ),
              );
            },
            child: const Text('Подробнее'),
          ),
        ],
      ),
    );
  }

  void _showDeliveryInfo(Order order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Color(0xFF2E7D32),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text('Точка доставки'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.dropoffAddress,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(
              'Контакт: ${order.dropoffContact}',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            if (order.dropoffNotes.isNotEmpty)
              Text(
                'Примечание: ${order.dropoffNotes}',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => OrderDetailPage(order: order),
                ),
              );
            },
            child: const Text('Подробнее'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleShift(CourierStatusProvider provider) async {
    if (provider.isOnShift) {
      await provider.endShift();
    } else {
      await provider.startShift();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CourierStatusProvider, OrderProvider>(
      builder: (context, statusProvider, orderProvider, child) {
        final courierStatus = statusProvider.courierStatus;

        if (courierStatus == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final activeOrders = orderProvider.activeOrders;

        return FutureBuilder<List<MapObject>>(
          future: _buildPlacemarks(activeOrders, courierStatus),
          builder: (context, snapshot) {
            final mapObjects = snapshot.data ?? [];

            return Stack(
              children: [
                // Яндекс Карта
                YandexMap(
                  onMapCreated: (controller) async {
                    _mapController = controller;
                    setState(() => _isMapReady = true);

                    // Небольшая задержка для инициализации карты
                    await Future.delayed(const Duration(milliseconds: 300));

                    // Переместим камеру на текущую локацию или на Бишкек по умолчанию
                    final targetLocation = _currentLocation ?? const Point(
                      latitude: 42.8746,
                      longitude: 74.6074,
                    );

                    _mapController.moveCamera(
                      CameraUpdate.newCameraPosition(
                        CameraPosition(
                          target: targetLocation,
                          zoom: 14.0,
                        ),
                      ),
                      animation: const MapAnimation(
                        type: MapAnimationType.smooth,
                        duration: 0.5,
                      ),
                    );
                  },
                  mapObjects: mapObjects,
                  nightModeEnabled: false,
                  rotateGesturesEnabled: true,
                  scrollGesturesEnabled: true,
                  tiltGesturesEnabled: true,
                  zoomGesturesEnabled: true,
                ),

            // Кнопка центрирования на текущей позиции
            Positioned(
              top: 16,
              right: 16,
              child: FloatingActionButton.small(
                onPressed: _currentLocation != null ? _centerOnUserLocation : null,
                backgroundColor: Colors.white,
                heroTag: 'center_location',
                child: Icon(
                  Icons.navigation,
                  color: _currentLocation != null ? Colors.blue : Colors.grey,
                ),
              ),
            ),

            // Кнопка начала/окончания смены
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: ElevatedButton(
                onPressed: () => _toggleShift(statusProvider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: courierStatus.shiftStatus == ShiftStatus.online
                      ? Colors.red
                      : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      courierStatus.shiftStatus == ShiftStatus.online
                          ? Icons.stop
                          : Icons.play_arrow,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      courierStatus.shiftStatus == ShiftStatus.online
                          ? 'Закончить смену'
                          : 'Начать смену',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Информация о смене
            if (courierStatus.shiftStatus == ShiftStatus.online)
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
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
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'В смене',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${courierStatus.todayDelivered} / ${courierStatus.todayTotal} заказов',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
