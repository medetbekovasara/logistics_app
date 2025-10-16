import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/location.dart';
import '../../../../shared/services/api_service.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/storage_service.dart';
import '../../../../shared/services/database_helper.dart';
import '../../data/models/work_plan_model.dart';
import '../../domain/entities/scan_action.dart';
import '../../../../core/constants/api_constants.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocationService _locationService;
  final StorageService _storageService;
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final StreamController<List<Order>> _ordersController =
      StreamController<List<Order>>.broadcast();

  List<Order> _orders = [];
  bool _isLoading = false;
  String? _error;
  final List<String> _processedOrderIds = []; // Для отслеживания уже показанных уведомлений
  CourierWorkPlan? _workPlan;
  final Map<String, Set<ScanAction>> _validatedScans = {};

  // Callback для показа уведомлений о новых заказах
  Function(Order)? onNewOrderAssigned;

  OrderProvider({
    required ApiService apiService,
    required LocationService locationService,
    required StorageService storageService,
  })  : _apiService = apiService,
        _locationService = locationService,
        _storageService = storageService {
    _emitOrders();
  }

  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;
  CourierWorkPlan? get workPlan => _workPlan;

  List<Order> get activeOrders => _orders.where((order) {
        return order.status != OrderStatus.delivered &&
            order.status != OrderStatus.failed;
      }).toList();
  Stream<List<Order>> get ordersStream => _ordersController.stream;

  bool hasValidScan(String orderId, ScanAction action) {
    final actions = _validatedScans[orderId];
    return actions != null && actions.contains(action);
  }

  void _setScanValidated(String orderId, ScanAction action) {
    final actions = _validatedScans.putIfAbsent(orderId, () => <ScanAction>{});
    actions.add(action);
  }

  void _removeScanValidation(String orderId, [ScanAction? action]) {
    if (!_validatedScans.containsKey(orderId)) return;
    if (action == null) {
      _validatedScans.remove(orderId);
      return;
    }
    final actions = _validatedScans[orderId];
    actions?.remove(action);
    if (actions == null || actions.isEmpty) {
      _validatedScans.remove(orderId);
    }
  }

  /// Очистить данные при выходе
  void clear() {
    _orders = [];
    _isLoading = false;
    _error = null;
    _validatedScans.clear();
    _emitOrders();
    notifyListeners();
  }

  /// Загрузить заказы курьера
  Future<void> loadOrders(String courierId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Получаем заказы с API сервера только для текущего курьера
      final response = await _apiService.get('/orders?courier_id=$courierId');

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List;

        // Конвертируем в Order объекты
        _orders = data
            .whereType<Map<String, dynamic>>()
            .map(_mapOrderFromJson)
            .toList();

        debugPrint('Loaded ${_orders.length} orders from API');

        // Загружаем план работы курьера
        await loadWorkPlan(courierId);
      }
    } catch (e) {
      _error = 'Ошибка загрузки заказов: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      _emitOrders();
      notifyListeners();
    }
  }

  /// Загрузить план работы курьера
  Future<void> loadWorkPlan(String courierId) async {
    try {
      final response = await _apiService.get('/couriers/$courierId/work-plan/');

      if (response.statusCode == 200) {
        _workPlan = CourierWorkPlan.fromJson(response.data as Map<String, dynamic>);
        debugPrint('Loaded work plan with ${_workPlan?.totalStops ?? 0} stops');
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to load work plan: $e');
      // Не показываем ошибку пользователю, просто логируем
    }
  }

  /// Обновить план работы (после принятия заказа)
  Future<void> refreshWorkPlan(String courierId) async {
    try {
      final response = await _apiService.post(
        '/couriers/$courierId/work-plan/regenerate/',
        data: {},
      );

      if (response.statusCode == 200) {
        _workPlan = CourierWorkPlan.fromJson(response.data as Map<String, dynamic>);
        debugPrint('Refreshed work plan with ${_workPlan?.totalStops ?? 0} stops');
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to refresh work plan: $e');
    }
  }

  Location _parseLocation(dynamic json) {
    if (json == null) {
      return Location(
        latitude: 0,
        longitude: 0,
        timestamp: DateTime.now(),
      );
    }
    final latitude = (json['latitude'] as num?)?.toDouble() ?? 0;
    final longitude = (json['longitude'] as num?)?.toDouble() ?? 0;
    final accuracy = (json['accuracy'] as num?)?.toDouble();
    final timestampRaw = json['timestamp'] ?? DateTime.now().toIso8601String();

    return Location(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      timestamp: DateTime.parse(timestampRaw.toString()),
    );
  }

  OrderStatus _parseOrderStatus(String status) {
    switch (status) {
      case 'pending':
      case 'accepted':
      case 'assigned_to_courier':
      case 'created':
      case 'at_warehouse':
      case 'sorted':
        return OrderStatus.assigned;
      case 'with_courier':
      case 'picked_up':
        return OrderStatus.pickedUp;
      case 'in_delivery':
      case 'in_transit':
        return OrderStatus.onWayToDropoff;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
      case 'failed':
        return OrderStatus.failed;
      default:
        debugPrint('Unknown order status: $status, defaulting to assigned');
        return OrderStatus.assigned;
    }
  }

  Order _mapOrderFromJson(Map<String, dynamic> json) {
    final pickupLocationJson = json['pickupLocation'] ?? json['pickup_location'];
    final dropoffLocationJson = json['dropoffLocation'] ?? json['dropoff_location'];
    final createdAtRaw = json['createdAt'] ?? json['created_at'] ?? DateTime.now().toIso8601String();
    final updatedAtRaw = json['updatedAt'] ?? json['updated_at'] ?? createdAtRaw;

    return Order(
      id: json['id'].toString(),
      courierId: (json['courierId'] ?? json['courier_id'] ?? '').toString(),
      status: _parseOrderStatus((json['status'] ?? 'assigned').toString()),
      pickupAddress: (json['pickupAddress'] ?? json['pickup_address'] ?? '') as String,
      pickupLocation: _parseLocation(pickupLocationJson),
      pickupContact: (json['pickupContact'] ?? json['pickup_contact'] ?? json['recipientPhone'] ?? '') as String,
      pickupNotes: (json['pickupNotes'] ?? json['pickup_notes'] ?? json['notes'] ?? '') as String,
      pickupWindowStart: DateTime.parse(
        (json['pickupWindowStart'] ?? json['pickup_window_start'] ?? createdAtRaw).toString(),
      ),
      pickupWindowEnd: DateTime.parse(
        (json['pickupWindowEnd'] ?? json['pickup_window_end'] ?? createdAtRaw).toString(),
      ),
      dropoffAddress: (json['dropoffAddress'] ?? json['dropoff_address'] ?? '') as String,
      dropoffLocation: _parseLocation(dropoffLocationJson),
      dropoffContact: (json['dropoffContact'] ?? json['dropoff_contact'] ?? json['recipientPhone'] ?? '') as String,
      dropoffNotes: (json['dropoffNotes'] ?? json['dropoff_notes'] ?? json['notes'] ?? '') as String,
      dropoffWindowStart: DateTime.parse(
        (json['dropoffWindowStart'] ?? json['dropoff_window_start'] ?? createdAtRaw).toString(),
      ),
      dropoffWindowEnd: DateTime.parse(
        (json['dropoffWindowEnd'] ?? json['dropoff_window_end'] ?? createdAtRaw).toString(),
      ),
      pickupPhotoUrl: json['pickupPhotoUrl'] as String?,
      pickupBarcode: json['barcode'] as String?,
      deliveryPhotoUrl: json['deliveryPhotoUrl'] as String?,
      createdAt: DateTime.parse(createdAtRaw.toString()),
      updatedAt: DateTime.parse(updatedAtRaw.toString()),
      isSynced: (json['isSynced'] ?? json['is_synced'] ?? true) as bool,
    );
  }

  void _upsertOrder(Order order) {
    final index = _orders.indexWhere((o) => o.id == order.id);
    if (index == -1) {
      _orders.add(order);
    } else {
      _orders[index] = order;
    }
  }

  Future<Order?> verifyScan(String code, ScanAction action) async {
    try {
      final response = await _apiService.post(
        ApiConstants.scanOrder,
        data: {
          'code': code,
          'action': action.apiValue,
        },
      );

      if (response.statusCode == 200) {
        final body = response.data;
        Map<String, dynamic>? orderJson;

        if (body is Map<String, dynamic>) {
          if (body['success'] == false) {
            return null;
          }
          if (body['order'] is Map<String, dynamic>) {
            orderJson = body['order'] as Map<String, dynamic>;
          } else {
            orderJson = body;
          }
        }

        if (orderJson != null) {
          final order = _mapOrderFromJson(orderJson);
          _upsertOrder(order);
          _setScanValidated(order.id, action);
          _emitOrders();
          notifyListeners();
          return order;
        }
      }
    } catch (e) {
      debugPrint('Error verifying scan: $e');
    }
    return null;
  }

  /// Активация заказа через QR-код (для перевода из assigned_to_courier в with_courier)
  Future<Order?> activateOrderByQR(String trackingNumber) async {
    try {
      final courierId = await _storageService.getCourierId();
      final response = await _apiService.post(
        '/orders/find_by_qr/',
        data: {
          'tracking_number': trackingNumber,
          'courier_id': courierId,
        },
      );

      if (response.statusCode == 200) {
        final orderJson = response.data as Map<String, dynamic>;
        final order = _mapOrderFromJson(orderJson);
        _upsertOrder(order);
        _emitOrders();
        notifyListeners();
        return order;
      }
    } catch (e) {
      debugPrint('Error activating order by QR: $e');
      _error = 'Ошибка активации заказа';
      notifyListeners();
      rethrow; // Пробрасываем ошибку для отображения в UI
    }
    return null;
  }

  /// Обработка нажатия кнопки "Забрал"
  Future<bool> markAsPickedUp({
    required String orderId,
    String? photoUrl,
    String? barcode,
  }) async {
    if (!hasValidScan(orderId, ScanAction.pickUp)) {
      _error = 'Требуется сканирование заказа перед подтверждением забора';
      notifyListeners();
      return false;
    }

    try {
      final location = await _locationService.getCurrentLocation();
      if (location == null) {
        _error = 'Не удалось получить геолокацию';
        notifyListeners();
        return false;
      }

      final orderIndex = _orders.indexWhere((o) => o.id == orderId);
      if (orderIndex == -1) return false;

      final order = _orders[orderIndex];

      // Проверка радиуса
      final isInRadius = _locationService.isWithinRadius(
        currentLocation: location,
        targetLocation: order.pickupLocation,
        radiusMeters: 150,
      );

      if (!isInRadius) {
        _error = 'Вы находитесь слишком далеко от точки пикапа';
        notifyListeners();
        return false;
      }

      final event = {
        'orderId': orderId,
        'type': 'pickup',
        'timestamp': DateTime.now().toIso8601String(),
        'location': location.toJson(),
        'photoUrl': photoUrl,
        'barcode': barcode,
      };

      // Сохранить событие для оффлайн синхронизации
      await _storageService.savePendingEvent(event);

      // Обновить локальный заказ
      final updatedOrder = order.copyWith(
        status: OrderStatus.pickedUp,
        pickedUpAt: DateTime.now(),
        pickedUpLocation: location,
        pickupPhotoUrl: photoUrl,
        pickupBarcode: barcode,
        isSynced: false,
      );

      _orders[orderIndex] = updatedOrder;
      _emitOrders();

      // Сохранить в БД
      await _databaseHelper.updateOrder(updatedOrder);

      notifyListeners();

      // Попытаться синхронизировать
      _syncPendingEvents();

      _removeScanValidation(orderId, ScanAction.pickUp);
      return true;
    } catch (e) {
      _error = 'Ошибка при подтверждении забора: $e';
      notifyListeners();
      return false;
    }
  }

  /// Обработка нажатия кнопки "Доставил"
  Future<bool> markAsDelivered({
    required String orderId,
    String? photoUrl,
    String? signature,
    String? pin,
  }) async {
    if (!hasValidScan(orderId, ScanAction.deliver)) {
      _error = 'Требуется сканирование заказа перед доставкой';
      notifyListeners();
      return false;
    }

    try {
      final location = await _locationService.getCurrentLocation();
      if (location == null) {
        _error = 'Не удалось получить геолокацию';
        notifyListeners();
        return false;
      }

      final orderIndex = _orders.indexWhere((o) => o.id == orderId);
      if (orderIndex == -1) return false;

      final order = _orders[orderIndex];

      // Проверка радиуса
      final isInRadius = _locationService.isWithinRadius(
        currentLocation: location,
        targetLocation: order.dropoffLocation,
        radiusMeters: 150,
      );

      if (!isInRadius) {
        _error = 'Вы находитесь слишком далеко от точки доставки';
        notifyListeners();
        return false;
      }

      // Проверка наличия фото (если требуется по политике)
      if (photoUrl == null) {
        _error = 'Требуется фото доставки';
        notifyListeners();
        return false;
      }

      final event = {
        'orderId': orderId,
        'type': 'delivery',
        'timestamp': DateTime.now().toIso8601String(),
        'location': location.toJson(),
        'photoUrl': photoUrl,
        'signature': signature,
        'pin': pin,
      };

      // Сохранить событие для оффлайн синхронизации
      await _storageService.savePendingEvent(event);

      // Обновить локальный заказ
      final updatedOrder = order.copyWith(
        status: OrderStatus.delivered,
        deliveredAt: DateTime.now(),
        deliveredLocation: location,
        deliveryPhotoUrl: photoUrl,
        deliverySignature: signature,
        deliveryPin: pin,
        isSynced: false,
      );

      _orders[orderIndex] = updatedOrder;
      _emitOrders();

      // Сохранить в БД
      await _databaseHelper.updateOrder(updatedOrder);

      notifyListeners();

      // Попытаться синхронизировать
      _syncPendingEvents();

      _removeScanValidation(orderId);
      return true;
    } catch (e) {
      _error = 'Ошибка при подтверждении доставки: $e';
      notifyListeners();
      return false;
    }
  }

  /// Отметить заказ как неуспешный
  Future<bool> markAsFailed({
    required String orderId,
    required String courierId,
    required String reason,
    String? comment,
    String? photoUrl,
  }) async {
    try {
      final orderIndex = _orders.indexWhere((o) => o.id == orderId);
      if (orderIndex == -1) return false;

      final order = _orders[orderIndex];

      // Отправляем на сервер
      final response = await _apiService.post(
        '/orders/$orderId/fail/',
        data: {
          'courier_id': courierId,
          'reason': reason,
          'comment': comment,
          'photo_url': photoUrl,
        },
      );

      if (response.statusCode == 200) {
        final updatedOrder = order.copyWith(
          status: OrderStatus.failed,
          failureReason: reason,
          failureComment: comment,
          failurePhotoUrl: photoUrl,
          isSynced: true,
        );

        _orders[orderIndex] = updatedOrder;
        _emitOrders();

        // Сохранить в БД
        await _databaseHelper.updateOrder(updatedOrder);

        notifyListeners();

        return true;
      }

      return false;
    } catch (e) {
      _error = 'Ошибка при отметке неуспешной доставки: $e';
      notifyListeners();
      return false;
    }
  }

  /// Синхронизация событий с сервером
  Future<void> _syncPendingEvents() async {
    try {
      final events = await _storageService.getPendingEvents();

      for (final event in events) {
        try {
          await _apiService.post('/events', data: event);
          await _storageService.removePendingEvent(event['orderId']);

          // Обновить статус синхронизации
          final orderIndex = _orders.indexWhere((o) => o.id == event['orderId']);
          if (orderIndex != -1) {
            _orders[orderIndex] = _orders[orderIndex].copyWith(isSynced: true);
            _emitOrders();
          }
        } catch (e) {
          debugPrint('Failed to sync event: $e');
          // Оставляем событие в очереди для повторной попытки
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error syncing events: $e');
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Проверка новых назначенных заказов
  Future<void> checkForNewOrders(String courierId) async {
    try {
      final response = await _apiService.get('/orders?courier_id=$courierId');

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List;

        for (var json in data.whereType<Map<String, dynamic>>()) {
          // Проверяем заказы назначенные текущему курьеру со статусом assigned
          final orderId = json['id']?.toString();
          final status = json['status']?.toString();

          if (orderId == null) continue;

          if (json['courierId'] == courierId &&
              (status == 'assigned' || status == 'accepted') &&
              !_processedOrderIds.contains(orderId)) {

            // Создаем Order объект
            final newOrder = _mapOrderFromJson(json);
            _upsertOrder(newOrder);
            _emitOrders();

            // Помечаем как обработанный
            _processedOrderIds.add(orderId);

            // Вызываем callback для показа уведомления
            onNewOrderAssigned?.call(newOrder);

            debugPrint('New order assigned: $orderId');
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking for new orders: $e');
    }
  }

  /// Принять заказ
  Future<bool> acceptOrder(String orderId, String courierId) async {
    try {
      final response = await _apiService.post(
        '/orders/$orderId/accept?courier_id=$courierId',
      );

      if (response.statusCode == 200) {
        // Обновляем локальный список
        await loadOrders(courierId);
        debugPrint('Order accepted: $orderId');
        return true;
      }
    } catch (e) {
      debugPrint('Error accepting order: $e');
    }
    return false;
  }

  /// Отклонить заказ
  Future<bool> rejectOrder(String orderId, String courierId, {String? reason}) async {
    try {
      final response = await _apiService.post(
        '/orders/$orderId/reject?courier_id=$courierId${reason != null ? '&reason=$reason' : ''}',
      );

      if (response.statusCode == 200) {
        // Удаляем из обработанных, чтобы можно было назначить другому курьеру
        _processedOrderIds.remove(orderId);

        // Обновляем локальный список
        await loadOrders(courierId);
        debugPrint('Order rejected: $orderId');
        return true;
      }
    } catch (e) {
      debugPrint('Error rejecting order: $e');
    }
    return false;
  }

  /// Найти заказ по QR-коду посылки (для курьера)
  Future<bool> addOrderByQR(String trackingNumber, String courierId) async {
    try {
      final response = await _apiService.post(
        '/orders/find_by_qr/',
        data: {
          'tracking_number': trackingNumber,
          'courier_id': courierId,
        },
      );

      if (response.statusCode == 200) {
        // Перезагружаем список заказов после активации
        await loadOrders(courierId);
        debugPrint('Order found by QR: $trackingNumber');
        return true;
      }
    } catch (e) {
      debugPrint('Error finding order by QR: $e');
      rethrow;
    }
    return false;
  }

  void _emitOrders() {
    if (_ordersController.isClosed) return;
    _ordersController.add(List<Order>.unmodifiable(activeOrders));
  }

  @override
  void dispose() {
    _ordersController.close();
    super.dispose();
  }
}
