class ApiConstants {
  // FastAPI backend URL через ngrok (публичный доступ)
  static const String baseUrl = 'https://0493f8169692.ngrok-free.app/api';

  // Auth endpoints
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';

  // Order endpoints
  static const String orders = '/orders';
  static String orderById(String id) => '/orders/$id';
  static String acceptOrder(String id) => '/orders/$id/accept';
  static String rejectOrder(String id) => '/orders/$id/reject';
  static String pickupOrder(String id) => '/orders/$id/pickup';
  static String deliverOrder(String id) => '/orders/$id/deliver';

  // Courier endpoints
  static String courierStatus(String courierId) => '/couriers/$courierId/status';
  static String startShift(String courierId) => '/couriers/$courierId/shift/start';
  static String endShift(String courierId) => '/couriers/$courierId/shift/end';
  static String updateLocation(String courierId) => '/couriers/$courierId/location';

  // Admin endpoints
  static const String adminCouriers = '/admin/couriers';
  static const String adminOrders = '/admin/orders';

  // Health check
  static const String health = '/health';

  // Параметры
  static const int maxRadiusMeters = 150; // Максимальный радиус для подтверждения
  static const int minTimeToDeliverMinutes = 5; // Минимальное время между забором и доставкой
}