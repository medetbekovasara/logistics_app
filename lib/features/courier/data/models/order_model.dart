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
      id: json['id'] as String,
      courierId: json['courierId'] as String,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
      ),
      pickupAddress: json['pickupAddress'] as String,
      pickupLocation: Location.fromJson(json['pickupLocation']),
      pickupContact: json['pickupContact'] as String,
      pickupNotes: json['pickupNotes'] as String,
      pickupWindowStart: DateTime.parse(json['pickupWindowStart'] as String),
      pickupWindowEnd: DateTime.parse(json['pickupWindowEnd'] as String),
      dropoffAddress: json['dropoffAddress'] as String,
      dropoffLocation: Location.fromJson(json['dropoffLocation']),
      dropoffContact: json['dropoffContact'] as String,
      dropoffNotes: json['dropoffNotes'] as String,
      dropoffWindowStart: DateTime.parse(json['dropoffWindowStart'] as String),
      dropoffWindowEnd: DateTime.parse(json['dropoffWindowEnd'] as String),
      pickedUpAt: json['pickedUpAt'] != null
          ? DateTime.parse(json['pickedUpAt'] as String)
          : null,
      pickedUpLocation: json['pickedUpLocation'] != null
          ? Location.fromJson(json['pickedUpLocation'])
          : null,
      pickupPhotoUrl: json['pickupPhotoUrl'] as String?,
      pickupBarcode: json['pickupBarcode'] as String?,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.parse(json['deliveredAt'] as String)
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
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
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