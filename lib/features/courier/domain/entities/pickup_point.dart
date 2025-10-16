import 'location.dart';

class PickupPoint {
  final String id;
  final String orderId;
  final String address;
  final String code;
  final Location location;
  final double? distanceKm;

  const PickupPoint({
    required this.id,
    required this.orderId,
    required this.address,
    required this.code,
    required this.location,
    this.distanceKm,
  });

  factory PickupPoint.fromJson(Map<String, dynamic> json) {
    final locationJson = json['location'] ??
        json['pickup_location'] ??
        {
          'latitude': json['latitude'],
          'longitude': json['longitude'],
        };
    final orderJson = json['order'] as Map<String, dynamic>? ?? {};

    final id = (json['id'] ?? json['pickup_id'] ?? orderJson['pickupId'] ?? orderJson['id']).toString();
    final orderId = (json['orderId'] ?? json['order_id'] ?? orderJson['id']).toString();

    return PickupPoint(
      id: id,
      orderId: orderId,
      address: (json['address'] ??
              json['pickup_address'] ??
              orderJson['pickupAddress'] ??
              orderJson['pickup_address'] ??
              'Неизвестный адрес')
          .toString(),
      code: (json['code'] ??
              json['pickupCode'] ??
              json['pickup_code'] ??
              orderJson['pickupCode'] ??
              orderJson['code'] ??
              '')
          .toString(),
      location: Location(
        latitude: _parseCoordinate(locationJson, 'lat', 'latitude'),
        longitude: _parseCoordinate(locationJson, 'lng', 'longitude'),
        accuracy: (locationJson['accuracy'] as num?)?.toDouble(),
        timestamp: DateTime.now(),
      ),
      distanceKm: (json['distance_km'] ?? json['distanceKm'] ?? json['distance']) is num
          ? (json['distance_km'] ?? json['distanceKm'] ?? json['distance']).toDouble()
          : null,
    );
  }

  static double _parseCoordinate(Map<String, dynamic> json, String shortKey, String longKey) {
    final value = json[shortKey] ?? json[longKey];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
