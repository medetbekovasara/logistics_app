import 'location.dart';
import 'order_status.dart';

class Order {
  final String id;
  final String courierId;
  final OrderStatus status;

  // Pickup info
  final String pickupAddress;
  final Location pickupLocation;
  final String pickupContact;
  final String pickupNotes;
  final DateTime pickupWindowStart;
  final DateTime pickupWindowEnd;

  // Dropoff info
  final String dropoffAddress;
  final Location dropoffLocation;
  final String dropoffContact;
  final String dropoffNotes;
  final DateTime dropoffWindowStart;
  final DateTime dropoffWindowEnd;

  // Additional delivery info from backend
  final String? recipientName;
  final String? recipientPhone;
  final String? packageDescription;
  final double? weight;
  final String? dimensions;
  final String? deliveryNotes;

  // Timestamps
  final DateTime? pickedUpAt;
  final Location? pickedUpLocation;
  final String? pickupPhotoUrl;
  final String? pickupBarcode;

  final DateTime? deliveredAt;
  final Location? deliveredLocation;
  final String? deliveryPhotoUrl;
  final String? deliverySignature;
  final String? deliveryPin;

  // Failure info
  final String? failureReason;
  final String? failureComment;
  final String? failurePhotoUrl;

  // Sync status
  final bool isSynced;
  final DateTime createdAt;
  final DateTime updatedAt;

  Order({
    required this.id,
    required this.courierId,
    required this.status,
    required this.pickupAddress,
    required this.pickupLocation,
    required this.pickupContact,
    required this.pickupNotes,
    required this.pickupWindowStart,
    required this.pickupWindowEnd,
    required this.dropoffAddress,
    required this.dropoffLocation,
    required this.dropoffContact,
    required this.dropoffNotes,
    required this.dropoffWindowStart,
    required this.dropoffWindowEnd,
    this.recipientName,
    this.recipientPhone,
    this.packageDescription,
    this.weight,
    this.dimensions,
    this.deliveryNotes,
    this.pickedUpAt,
    this.pickedUpLocation,
    this.pickupPhotoUrl,
    this.pickupBarcode,
    this.deliveredAt,
    this.deliveredLocation,
    this.deliveryPhotoUrl,
    this.deliverySignature,
    this.deliveryPin,
    this.failureReason,
    this.failureComment,
    this.failurePhotoUrl,
    this.isSynced = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Order copyWith({
    String? id,
    String? courierId,
    OrderStatus? status,
    String? pickupAddress,
    Location? pickupLocation,
    String? pickupContact,
    String? pickupNotes,
    DateTime? pickupWindowStart,
    DateTime? pickupWindowEnd,
    String? dropoffAddress,
    Location? dropoffLocation,
    String? dropoffContact,
    String? dropoffNotes,
    DateTime? dropoffWindowStart,
    DateTime? dropoffWindowEnd,
    String? recipientName,
    String? recipientPhone,
    String? packageDescription,
    double? weight,
    String? dimensions,
    String? deliveryNotes,
    DateTime? pickedUpAt,
    Location? pickedUpLocation,
    String? pickupPhotoUrl,
    String? pickupBarcode,
    DateTime? deliveredAt,
    Location? deliveredLocation,
    String? deliveryPhotoUrl,
    String? deliverySignature,
    String? deliveryPin,
    String? failureReason,
    String? failureComment,
    String? failurePhotoUrl,
    bool? isSynced,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Order(
      id: id ?? this.id,
      courierId: courierId ?? this.courierId,
      status: status ?? this.status,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      pickupContact: pickupContact ?? this.pickupContact,
      pickupNotes: pickupNotes ?? this.pickupNotes,
      pickupWindowStart: pickupWindowStart ?? this.pickupWindowStart,
      pickupWindowEnd: pickupWindowEnd ?? this.pickupWindowEnd,
      dropoffAddress: dropoffAddress ?? this.dropoffAddress,
      dropoffLocation: dropoffLocation ?? this.dropoffLocation,
      dropoffContact: dropoffContact ?? this.dropoffContact,
      dropoffNotes: dropoffNotes ?? this.dropoffNotes,
      dropoffWindowStart: dropoffWindowStart ?? this.dropoffWindowStart,
      dropoffWindowEnd: dropoffWindowEnd ?? this.dropoffWindowEnd,
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      packageDescription: packageDescription ?? this.packageDescription,
      weight: weight ?? this.weight,
      dimensions: dimensions ?? this.dimensions,
      deliveryNotes: deliveryNotes ?? this.deliveryNotes,
      pickedUpAt: pickedUpAt ?? this.pickedUpAt,
      pickedUpLocation: pickedUpLocation ?? this.pickedUpLocation,
      pickupPhotoUrl: pickupPhotoUrl ?? this.pickupPhotoUrl,
      pickupBarcode: pickupBarcode ?? this.pickupBarcode,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      deliveredLocation: deliveredLocation ?? this.deliveredLocation,
      deliveryPhotoUrl: deliveryPhotoUrl ?? this.deliveryPhotoUrl,
      deliverySignature: deliverySignature ?? this.deliverySignature,
      deliveryPin: deliveryPin ?? this.deliveryPin,
      failureReason: failureReason ?? this.failureReason,
      failureComment: failureComment ?? this.failureComment,
      failurePhotoUrl: failurePhotoUrl ?? this.failurePhotoUrl,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}