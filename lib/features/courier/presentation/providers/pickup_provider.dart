import 'package:flutter/foundation.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../courier/domain/entities/pickup_point.dart';
import '../../../courier/domain/entities/location.dart';
import '../../../../shared/services/api_service.dart';

class PickupProvider with ChangeNotifier {
  final ApiService _apiService;

  PickupProvider(this._apiService);

  List<PickupPoint> _pickups = [];
  bool _isLoading = false;
  String? _error;

  List<PickupPoint> get pickups => _pickups;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadPickups({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    if (_isLoading) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.get(
        ApiConstants.pickups,
        queryParameters: {
          'near_lat': latitude,
          'near_lng': longitude,
          'radius_km': radiusKm,
        },
      );

      final data = response.data;
      if (data is List) {
        _pickups = data
            .whereType<Map<String, dynamic>>()
            .map(PickupPoint.fromJson)
            .where((pickup) => _isValidLocation(pickup.location))
            .toList();
      } else {
        _pickups = [];
      }
    } catch (e) {
      _error = 'Не удалось загрузить точки забора: $e';
      debugPrint(_error);
      _pickups = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void removeByOrderId(String orderId) {
    final before = _pickups.length;
    _pickups.removeWhere((pickup) => pickup.orderId == orderId);
    if (_pickups.length != before) {
      notifyListeners();
    }
  }

  void removeById(String pickupId) {
    final before = _pickups.length;
    _pickups.removeWhere((pickup) => pickup.id == pickupId);
    if (_pickups.length != before) {
      notifyListeners();
    }
  }

  void clear() {
    if (_pickups.isEmpty && _error == null) return;
    _pickups = [];
    _error = null;
    notifyListeners();
  }

  bool _isValidLocation(Location location) {
    return location.latitude != 0 || location.longitude != 0;
  }
}
