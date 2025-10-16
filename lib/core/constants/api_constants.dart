class ApiConstants {
  // Django backend URL (локальный сервер)
  static const String baseUrl = 'https://895ff72c48dc.ngrok-free.app/api';

  // Auth endpoints
  static const String login = '/login/';
  static const String logout = '/logout/';

  // Order endpoints
  static const String orders = '/orders';
  static String orderById(String id) => '/orders/$id';
  static String acceptOrder(String id) => '/orders/$id/accept';
  static String rejectOrder(String id) => '/orders/$id/reject';
  static String pickupOrder(String id) => '/orders/$id/pickup';
  static String deliverOrder(String id) => '/orders/$id/deliver';
  static const String scanOrder = '/orders/scan_qr/';
  static const String pickups = '/pickups';
  static const String route = '/route';

  // Courier endpoints
  static String courierStatus(String courierId) => '/couriers/$courierId/status/';
  static String startShift(String courierId) => '/couriers/$courierId/shift/start/';
  static String endShift(String courierId) => '/couriers/$courierId/shift/end/';
  static String updateLocation(String courierId) => '/couriers/$courierId/location/';
  static const String courierHeartbeat = '/courier-statuses/heartbeat/';

  // Admin endpoints
  static const String adminCouriers = '/admin/couriers';
  static const String adminOrders = '/admin/orders';

  // Health check
  static const String health = '/health';

  // Параметры
  static const int maxRadiusMeters = 150; // Максимальный радиус для подтверждения
  static const int minTimeToDeliverMinutes = 5; // Минимальное время между забором и доставкой
}
