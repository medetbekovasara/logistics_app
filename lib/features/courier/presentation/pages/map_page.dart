import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/pickup_point.dart';
import '../../domain/entities/scan_action.dart';
import '../../domain/entities/courier_status.dart';
import '../../domain/repositories/routing_repo.dart';
import '../providers/order_provider.dart';
import '../providers/courier_status_provider.dart';
import '../providers/pickup_provider.dart';
import 'order_detail_page.dart';
import 'scan_screen.dart';
import 'navigation_page.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/cached_tile_provider.dart';
import '../../../../core/constants/app_config.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

enum _MapLayer { orders, pickups }

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  LatLng? _currentLocation;
  _MapLayer _selectedLayer = _MapLayer.orders;
  bool _pickupsRequested = false;
  bool _wasOnShift = false;
  List<LatLng> _routePoints = [];
  int? _routeEtaMinutes;
  _RouteTarget? _currentRouteTarget;
  Timer? _locationTimer;
  bool _locationUpdateInProgress = false;
  bool _isBuildingRoute = false;
  DateTime? _lastRouteBuildTime;
  final Distance _distance = const Distance();
  List<Order> _lastOrders = const [];
  List<PickupPoint> _lastPickups = const [];
  bool _routeCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final location = await _locationService.getCurrentLocation();

      if (location != null && mounted) {
        setState(() {
          _currentLocation = LatLng(location.latitude, location.longitude);
        });
      } else if (mounted) {
        // Bishkek по умолчанию
        setState(() {
          _currentLocation = const LatLng(42.8746, 74.6074);
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() {
          _currentLocation = const LatLng(42.8746, 74.6074);
        });
      }
    }
  }

  Future<void> _loadPickups({bool force = false}) async {
    if (!mounted) return;
    if (force) {
      _pickupsRequested = false;
    }
    if (_pickupsRequested && !force) return;

    LatLng? target = _currentLocation;
    if (target == null) {
      await _getCurrentLocation();
      if (!mounted) return;
      target = _currentLocation;
    }

    if (target == null) return;

    _pickupsRequested = true;

    await context.read<PickupProvider>().loadPickups(
          latitude: target.latitude,
          longitude: target.longitude,
          radiusKm: AppConfig.pickupSearchRadiusKm,
        );
  }

  void _startLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _updateLocation();
    });
  }

  Future<void> _updateLocation() async {
    if (_locationUpdateInProgress) return;
    _locationUpdateInProgress = true;

    try {
      final location = await _locationService.getCurrentLocation();
      if (!mounted) return;

      if (location != null) {
        final latLng = LatLng(location.latitude, location.longitude);

        final hasSignificantChange = _currentLocation == null ||
            _distance.as(LengthUnit.Meter, latLng, _currentLocation!) > 5;

        if (hasSignificantChange) {
          setState(() {
            _currentLocation = latLng;
          });
          _checkRouteDeviation();
        }
      }
    } finally {
      _locationUpdateInProgress = false;
    }
  }

  void _checkRouteDeviation() {
    if (_routePoints.length < 2 || _currentLocation == null) return;

    final distanceFromRoute =
        _distanceToPolyline(_currentLocation!, _routePoints);

    if (distanceFromRoute > 150) {
      _maybeUpdateRoute(force: true);
    }
  }

  double _distanceToPolyline(LatLng point, List<LatLng> polyline) {
    double minDistance = double.infinity;

    for (var i = 0; i < polyline.length - 1; i++) {
      final start = polyline[i];
      final end = polyline[i + 1];
      final distance = _distanceToSegment(point, start, end);
      if (distance < minDistance) {
        minDistance = distance;
      }
    }

    return minDistance;
  }

  double _distanceToSegment(LatLng p, LatLng v, LatLng w) {
    final l2 = _distance.as(LengthUnit.Meter, v, w);
    if (l2 == 0) {
      return _distance.as(LengthUnit.Meter, p, v);
    }

    final t = _projection(p, v, w);
    final projection = LatLng(
      v.latitude + t * (w.latitude - v.latitude),
      v.longitude + t * (w.longitude - v.longitude),
    );

    return _distance.as(LengthUnit.Meter, p, projection);
  }

  double _projection(LatLng p, LatLng v, LatLng w) {
    final latDiff = w.latitude - v.latitude;
    final lngDiff = w.longitude - v.longitude;
    final dot = (p.latitude - v.latitude) * latDiff +
        (p.longitude - v.longitude) * lngDiff;
    final lenSq = latDiff * latDiff + lngDiff * lngDiff;
    if (lenSq == 0) return 0;
    return (dot / lenSq).clamp(0.0, 1.0);
  }

  void _scheduleRouteCheck() {
    if (_routeCheckScheduled) return;
    _routeCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeUpdateRoute();
    });
  }

  Future<void> _maybeUpdateRoute({bool force = false}) async {
    _routeCheckScheduled = false;

    if (!mounted || _currentLocation == null) return;
    if (_isBuildingRoute) {
      if (force) {
        _scheduleRouteCheck();
      }
      return;
    }

    final targets = _collectTargets(_lastOrders, _lastPickups);

    if (targets.isEmpty) {
      if (_routePoints.isNotEmpty || _routeEtaMinutes != null) {
        _clearRoute();
      }
      return;
    }

    final best = targets.first;
    double currentDistance = double.infinity;

    if (_currentRouteTarget != null) {
      final existing = _findTargetById(targets, _currentRouteTarget!.id);
      if (existing != null) {
        _currentRouteTarget = existing;
        currentDistance = existing.distanceMeters;
      } else {
        _currentRouteTarget = null;
      }
    }

    bool shouldRebuild = force || _routePoints.isEmpty || _routeEtaMinutes == null;

    if (_currentRouteTarget == null || best.id != _currentRouteTarget!.id) {
      shouldRebuild = true;
    } else if (best.distanceMeters + 30 < currentDistance) {
      shouldRebuild = true;
    }

    if (!shouldRebuild && _lastRouteBuildTime != null) {
      if (DateTime.now().difference(_lastRouteBuildTime!) >
          const Duration(minutes: 1)) {
        shouldRebuild = true;
      }
    }

    if (!shouldRebuild) return;

    await _buildRoute(best, targets);
  }

  List<_RouteTarget> _collectTargets(
    List<Order> orders,
    List<PickupPoint> pickups,
  ) {
    final current = _currentLocation;
    if (current == null) return const [];

    final targets = <_RouteTarget>[];

    for (final order in orders) {
      final nextPoint = _nextPointForOrder(order);
      if (nextPoint == null) continue;

      final distanceMeters =
          _distance.as(LengthUnit.Meter, current, nextPoint);
      final type = _requiresPickup(order)
          ? _RouteTargetType.orderPickup
          : _RouteTargetType.orderDropoff;

      targets.add(
        _RouteTarget(
          id: 'order-${order.id}-${type.name}',
          point: nextPoint,
          distanceMeters: distanceMeters,
          type: type,
          order: order,
          pickupPoint: null,
        ),
      );
    }

    for (final pickup in pickups) {
      final point = LatLng(
        pickup.location.latitude,
        pickup.location.longitude,
      );

      final distanceMeters = _distance.as(LengthUnit.Meter, current, point);

      targets.add(
        _RouteTarget(
          id: 'pickup-${pickup.id}',
          point: point,
          distanceMeters: distanceMeters,
          type: _RouteTargetType.pickupPoint,
          order: null,
          pickupPoint: pickup,
        ),
      );
    }

    targets.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return targets;
  }

  _RouteTarget? _findTargetById(List<_RouteTarget> targets, String id) {
    for (final target in targets) {
      if (target.id == id) return target;
    }
    return null;
  }

  Future<void> _buildRoute(
    _RouteTarget best,
    List<_RouteTarget> targets,
  ) async {
    if (_currentLocation == null) return;
    if (_isBuildingRoute) return;

    _isBuildingRoute = true;

    try {
      final routingRepo = context.read<RoutingRepo>();
      final waypoints = [
        _currentLocation!,
        ...targets.take(5).map((t) => t.point),
      ];

      final info = await routingRepo.buildRoute(waypoints);

      if (!mounted) return;

      if (info == null) {
        _clearRoute();
        return;
      }

      setState(() {
        _routePoints = info.points;
        _routeEtaMinutes = info.etaMinutes;
        _currentRouteTarget = best;
        _lastRouteBuildTime = DateTime.now();
      });
    } finally {
      _isBuildingRoute = false;
    }
  }

  LatLng? _nextPointForOrder(Order order) {
    switch (order.status) {
      case OrderStatus.assigned:
      case OrderStatus.onWayToPickup:
        return LatLng(
          order.pickupLocation.latitude,
          order.pickupLocation.longitude,
        );
      case OrderStatus.pickedUp:
      case OrderStatus.onWayToDropoff:
        return LatLng(
          order.dropoffLocation.latitude,
          order.dropoffLocation.longitude,
        );
      case OrderStatus.delivered:
      case OrderStatus.failed:
        return null;
    }
  }

  bool _requiresPickup(Order order) {
    return order.status == OrderStatus.assigned ||
        order.status == OrderStatus.onWayToPickup;
  }

  void _clearRoute() {
    if (_routePoints.isEmpty && _routeEtaMinutes == null) return;
    setState(() {
      _routePoints = [];
      _routeEtaMinutes = null;
      _currentRouteTarget = null;
    });
  }

  // Центрировать карту на текущей позиции пользователя
  void _centerOnUserLocation() {
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 15.0);
    }
  }

  void _onLayerSelected(_MapLayer layer) {
    if (_selectedLayer == layer) return;
    setState(() {
      _selectedLayer = layer;
      if (layer == _MapLayer.pickups) {
        _pickupsRequested = false;
      }
    });

    if (layer == _MapLayer.pickups) {
      _loadPickups();
    }
  }

  void _showPickupInfo(Order order) {
    final bool canViewDetails = order.status != OrderStatus.assigned;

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
            if (!canViewDetails) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.qr_code_scanner, color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Отсканируйте QR-код заказа для просмотра деталей',
                        style: TextStyle(
                          color: Colors.orange[900],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          if (canViewDetails)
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
            )
          else
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ScanScreen(action: ScanAction.pickUp),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('Сканировать QR'),
            ),
        ],
      ),
    );
  }

  void _showDeliveryInfo(Order order) {
    final bool canViewDetails = order.status != OrderStatus.assigned;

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
            if (!canViewDetails) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.qr_code_scanner, color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Отсканируйте QR-код заказа для просмотра деталей',
                        style: TextStyle(
                          color: Colors.orange[900],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          if (canViewDetails)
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
            )
          else
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ScanScreen(action: ScanAction.pickUp),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('Сканировать QR'),
            ),
        ],
      ),
    );
  }

  void _showPickupDetails(PickupPoint pickup) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Точка забора',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  pickup.address,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (pickup.code.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Код: ${pickup.code}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
                if (pickup.distanceKm != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '≈ ${pickup.distanceKm!.toStringAsFixed(1)} км от вас',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _startPickupFlow(pickup);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Забрать',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Закрыть'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _startPickupFlow(PickupPoint pickup) async {
    final order = await Navigator.of(context).push<Order?>(
      MaterialPageRoute(
        builder: (context) => const ScanScreen(action: ScanAction.pickUp),
      ),
    );

    if (!mounted || order == null) {
      return;
    }

    final pickupProvider = context.read<PickupProvider>();

    if (order.id == pickup.orderId) {
      pickupProvider.removeByOrderId(order.id);
    } else {
      pickupProvider.removeById(pickup.id);
    }

    unawaited(_loadPickups(force: true));

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NavigationPage(
          order: order,
          isPickup: false,
        ),
      ),
    );
  }

  Marker _buildCourierMarker() {
    final location = _currentLocation;
    if (location == null) {
      throw StateError('Courier location is not available');
    }

    return Marker(
      point: location,
      width: 24,
      height: 24,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1976D2),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }

  Iterable<Marker> _buildOrderMarkers(List<Order> orders) sync* {
    for (final order in orders) {
      yield Marker(
        point: LatLng(
          order.pickupLocation.latitude,
          order.pickupLocation.longitude,
        ),
        width: 24,
        height: 24,
        child: GestureDetector(
          onTap: () => _showPickupInfo(order),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFF6F00),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      );

      yield Marker(
        point: LatLng(
          order.dropoffLocation.latitude,
          order.dropoffLocation.longitude,
        ),
        width: 24,
        height: 24,
        child: GestureDetector(
          onTap: () => _showDeliveryInfo(order),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF388E3C),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  Iterable<Marker> _buildPickupMarkers(List<PickupPoint> pickups) sync* {
    for (final pickup in pickups) {
      yield Marker(
        point: LatLng(
          pickup.location.latitude,
          pickup.location.longitude,
        ),
        width: 28,
        height: 28,
        child: GestureDetector(
          onTap: () => _showPickupDetails(pickup),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.inventory_2,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildLayerSwitcher(bool isOnShift) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChoiceChip(
            label: const Text('Доставка'),
            selected: _selectedLayer == _MapLayer.orders,
            onSelected: (selected) {
              if (selected) _onLayerSelected(_MapLayer.orders);
            },
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Заборы'),
            selected: _selectedLayer == _MapLayer.pickups,
            onSelected: isOnShift
                ? (selected) {
                    if (selected) _onLayerSelected(_MapLayer.pickups);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildPickupStatus(PickupProvider provider) {
    String? message;
    Widget? trailing;

    if (provider.isLoading) {
      message = 'Загружаем точки забора...';
      trailing = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (provider.error != null) {
      message = provider.error;
      trailing = IconButton(
        icon: const Icon(Icons.refresh),
        onPressed: () => _loadPickups(force: true),
      );
    } else if (provider.pickups.isEmpty) {
      message = 'Рядом нет доступных точек забора.';
      trailing = IconButton(
        icon: const Icon(Icons.refresh),
        onPressed: () => _loadPickups(force: true),
      );
    }

    if (message == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildRouteInfoBadge() {
    final eta = _routeEtaMinutes;
    final target = _currentRouteTarget;
    if (eta == null || target == null) {
      return const SizedBox.shrink();
    }

    String targetLabel;
    switch (target.type) {
      case _RouteTargetType.orderPickup:
        targetLabel = 'Следующая точка: пикап';
        break;
      case _RouteTargetType.orderDropoff:
        targetLabel = 'Следующая точка: доставка';
        break;
      case _RouteTargetType.pickupPoint:
        targetLabel = 'Следующая точка: свободный забор';
        break;
    }

    String? address;
    switch (target.type) {
      case _RouteTargetType.orderPickup:
        address = target.order?.pickupAddress;
        break;
      case _RouteTargetType.orderDropoff:
        address = target.order?.dropoffAddress;
        break;
      case _RouteTargetType.pickupPoint:
        address = target.pickupPoint?.address;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer, size: 18, color: Color(0xFF2563EB)),
              const SizedBox(width: 6),
              Text(
                'ETA ≈ $eta мин',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            targetLabel,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (address != null)
            Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleShift(CourierStatusProvider provider) async {
    if (provider.isOnShift) {
      try {
        await provider.endShift();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Смена завершена'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              icon: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 48,
              ),
              title: const Text(
                'Невозможно закончить смену',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: const Text(
                'У вас есть активные заказы.\nЗавершите все заказы перед окончанием смены.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Понятно',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          );
        }
      }
    } else {
      await provider.startShift();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;
    final screenWidth = screenSize.width;

    // Пропорциональные отступы на основе размера экрана
    final horizontalPadding = screenWidth * 0.04; // 4% от ширины
    final verticalPadding = screenHeight * 0.02; // 2% от высоты
    final bottomButtonHeight = screenHeight * 0.08; // 8% от высоты для кнопки
    final statusCardTop = screenHeight * 0.06; // 6% от высоты

    return Consumer3<CourierStatusProvider, OrderProvider, PickupProvider>(
      builder: (context, statusProvider, orderProvider, pickupProvider, child) {
        final courierStatus = statusProvider.courierStatus;

        if (courierStatus == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final isOnShift = courierStatus.shiftStatus == ShiftStatus.online;
        final activeOrders = orderProvider.activeOrders;
        final pickupPoints = pickupProvider.pickups;

        _lastOrders = activeOrders;
        _lastPickups = pickupPoints;

        if (_wasOnShift != isOnShift) {
          if (!isOnShift) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              pickupProvider.clear();
              if (_selectedLayer == _MapLayer.pickups) {
                setState(() {
                  _selectedLayer = _MapLayer.orders;
                });
              }
            });
          } else {
            _pickupsRequested = false;
          }
          _wasOnShift = isOnShift;
        }

        if (isOnShift && (activeOrders.isNotEmpty || pickupPoints.isNotEmpty)) {
          _scheduleRouteCheck();
        } else if (!isOnShift &&
            (_routePoints.isNotEmpty || _routeEtaMinutes != null)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _clearRoute();
          });
        }

        final showPickupLayer = isOnShift && _selectedLayer == _MapLayer.pickups;

        if (showPickupLayer && !_pickupsRequested && !pickupProvider.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _loadPickups();
          });
        }

        final markers = <Marker>[];

        if (_currentLocation != null) {
          markers.add(_buildCourierMarker());
        }

        if (isOnShift && _selectedLayer == _MapLayer.orders) {
          markers.addAll(_buildOrderMarkers(activeOrders));
        }

        if (showPickupLayer) {
          markers.addAll(_buildPickupMarkers(pickupPoints));
        }

        return Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation ?? const LatLng(42.8746, 74.6074),
                initialZoom: 14.0,
                minZoom: 5.0,
                maxZoom: 18.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://a.basemaps.cartocdn.com/light_all/{z}/{x}/{y}@2x.png',
                  userAgentPackageName: 'com.example.logistics_courier',
                  maxZoom: 20,
                  minZoom: 8,
                  tileSize: 512,
                  retinaMode: true,
                  keepBuffer: 3,
                  panBuffer: 2,
                  evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  tileProvider: CachedTileProvider(),
                ),
                if (_routePoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 5,
                        color: const Color(0xFF2563EB).withValues(alpha: 0.8),
                      ),
                    ],
                  ),
                if (markers.isNotEmpty)
                  MarkerLayer(
                    markers: markers,
                  ),
              ],
            ),
            // Кнопка центрирования карты
            Positioned(
              top: verticalPadding,
              right: horizontalPadding,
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
            // Переключатель слоев (Доставка/Заборы) - слева вверху
            Positioned(
              top: verticalPadding,
              left: horizontalPadding,
              child: _buildLayerSwitcher(isOnShift),
            ),
            // Информация о маршруте (слева, под переключателем)
            if (isOnShift)
              Positioned(
                top: statusCardTop + verticalPadding,
                left: horizontalPadding,
                right: screenWidth * 0.35, // 35% от ширины справа зарезервировано
                child: _buildRouteInfoBadge(),
              ),
            // Главная кнопка смены (внизу)
            Positioned(
              bottom: verticalPadding,
              left: horizontalPadding,
              right: horizontalPadding,
              child: ElevatedButton(
                onPressed: () => _toggleShift(statusProvider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isOnShift ? Colors.red : Colors.green,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: bottomButtonHeight * 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isOnShift ? Icons.stop : Icons.play_arrow,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isOnShift ? 'Закончить смену' : 'Начать смену',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Статус точек забора
            if (showPickupLayer)
              Positioned(
                bottom: bottomButtonHeight + verticalPadding * 3,
                left: horizontalPadding,
                right: horizontalPadding,
                child: _buildPickupStatus(pickupProvider),
              ),
          ],
        );
      },
    );
  }
}

enum _RouteTargetType { orderPickup, orderDropoff, pickupPoint }

class _RouteTarget {
  final String id;
  final LatLng point;
  final double distanceMeters;
  final _RouteTargetType type;
  final Order? order;
  final PickupPoint? pickupPoint;

  const _RouteTarget({
    required this.id,
    required this.point,
    required this.distanceMeters,
    required this.type,
    required this.order,
    required this.pickupPoint,
  });
}
