import 'package:flutter/foundation.dart';
import '../../domain/entities/courier_status.dart';
import '../../../../shared/services/api_service.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../core/constants/api_constants.dart';

class CourierStatusProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocationService _locationService;

  CourierStatus? _courierStatus;
  bool _isLoading = false;

  CourierStatusProvider(this._apiService, this._locationService);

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

      if (response.statusCode == 200) {
        _courierStatus = _courierStatus!.copyWith(
          shiftStatus: ShiftStatus.online,
          shiftStartTime: DateTime.now(),
        );
        notifyListeners();
        debugPrint('Shift started successfully');
      }
    } catch (e) {
      debugPrint('Error starting shift: $e');
      rethrow;
    }
  }

  // Закончить смену
  Future<void> endShift() async {
    if (_courierStatus == null) return;

    try {
      // Отправить на сервер
      final response = await _apiService.post(
        ApiConstants.endShift(_courierStatus!.courierId),
      );

      if (response.statusCode == 200) {
        _courierStatus = _courierStatus!.copyWith(
          shiftStatus: ShiftStatus.offline,
          shiftStartTime: null,
        );
        notifyListeners();
        debugPrint('Shift ended successfully');
      }
    } catch (e) {
      debugPrint('Error ending shift: $e');
      rethrow;
    }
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

  /// Очистить данные при выходе
  void clear() {
    _courierStatus = null;
    _isLoading = false;
    notifyListeners();
  }
}