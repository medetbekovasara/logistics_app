import '../../features/courier/domain/entities/order.dart';
import '../../features/courier/domain/entities/order_status.dart';
import '../../features/courier/domain/entities/location.dart';

class MockData {
  static List<Order> getMockOrders() {
    final now = DateTime.now();

    return [
      Order(
        id: 'order-001',
        courierId: 'courier-123',
        status: OrderStatus.assigned,
        // Pickup - Mega Alma-Ata
        pickupAddress: 'ТРЦ Mega Alma-Ata, ул. Розыбакиева, 247А',
        pickupLocation: Location(
          latitude: 43.2370,
          longitude: 76.8893,
          timestamp: now,
        ),
        pickupContact: '+7 777 123 4567',
        pickupNotes: 'Вход со стороны Ramstore, 2 этаж',
        pickupWindowStart: now.add(const Duration(hours: 1)),
        pickupWindowEnd: now.add(const Duration(hours: 2)),
        // Dropoff - Dostyk Plaza
        dropoffAddress: 'БЦ Dostyk Plaza, проспект Достык, 117',
        dropoffLocation: Location(
          latitude: 43.2407,
          longitude: 76.9463,
          timestamp: now,
        ),
        dropoffContact: '+7 777 987 6543',
        dropoffNotes: 'Офис 305, домофон 305, код 1234',
        dropoffWindowStart: now.add(const Duration(hours: 2)),
        dropoffWindowEnd: now.add(const Duration(hours: 3)),
        createdAt: now.subtract(const Duration(hours: 1)),
        updatedAt: now.subtract(const Duration(hours: 1)),
        isSynced: true,
      ),
      Order(
        id: 'order-002',
        courierId: 'courier-123',
        status: OrderStatus.pickedUp,
        // Pickup - Green Market
        pickupAddress: 'Green Bazaar, ул. Желтоксан, 33',
        pickupLocation: Location(
          latitude: 43.2566,
          longitude: 76.9286,
          timestamp: now,
        ),
        pickupContact: '+7 777 222 3344',
        pickupNotes: 'Главный вход, ряд 15',
        pickupWindowStart: now.subtract(const Duration(minutes: 30)),
        pickupWindowEnd: now.add(const Duration(minutes: 30)),
        // Dropoff - Esentai Mall area
        dropoffAddress: 'ЖК Северное сияние, ул. Аль-Фараби, 77/8',
        dropoffLocation: Location(
          latitude: 43.2095,
          longitude: 76.9243,
          timestamp: now,
        ),
        dropoffContact: '+7 777 555 6677',
        dropoffNotes: 'Подъезд 3, квартира 45, этаж 12',
        dropoffWindowStart: now.add(const Duration(hours: 1)),
        dropoffWindowEnd: now.add(const Duration(hours: 2)),
        pickedUpAt: now.subtract(const Duration(minutes: 15)),
        pickedUpLocation: Location(
          latitude: 43.2566,
          longitude: 76.9286,
          timestamp: now.subtract(const Duration(minutes: 15)),
        ),
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(minutes: 15)),
        isSynced: true,
      ),
      Order(
        id: 'order-003',
        courierId: 'courier-123',
        status: OrderStatus.assigned,
        // Pickup - Almaty Tower
        pickupAddress: 'Almaty Tower, ул. Байзакова, 280',
        pickupLocation: Location(
          latitude: 43.2230,
          longitude: 76.8514,
          timestamp: now,
        ),
        pickupContact: '+7 777 888 9900',
        pickupNotes: 'Ресепшн на 1 этаже',
        pickupWindowStart: now.add(const Duration(hours: 2)),
        pickupWindowEnd: now.add(const Duration(hours: 3)),
        // Dropoff - KBTU area
        dropoffAddress: 'КБТУ, ул. Толе би, 59',
        dropoffLocation: Location(
          latitude: 43.2514,
          longitude: 76.9213,
          timestamp: now,
        ),
        dropoffContact: '+7 777 444 5566',
        dropoffNotes: 'Главный корпус, вахта',
        dropoffWindowStart: now.add(const Duration(hours: 3)),
        dropoffWindowEnd: now.add(const Duration(hours: 4)),
        createdAt: now.subtract(const Duration(minutes: 30)),
        updatedAt: now.subtract(const Duration(minutes: 30)),
        isSynced: true,
      ),
      Order(
        id: 'order-004',
        courierId: 'courier-123',
        status: OrderStatus.onWayToPickup,
        // Pickup - Stolichniy district
        pickupAddress: 'Магазин Fresh, мкр. Акбулак, 3/1',
        pickupLocation: Location(
          latitude: 43.3088,
          longitude: 76.9201,
          timestamp: now,
        ),
        pickupContact: '+7 777 111 2233',
        pickupNotes: 'Зеленое здание, вывеска Fresh',
        pickupWindowStart: now.add(const Duration(minutes: 45)),
        pickupWindowEnd: now.add(const Duration(hours: 1, minutes: 45)),
        // Dropoff - Samal area
        dropoffAddress: 'мкр. Самал-2, ул. Жолдасбекова, 28',
        dropoffLocation: Location(
          latitude: 43.2357,
          longitude: 76.9583,
          timestamp: now,
        ),
        dropoffContact: '+7 777 333 4455',
        dropoffNotes: 'Подъезд 1, квартира 8',
        dropoffWindowStart: now.add(const Duration(hours: 2)),
        dropoffWindowEnd: now.add(const Duration(hours: 3)),
        createdAt: now.subtract(const Duration(minutes: 45)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
        isSynced: true,
      ),
      Order(
        id: 'order-005',
        courierId: 'courier-123',
        status: OrderStatus.delivered,
        // Pickup - Arbat
        pickupAddress: 'Ресторан Дастархан, ул. Панфилова, 135',
        pickupLocation: Location(
          latitude: 43.2575,
          longitude: 76.9475,
          timestamp: now,
        ),
        pickupContact: '+7 777 666 7788',
        pickupNotes: 'Пешеходная зона',
        pickupWindowStart: now.subtract(const Duration(hours: 2)),
        pickupWindowEnd: now.subtract(const Duration(hours: 1)),
        // Dropoff - Auezov Theater area
        dropoffAddress: 'ул. Абая, 103, БЦ Алатау',
        dropoffLocation: Location(
          latitude: 43.2511,
          longitude: 76.9348,
          timestamp: now,
        ),
        dropoffContact: '+7 777 999 0011',
        dropoffNotes: 'Офис 201, 2 этаж',
        dropoffWindowStart: now.subtract(const Duration(hours: 1)),
        dropoffWindowEnd: now.subtract(const Duration(minutes: 30)),
        pickedUpAt: now.subtract(const Duration(hours: 1, minutes: 45)),
        pickedUpLocation: Location(
          latitude: 43.2575,
          longitude: 76.9475,
          timestamp: now.subtract(const Duration(hours: 1, minutes: 45)),
        ),
        deliveredAt: now.subtract(const Duration(minutes: 20)),
        deliveredLocation: Location(
          latitude: 43.2511,
          longitude: 76.9348,
          timestamp: now.subtract(const Duration(minutes: 20)),
        ),
        deliveryPhotoUrl: '/fake/path/photo.jpg',
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(minutes: 20)),
        isSynced: true,
      ),
    ];
  }
}