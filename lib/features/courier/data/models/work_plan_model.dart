import '../../domain/entities/location.dart';

class RouteStop {
  final String orderId;
  final String stopType; // "pickup" or "delivery"
  final String address;
  final Location location;
  final String? recipientName;
  final String? recipientPhone;
  final DateTime? estimatedTime;
  final int priority;
  final bool completed;

  RouteStop({
    required this.orderId,
    required this.stopType,
    required this.address,
    required this.location,
    this.recipientName,
    this.recipientPhone,
    this.estimatedTime,
    required this.priority,
    this.completed = false,
  });

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    return RouteStop(
      orderId: json['orderId'] as String,
      stopType: json['stopType'] as String,
      address: json['address'] as String,
      location: Location(
        latitude: json['location']['latitude'] as double,
        longitude: json['location']['longitude'] as double,
        timestamp: json['location']['timestamp'] != null
            ? DateTime.parse(json['location']['timestamp'] as String)
            : DateTime.now(),
      ),
      recipientName: json['recipientName'] as String?,
      recipientPhone: json['recipientPhone'] as String?,
      estimatedTime: json['estimatedTime'] != null
          ? DateTime.parse(json['estimatedTime'] as String)
          : null,
      priority: json['priority'] as int,
      completed: json['completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'stopType': stopType,
      'address': address,
      'location': location.toJson(),
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'estimatedTime': estimatedTime?.toIso8601String(),
      'priority': priority,
      'completed': completed,
    };
  }
}

class CourierWorkPlan {
  final String courierId;
  final String courierName;
  final Location? currentLocation;
  final List<RouteStop> route;
  final int totalStops;
  final int totalOrders;
  final int? estimatedDuration; // In minutes
  final DateTime createdAt;
  final DateTime updatedAt;

  CourierWorkPlan({
    required this.courierId,
    required this.courierName,
    this.currentLocation,
    required this.route,
    required this.totalStops,
    required this.totalOrders,
    this.estimatedDuration,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CourierWorkPlan.fromJson(Map<String, dynamic> json) {
    // Handle both camelCase (Flutter) and snake_case (Django) formats
    final courier = json['courier'] as Map<String, dynamic>?;
    final courierId = courier?['id']?.toString() ?? json['courierId']?.toString() ?? '';
    final courierName = courier != null
        ? '${courier['first_name'] ?? ''} ${courier['last_name'] ?? ''}'.trim()
        : (json['courierName'] as String? ?? '');

    return CourierWorkPlan(
      courierId: courierId,
      courierName: courierName,
      currentLocation: json['currentLocation'] != null || json['current_location'] != null
          ? Location(
              latitude: (json['currentLocation']?['latitude'] ?? json['current_location']?['latitude']) as double,
              longitude: (json['currentLocation']?['longitude'] ?? json['current_location']?['longitude']) as double,
              timestamp: (json['currentLocation']?['timestamp'] ?? json['current_location']?['timestamp']) != null
                  ? DateTime.parse((json['currentLocation']?['timestamp'] ?? json['current_location']?['timestamp']) as String)
                  : DateTime.now(),
            )
          : null,
      route: (json['route'] as List<dynamic>? ?? [])
          .map((item) => RouteStop.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalStops: (json['totalStops'] ?? json['total_orders'] ?? 0) as int,
      totalOrders: (json['totalOrders'] ?? json['total_orders'] ?? 0) as int,
      estimatedDuration: (json['estimatedDuration'] ?? json['estimated_duration']) as int?,
      createdAt: (json['createdAt'] ?? json['created_at']) != null
          ? DateTime.parse((json['createdAt'] ?? json['created_at']) as String)
          : DateTime.now(),
      updatedAt: (json['updatedAt'] ?? json['updated_at']) != null
          ? DateTime.parse((json['updatedAt'] ?? json['updated_at']) as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'courierId': courierId,
      'courierName': courierName,
      'currentLocation': currentLocation?.toJson(),
      'route': route.map((stop) => stop.toJson()).toList(),
      'totalStops': totalStops,
      'totalOrders': totalOrders,
      'estimatedDuration': estimatedDuration,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Get next uncompleted stop
  RouteStop? get nextStop {
    try {
      return route.firstWhere((stop) => !stop.completed);
    } catch (e) {
      return null;
    }
  }

  // Get number of completed stops
  int get completedStopsCount {
    return route.where((stop) => stop.completed).length;
  }

  // Get progress percentage
  double get progressPercentage {
    if (totalStops == 0) return 0.0;
    return (completedStopsCount / totalStops) * 100;
  }
}
