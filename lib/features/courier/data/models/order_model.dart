import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/location.dart';

class OrderModel extends Order {
  OrderModel({
    required super.id,
    required super.courierId,
    required super.status,
    required super.pickupAddress,
    required super.pickupLocation,
    required super.pickupContact,
    required super.pickupNotes,
    required super.pickupWindowStart,
    required super.pickupWindowEnd,
    required super.dropoffAddress,
    required super.dropoffLocation,
    required super.dropoffContact,
    required super.dropoffNotes,
    required super.dropoffWindowStart,
    required super.dropoffWindowEnd,
    super.recipientName,
    super.recipientPhone,
    super.packageDescription,
    super.weight,
    super.dimensions,
    super.deliveryNotes,
    super.pickedUpAt,
    super.pickedUpLocation,
    super.pickupPhotoUrl,
    super.pickupBarcode,
    super.deliveredAt,
    super.deliveredLocation,
    super.deliveryPhotoUrl,
    super.deliverySignature,
    super.deliveryPin,
    super.failureReason,
    super.failureComment,
    super.failurePhotoUrl,
    super.isSynced,
    required super.createdAt,
    required super.updatedAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id']?.toString() ?? '',
      courierId: json['courier']?.toString() ?? '',
      status: OrderStatus.values.firstWhere(
        (e) {
          final statusStr = (json['status'] as String?)?.replaceAll('_', '') ?? 'assigned';
          return e.name == statusStr;
        },
        orElse: () => OrderStatus.assigned,
      ),
      pickupAddress: json['pickupAddress'] as String? ?? '',
      pickupLocation: json['pickupLocation'] != null
          ? Location.fromJson(json['pickupLocation'])
          : Location(latitude: 0, longitude: 0, timestamp: DateTime.now()),
      pickupContact: json['pickupContact'] as String? ?? '',
      pickupNotes: json['pickupNotes'] as String? ?? '',
      pickupWindowStart: json['pickupWindowStart'] != null
          ? DateTime.parse(json['pickupWindowStart'] as String)
          : DateTime.now(),
      pickupWindowEnd: json['pickupWindowEnd'] != null
          ? DateTime.parse(json['pickupWindowEnd'] as String)
          : DateTime.now(),
      dropoffAddress: json['dropoff_address'] as String? ?? '',
      dropoffLocation: json['dropoff_location'] != null
          ? Location.fromJson(json['dropoff_location'])
          : Location(latitude: 0, longitude: 0, timestamp: DateTime.now()),
      dropoffContact: json['dropoffContact'] as String? ?? '',
      dropoffNotes: json['dropoffNotes'] as String? ?? '',
      dropoffWindowStart: json['dropoffWindowStart'] != null
          ? DateTime.parse(json['dropoffWindowStart'] as String)
          : DateTime.now(),
      dropoffWindowEnd: json['dropoffWindowEnd'] != null
          ? DateTime.parse(json['dropoffWindowEnd'] as String)
          : DateTime.now(),
      recipientName: json['recipient_name'] as String?,
      recipientPhone: json['recipient_phone'] as String?,
      packageDescription: json['package_description'] as String?,
      weight: json['weight'] != null ? (json['weight'] as num).toDouble() : null,
      dimensions: json['dimensions'] as String?,
      deliveryNotes: json['delivery_notes'] as String?,
      pickedUpAt: json['pickedUpAt'] != null
          ? DateTime.parse(json['pickedUpAt'] as String)
          : null,
      pickedUpLocation: json['pickedUpLocation'] != null
          ? Location.fromJson(json['pickedUpLocation'])
          : null,
      pickupPhotoUrl: json['pickupPhotoUrl'] as String?,
      pickupBarcode: json['pickupBarcode'] as String?,
      deliveredAt: json['delivered_at'] != null
          ? DateTime.parse(json['delivered_at'] as String)
          : null,
      deliveredLocation: json['deliveredLocation'] != null
          ? Location.fromJson(json['deliveredLocation'])
          : null,
      deliveryPhotoUrl: json['deliveryPhotoUrl'] as String?,
      deliverySignature: json['deliverySignature'] as String?,
      deliveryPin: json['deliveryPin'] as String?,
      failureReason: json['failureReason'] as String?,
      failureComment: json['failureComment'] as String?,
      failurePhotoUrl: json['failurePhotoUrl'] as String?,
      isSynced: json['isSynced'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'courierId': courierId,
      'status': status.name,
      'pickupAddress': pickupAddress,
      'pickupLocation': pickupLocation.toJson(),
      'pickupContact': pickupContact,
      'pickupNotes': pickupNotes,
      'pickupWindowStart': pickupWindowStart.toIso8601String(),
      'pickupWindowEnd': pickupWindowEnd.toIso8601String(),
      'dropoffAddress': dropoffAddress,
      'dropoffLocation': dropoffLocation.toJson(),
      'dropoffContact': dropoffContact,
      'dropoffNotes': dropoffNotes,
      'dropoffWindowStart': dropoffWindowStart.toIso8601String(),
      'dropoffWindowEnd': dropoffWindowEnd.toIso8601String(),
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'packageDescription': packageDescription,
      'weight': weight,
      'dimensions': dimensions,
      'deliveryNotes': deliveryNotes,
      'pickedUpAt': pickedUpAt?.toIso8601String(),
      'pickedUpLocation': pickedUpLocation?.toJson(),
      'pickupPhotoUrl': pickupPhotoUrl,
      'pickupBarcode': pickupBarcode,
      'deliveredAt': deliveredAt?.toIso8601String(),
      'deliveredLocation': deliveredLocation?.toJson(),
      'deliveryPhotoUrl': deliveryPhotoUrl,
      'deliverySignature': deliverySignature,
      'deliveryPin': deliveryPin,
      'failureReason': failureReason,
      'failureComment': failureComment,
      'failurePhotoUrl': failurePhotoUrl,
      'isSynced': isSynced,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
