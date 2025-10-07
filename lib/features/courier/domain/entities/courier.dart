enum CourierStatus {
  active('В работе'),
  inactive('Не активен');

  final String displayName;
  const CourierStatus(this.displayName);
}

class Courier {
  final String id;
  final String name;
  final String phone;
  final CourierStatus status;
  final DateTime? shiftStartedAt;

  Courier({
    required this.id,
    required this.name,
    required this.phone,
    required this.status,
    this.shiftStartedAt,
  });

  Courier copyWith({
    String? id,
    String? name,
    String? phone,
    CourierStatus? status,
    DateTime? shiftStartedAt,
  }) {
    return Courier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      shiftStartedAt: shiftStartedAt ?? this.shiftStartedAt,
    );
  }
}