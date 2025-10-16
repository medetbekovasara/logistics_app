enum CourierStatus {
  active('В работе'),
  inactive('Не активен');

  final String displayName;
  const CourierStatus(this.displayName);
}

enum VehicleType {
  car('Автомобиль'),
  bike('Мотоцикл'),
  bicycle('Велосипед'),
  foot('Пешком');

  final String displayName;
  const VehicleType(this.displayName);

  static VehicleType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'car':
        return VehicleType.car;
      case 'bike':
        return VehicleType.bike;
      case 'bicycle':
        return VehicleType.bicycle;
      case 'foot':
        return VehicleType.foot;
      default:
        return VehicleType.car;
    }
  }
}

class Courier {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final CourierStatus status;
  final DateTime? shiftStartedAt;
  final VehicleType vehicleType;
  final String? licensePlate;
  final String? regionArea;
  final String? passportNumber;
  final String? idNumber;
  final String? driverLicenseNumber;
  final double rating;
  final int totalOrders;
  final int successfulDeliveries;
  final int failedDeliveries;

  Courier({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.status,
    this.shiftStartedAt,
    this.vehicleType = VehicleType.car,
    this.licensePlate,
    this.regionArea,
    this.passportNumber,
    this.idNumber,
    this.driverLicenseNumber,
    this.rating = 5.0,
    this.totalOrders = 0,
    this.successfulDeliveries = 0,
    this.failedDeliveries = 0,
  });

  Courier copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    CourierStatus? status,
    DateTime? shiftStartedAt,
    VehicleType? vehicleType,
    String? licensePlate,
    String? regionArea,
    String? passportNumber,
    String? idNumber,
    String? driverLicenseNumber,
    double? rating,
    int? totalOrders,
    int? successfulDeliveries,
    int? failedDeliveries,
  }) {
    return Courier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      status: status ?? this.status,
      shiftStartedAt: shiftStartedAt ?? this.shiftStartedAt,
      vehicleType: vehicleType ?? this.vehicleType,
      licensePlate: licensePlate ?? this.licensePlate,
      regionArea: regionArea ?? this.regionArea,
      passportNumber: passportNumber ?? this.passportNumber,
      idNumber: idNumber ?? this.idNumber,
      driverLicenseNumber: driverLicenseNumber ?? this.driverLicenseNumber,
      rating: rating ?? this.rating,
      totalOrders: totalOrders ?? this.totalOrders,
      successfulDeliveries: successfulDeliveries ?? this.successfulDeliveries,
      failedDeliveries: failedDeliveries ?? this.failedDeliveries,
    );
  }
}