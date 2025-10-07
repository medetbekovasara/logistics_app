enum ShiftStatus {
  offline('Не в работе'),
  online('В работе');

  final String displayName;
  const ShiftStatus(this.displayName);
}

class CourierStatus {
  final String courierId;
  final ShiftStatus shiftStatus;
  final DateTime? shiftStartTime;
  final int todayDelivered;
  final int todayTotal;
  final int weekDelivered;
  final int monthDelivered;
  final int totalDelivered;
  final double rating;

  const CourierStatus({
    required this.courierId,
    required this.shiftStatus,
    this.shiftStartTime,
    this.todayDelivered = 0,
    this.todayTotal = 0,
    this.weekDelivered = 0,
    this.monthDelivered = 0,
    this.totalDelivered = 0,
    this.rating = 5.0,
  });

  CourierStatus copyWith({
    String? courierId,
    ShiftStatus? shiftStatus,
    DateTime? shiftStartTime,
    int? todayDelivered,
    int? todayTotal,
    int? weekDelivered,
    int? monthDelivered,
    int? totalDelivered,
    double? rating,
  }) {
    return CourierStatus(
      courierId: courierId ?? this.courierId,
      shiftStatus: shiftStatus ?? this.shiftStatus,
      shiftStartTime: shiftStartTime ?? this.shiftStartTime,
      todayDelivered: todayDelivered ?? this.todayDelivered,
      todayTotal: todayTotal ?? this.todayTotal,
      weekDelivered: weekDelivered ?? this.weekDelivered,
      monthDelivered: monthDelivered ?? this.monthDelivered,
      totalDelivered: totalDelivered ?? this.totalDelivered,
      rating: rating ?? this.rating,
    );
  }

  // Вычисляем длительность смены
  Duration? get shiftDuration {
    if (shiftStartTime == null) return null;
    return DateTime.now().difference(shiftStartTime!);
  }

  // Процент успешных доставок
  double get successRate {
    if (totalDelivered == 0) return 0.0;
    return (totalDelivered / (totalDelivered + 10)) * 100; // Примерно
  }
}