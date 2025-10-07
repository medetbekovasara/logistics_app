import 'package:flutter/foundation.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/location.dart';
import '../../../../shared/services/api_service.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/storage_service.dart';
import '../../../../shared/services/database_helper.dart';
import '../../data/models/work_plan_model.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocationService _locationService;
  final StorageService _storageService;
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  List<Order> _orders = [];
  bool _isLoading = false;
  String? _error;
  final List<String> _processedOrderIds = []; // Для отслеживания уже показанных уведомлений
  CourierWorkPlan? _workPlan;

  // Callback для показа уведомлений о новых заказах
  Function(Order)? onNewOrderAssigned;

  OrderProvider({
    required ApiService apiService,
    required LocationService locationService,
    required StorageService storageService,
  })  : _apiService = apiService,
        _locationService = locationService,
        _storageService = storageService;

  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;
  CourierWorkPlan? get workPlan => _workPlan;

  List<Order> get activeOrders => _orders.where((order) {
        return order.status != OrderStatus.delivered &&
            order.status != OrderStatus.failed;
      }).toList();

  /// Очистить данные при выходе
  void clear() {
    _orders = [];
    _isLoading = false;
    _error = null;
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
        _orders = data.map((json) {
          return Order(
            id: json['id'],
            courierId: json['courierId'] ?? '',
            status: _parseOrderStatus(json['status']),
            pickupAddress: json['pickupAddress'],
            pickupLocation: _parseLocation(json['pickupLocation']),
            pickupContact: json['recipientPhone'] ?? '',
            pickupNotes: json['notes'] ?? '',
            pickupWindowStart: DateTime.parse(json['createdAt']),
            pickupWindowEnd: DateTime.parse(json['createdAt']).add(const Duration(hours: 2)),
            dropoffAddress: json['dropoffAddress'],
            dropoffLocation: _parseLocation(json['dropoffLocation']),
            dropoffContact: json['recipientPhone'] ?? '',
            dropoffNotes: json['notes'] ?? '',
            dropoffWindowStart: DateTime.parse(json['createdAt']).add(const Duration(hours: 1)),
            dropoffWindowEnd: DateTime.parse(json['createdAt']).add(const Duration(hours: 4)),
            pickupPhotoUrl: json['pickupPhotoUrl'],
            pickupBarcode: json['barcode'],
            deliveryPhotoUrl: json['deliveryPhotoUrl'],
            createdAt: DateTime.parse(json['createdAt']),
            updatedAt: DateTime.parse(json['updatedAt']),
            isSynced: json['isSynced'] ?? true,
          );
        }).toList();

        debugPrint('Loaded ${_orders.length} orders from API');

        // Загружаем план работы курьера
        await loadWorkPlan(courierId);
      }
    } catch (e) {
      _error = 'Ошибка загрузки заказов: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Загрузить план работы курьера
  Future<void> loadWorkPlan(String courierId) async {
    try {
      final response = await _apiService.get('/couriers/$courierId/work-plan');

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
        '/couriers/$courierId/work-plan/regenerate',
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
    return Location(
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
      accuracy: json['accuracy']?.toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }

  OrderStatus _parseOrderStatus(String status) {
    switch (status) {
      case 'pending':
      case 'accepted':
        return OrderStatus.assigned;
      case 'picked_up':
        return OrderStatus.pickedUp;
      case 'in_transit':
        return OrderStatus.onWayToDropoff;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.failed;
      default:
        return OrderStatus.assigned;
    }
  }

  /// Обработка нажатия кнопки "Забрал"
  Future<bool> markAsPickedUp({
    required String orderId,
    String? photoUrl,
    String? barcode,
  }) async {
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

      // Сохранить в БД
      await _databaseHelper.updateOrder(updatedOrder);

      notifyListeners();

      // Попытаться синхронизировать
      _syncPendingEvents();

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

      // Сохранить в БД
      await _databaseHelper.updateOrder(updatedOrder);

      notifyListeners();

      // Попытаться синхронизировать
      _syncPendingEvents();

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
        '/orders/$orderId/fail',
        data: {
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

        for (var json in data) {
          // Проверяем заказы назначенные текущему курьеру со статусом assigned
          if (json['courierId'] == courierId &&
              (json['status'] == 'assigned' || json['status'] == 'accepted') &&
              !_processedOrderIds.contains(json['id'])) {

            // Создаем Order объект
            final newOrder = Order(
              id: json['id'],
              courierId: json['courierId'] ?? '',
              status: _parseOrderStatus(json['status']),
              pickupAddress: json['pickupAddress'],
              pickupLocation: _parseLocation(json['pickupLocation']),
              pickupContact: json['recipientPhone'] ?? '',
              pickupNotes: json['notes'] ?? '',
              pickupWindowStart: DateTime.parse(json['createdAt']),
              pickupWindowEnd: DateTime.parse(json['createdAt']).add(const Duration(hours: 2)),
              dropoffAddress: json['dropoffAddress'],
              dropoffLocation: _parseLocation(json['dropoffLocation']),
              dropoffContact: json['recipientPhone'] ?? '',
              dropoffNotes: json['notes'] ?? '',
              dropoffWindowStart: DateTime.parse(json['createdAt']).add(const Duration(hours: 1)),
              dropoffWindowEnd: DateTime.parse(json['createdAt']).add(const Duration(hours: 4)),
              pickupPhotoUrl: json['pickupPhotoUrl'],
              pickupBarcode: json['barcode'],
              deliveryPhotoUrl: json['deliveryPhotoUrl'],
              createdAt: DateTime.parse(json['createdAt']),
              updatedAt: DateTime.parse(json['updatedAt']),
              isSynced: json['isSynced'] ?? true,
            );

            // Помечаем как обработанный
            _processedOrderIds.add(json['id']);

            // Вызываем callback для показа уведомления
            onNewOrderAssigned?.call(newOrder);

            debugPrint('New order assigned: ${json['id']}');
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
}