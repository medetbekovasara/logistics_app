import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../domain/entities/courier_status.dart';
import '../../domain/entities/shift_state.dart';
import '../../domain/repositories/shift_repo.dart';
import '../../../../shared/services/api_service.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../core/constants/api_constants.dart';

class CourierStatusProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocationService _locationService;
  final ShiftRepo _shiftRepo;

  CourierStatus? _courierStatus;
  bool _isLoading = false;
  Timer? _heartbeatTimer;

  CourierStatusProvider(
    this._apiService,
    this._locationService,
    this._shiftRepo,
  );

  CourierStatus? get courierStatus => _courierStatus;
  bool get isLoading => _isLoading;
  bool get isOnShift => _courierStatus?.shiftStatus == ShiftStatus.online;

  // Инициализация статуса курьера
  Future<void> init(String courierId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Загрузить статус из API
      final response = await _apiService.get(
        ApiConstants.courierStatus(courierId),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        _courierStatus = CourierStatus(
          courierId: courierId,
          shiftStatus: data['status'] == 'ONLINE'
              ? ShiftStatus.online
              : ShiftStatus.offline,
          todayDelivered: data['todayDelivered'] ?? 0,
          todayTotal: data['todayTotal'] ?? 0,
          weekDelivered: data['weekDelivered'] ?? 0,
          monthDelivered: data['monthDelivered'] ?? 0,
          totalDelivered: data['totalDelivered'] ?? 0,
          rating: (data['rating'] ?? 0.0).toDouble(),
        );
      }
    } catch (e) {
      debugPrint('Error loading courier status: $e');
      // Установить значения по умолчанию при ошибке
      _courierStatus = CourierStatus(
        courierId: courierId,
        shiftStatus: ShiftStatus.offline,
        todayDelivered: 0,
        todayTotal: 0,
        weekDelivered: 0,
        monthDelivered: 0,
        totalDelivered: 0,
        rating: 0.0,
      );
    }

    _isLoading = false;
    await _syncShiftState();
    notifyListeners();
  }

  // Начать смену
  Future<void> startShift() async {
    if (_courierStatus == null) return;

    try {
      // Получить текущую локацию
      final location = await _locationService.getCurrentLocation();

      if (location == null) {
        throw Exception('Не удалось получить местоположение');
      }

      // Отправить на сервер
      final response = await _apiService.post(
        ApiConstants.startShift(_courierStatus!.courierId),
        data: {
          'latitude': location.latitude,
          'longitude': location.longitude,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Server responded with ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error starting shift: $e');
    }

    _courierStatus = _courierStatus!.copyWith(
      shiftStatus: ShiftStatus.online,
      shiftStartTime: DateTime.now(),
    );
    await _syncShiftState();
    _startHeartbeat(); // Запускаем heartbeat при начале смены
    notifyListeners();
    debugPrint('Shift started (local state updated)');
  }

  // Закончить смену
  Future<bool> endShift() async {
    if (_courierStatus == null) return false;

    try {
      // Отправить на сервер
      final response = await _apiService.post(
        ApiConstants.endShift(_courierStatus!.courierId),
      );

      if (response.statusCode == 400) {
        // Есть активные заказы
        final data = response.data;
        final message = data['message'] ?? 'У вас есть активные заказы';
        throw Exception(message);
      }

      if (response.statusCode != 200) {
        throw Exception('Server responded with ${response.statusCode}');
      }

      _courierStatus = _courierStatus!.copyWith(
        shiftStatus: ShiftStatus.offline,
        shiftStartTime: null,
      );
      await _syncShiftState();
      _stopHeartbeat(); // Останавливаем heartbeat при окончании смены
      notifyListeners();
      debugPrint('Shift ended (local state updated)');
      return true;
    } catch (e) {
      debugPrint('Error ending shift: $e');
      rethrow; // Пробрасываем ошибку чтобы UI мог её обработать
    }
  }

  Future<void> _syncShiftState() async {
    final shiftState = (_courierStatus?.shiftStatus ?? ShiftStatus.offline) ==
            ShiftStatus.online
        ? ShiftState.onShift
        : ShiftState.offShift;
    await _shiftRepo.setState(shiftState);
  }

  // Обновить статистику после доставки
  void incrementDelivered() {
    if (_courierStatus == null) return;

    _courierStatus = _courierStatus!.copyWith(
      todayDelivered: _courierStatus!.todayDelivered + 1,
      weekDelivered: _courierStatus!.weekDelivered + 1,
      monthDelivered: _courierStatus!.monthDelivered + 1,
      totalDelivered: _courierStatus!.totalDelivered + 1,
    );

    notifyListeners();
  }

  /// Отправка heartbeat на сервер для обновления last_seen_at
  Future<void> _sendHeartbeat() async {
    if (_courierStatus == null || !isOnShift) return;

    try {
      final location = await _locationService.getCurrentLocation();

      final data = {
        'courier_id': _courierStatus!.courierId,
      };

      // Добавляем локацию если доступна
      if (location != null) {
        data['latitude'] = location.latitude.toString();
        data['longitude'] = location.longitude.toString();
      }

      await _apiService.post(
        ApiConstants.courierHeartbeat,
        data: data,
      );

      debugPrint('Heartbeat sent successfully');
    } catch (e) {
      debugPrint('Error sending heartbeat: $e');
      // Не прерываем работу при ошибке heartbeat
    }
  }

  /// Запустить периодическую отправку heartbeat (каждые 2 минуты)
  void _startHeartbeat() {
    _stopHeartbeat(); // Останавливаем предыдущий таймер если есть

    // Отправляем сразу
    _sendHeartbeat();

    // Затем каждые 2 минуты
    _heartbeatTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _sendHeartbeat(),
    );

    debugPrint('Heartbeat timer started');
  }

  /// Остановить отправку heartbeat
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    debugPrint('Heartbeat timer stopped');
  }

  /// Очистить данные при выходе
  void clear() {
    _stopHeartbeat(); // Останавливаем heartbeat
    _courierStatus = null;
    _isLoading = false;
    unawaited(_shiftRepo.setState(ShiftState.offShift));
    notifyListeners();
  }

  @override
  void dispose() {
    _stopHeartbeat();
    super.dispose();
  }
}
