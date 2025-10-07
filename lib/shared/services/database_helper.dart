import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../features/courier/domain/entities/order.dart';
import '../../features/courier/domain/entities/order_status.dart';
import '../../features/courier/domain/entities/location.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'logistics_courier.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        courierId TEXT NOT NULL,
        status TEXT NOT NULL,
        pickupAddress TEXT NOT NULL,
        pickupLatitude REAL NOT NULL,
        pickupLongitude REAL NOT NULL,
        pickupContact TEXT NOT NULL,
        pickupNotes TEXT NOT NULL,
        pickupWindowStart TEXT NOT NULL,
        pickupWindowEnd TEXT NOT NULL,
        dropoffAddress TEXT NOT NULL,
        dropoffLatitude REAL NOT NULL,
        dropoffLongitude REAL NOT NULL,
        dropoffContact TEXT NOT NULL,
        dropoffNotes TEXT NOT NULL,
        dropoffWindowStart TEXT NOT NULL,
        dropoffWindowEnd TEXT NOT NULL,
        pickedUpAt TEXT,
        pickedUpLatitude REAL,
        pickedUpLongitude REAL,
        pickupPhotoUrl TEXT,
        pickupBarcode TEXT,
        deliveredAt TEXT,
        deliveredLatitude REAL,
        deliveredLongitude REAL,
        deliveryPhotoUrl TEXT,
        deliverySignature TEXT,
        deliveryPin TEXT,
        failureReason TEXT,
        failureComment TEXT,
        failurePhotoUrl TEXT,
        isSynced INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertOrder(Order order) async {
    final db = await database;
    return await db.insert(
      'orders',
      _orderToMap(order),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Order>> getOrders(String courierId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      where: 'courierId = ?',
      whereArgs: [courierId],
      orderBy: 'createdAt DESC',
    );

    return List.generate(maps.length, (i) => _mapToOrder(maps[i]));
  }

  Future<Order?> getOrderById(String orderId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: [orderId],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return _mapToOrder(maps.first);
  }

  Future<int> updateOrder(Order order) async {
    final db = await database;
    return await db.update(
      'orders',
      _orderToMap(order),
      where: 'id = ?',
      whereArgs: [order.id],
    );
  }

  Future<int> deleteOrder(String orderId) async {
    final db = await database;
    return await db.delete(
      'orders',
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }

  Future<void> deleteAllOrders() async {
    final db = await database;
    await db.delete('orders');
  }

  Map<String, dynamic> _orderToMap(Order order) {
    return {
      'id': order.id,
      'courierId': order.courierId,
      'status': order.status.name,
      'pickupAddress': order.pickupAddress,
      'pickupLatitude': order.pickupLocation.latitude,
      'pickupLongitude': order.pickupLocation.longitude,
      'pickupContact': order.pickupContact,
      'pickupNotes': order.pickupNotes,
      'pickupWindowStart': order.pickupWindowStart.toIso8601String(),
      'pickupWindowEnd': order.pickupWindowEnd.toIso8601String(),
      'dropoffAddress': order.dropoffAddress,
      'dropoffLatitude': order.dropoffLocation.latitude,
      'dropoffLongitude': order.dropoffLocation.longitude,
      'dropoffContact': order.dropoffContact,
      'dropoffNotes': order.dropoffNotes,
      'dropoffWindowStart': order.dropoffWindowStart.toIso8601String(),
      'dropoffWindowEnd': order.dropoffWindowEnd.toIso8601String(),
      'pickedUpAt': order.pickedUpAt?.toIso8601String(),
      'pickedUpLatitude': order.pickedUpLocation?.latitude,
      'pickedUpLongitude': order.pickedUpLocation?.longitude,
      'pickupPhotoUrl': order.pickupPhotoUrl,
      'pickupBarcode': order.pickupBarcode,
      'deliveredAt': order.deliveredAt?.toIso8601String(),
      'deliveredLatitude': order.deliveredLocation?.latitude,
      'deliveredLongitude': order.deliveredLocation?.longitude,
      'deliveryPhotoUrl': order.deliveryPhotoUrl,
      'deliverySignature': order.deliverySignature,
      'deliveryPin': order.deliveryPin,
      'failureReason': order.failureReason,
      'failureComment': order.failureComment,
      'failurePhotoUrl': order.failurePhotoUrl,
      'isSynced': order.isSynced ? 1 : 0,
      'createdAt': order.createdAt.toIso8601String(),
      'updatedAt': order.updatedAt.toIso8601String(),
    };
  }

  Order _mapToOrder(Map<String, dynamic> map) {
    return Order(
      id: map['id'],
      courierId: map['courierId'],
      status: OrderStatus.values.firstWhere((e) => e.name == map['status']),
      pickupAddress: map['pickupAddress'],
      pickupLocation: Location(
        latitude: map['pickupLatitude'],
        longitude: map['pickupLongitude'],
        timestamp: DateTime.parse(map['createdAt']),
      ),
      pickupContact: map['pickupContact'],
      pickupNotes: map['pickupNotes'],
      pickupWindowStart: DateTime.parse(map['pickupWindowStart']),
      pickupWindowEnd: DateTime.parse(map['pickupWindowEnd']),
      dropoffAddress: map['dropoffAddress'],
      dropoffLocation: Location(
        latitude: map['dropoffLatitude'],
        longitude: map['dropoffLongitude'],
        timestamp: DateTime.parse(map['createdAt']),
      ),
      dropoffContact: map['dropoffContact'],
      dropoffNotes: map['dropoffNotes'],
      dropoffWindowStart: DateTime.parse(map['dropoffWindowStart']),
      dropoffWindowEnd: DateTime.parse(map['dropoffWindowEnd']),
      pickedUpAt: map['pickedUpAt'] != null ? DateTime.parse(map['pickedUpAt']) : null,
      pickedUpLocation: map['pickedUpLatitude'] != null && map['pickedUpLongitude'] != null
          ? Location(
              latitude: map['pickedUpLatitude'],
              longitude: map['pickedUpLongitude'],
              timestamp: DateTime.parse(map['pickedUpAt']),
            )
          : null,
      pickupPhotoUrl: map['pickupPhotoUrl'],
      pickupBarcode: map['pickupBarcode'],
      deliveredAt: map['deliveredAt'] != null ? DateTime.parse(map['deliveredAt']) : null,
      deliveredLocation: map['deliveredLatitude'] != null && map['deliveredLongitude'] != null
          ? Location(
              latitude: map['deliveredLatitude'],
              longitude: map['deliveredLongitude'],
              timestamp: DateTime.parse(map['deliveredAt']),
            )
          : null,
      deliveryPhotoUrl: map['deliveryPhotoUrl'],
      deliverySignature: map['deliverySignature'],
      deliveryPin: map['deliveryPin'],
      failureReason: map['failureReason'],
      failureComment: map['failureComment'],
      failurePhotoUrl: map['failurePhotoUrl'],
      isSynced: map['isSynced'] == 1,
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
    );
  }

  /// Вставить моковые данные для тестирования
  Future<void> insertMockData() async {
    final now = DateTime.now();

    final mockOrders = [
      // Заказ 1: Новый заказ (assigned)
      Order(
        id: 'order-001',
        courierId: 'courier_001',
        status: OrderStatus.assigned,
        pickupAddress: 'ТЦ Vefa Center, пр. Чуй, 155',
        pickupLocation: Location(latitude: 42.8746, longitude: 74.6074, timestamp: now),
        pickupContact: '+996 555 123 456 (Магазин "Электроника")',
        pickupNotes: 'Вход с главного входа, 2 этаж. Упаковка в фирменном пакете.',
        pickupWindowStart: now.add(const Duration(hours: 1)),
        pickupWindowEnd: now.add(const Duration(hours: 2)),
        dropoffAddress: 'БЦ Максимум, ул. Московская, 62',
        dropoffLocation: Location(latitude: 42.8765, longitude: 74.6123, timestamp: now),
        dropoffContact: '+996 555 987 654 (Айгуль)',
        dropoffNotes: 'Офис 305, домофон 305, код 1234. Позвонить за 10 минут.',
        dropoffWindowStart: now.add(const Duration(hours: 2)),
        dropoffWindowEnd: now.add(const Duration(hours: 3)),
        createdAt: now.subtract(const Duration(hours: 1)),
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),

      // Заказ 2: Забран, везем к получателю (pickedUp)
      Order(
        id: 'order-002',
        courierId: 'courier_001',
        status: OrderStatus.pickedUp,
        pickupAddress: 'Ошский базар, ул. Ибраимова',
        pickupLocation: Location(latitude: 42.8520, longitude: 74.6240, timestamp: now),
        pickupContact: '+996 555 222 333 (Азамат)',
        pickupNotes: 'Главный вход, ряд 15. 3 коробки с фруктами.',
        pickupWindowStart: now.subtract(const Duration(minutes: 30)),
        pickupWindowEnd: now.add(const Duration(minutes: 30)),
        dropoffAddress: 'мкр. Асанбай, ул. Ахунбаева, 112',
        dropoffLocation: Location(latitude: 42.8320, longitude: 74.6280, timestamp: now),
        dropoffContact: '+996 555 555 666 (Гульнара Жумабаевна)',
        dropoffNotes: 'Подъезд 3, квартира 45, этаж 12. Лифт работает.',
        dropoffWindowStart: now.add(const Duration(hours: 1)),
        dropoffWindowEnd: now.add(const Duration(hours: 2)),
        pickedUpAt: now.subtract(const Duration(minutes: 15)),
        pickedUpLocation: Location(
          latitude: 42.8520,
          longitude: 74.6240,
          timestamp: now.subtract(const Duration(minutes: 15)),
        ),
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(minutes: 15)),
      ),

      // Заказ 3: Новый заказ (assigned)
      Order(
        id: 'order-003',
        courierId: 'courier_001',
        status: OrderStatus.assigned,
        pickupAddress: 'Bishkek Park, ул. Ибраимова, 115',
        pickupLocation: Location(latitude: 42.8536, longitude: 74.6320, timestamp: now),
        pickupContact: '+996 555 888 999 (Ресторан "Фудкорт")',
        pickupNotes: 'Ресепшн на 1 этаже. Заказ горячий, везти аккуратно.',
        pickupWindowStart: now.add(const Duration(hours: 2)),
        pickupWindowEnd: now.add(const Duration(hours: 3)),
        dropoffAddress: 'КРСУ, ул. Киевская, 44',
        dropoffLocation: Location(latitude: 42.8485, longitude: 74.6158, timestamp: now),
        dropoffContact: '+996 555 444 555 (Бектур)',
        dropoffNotes: 'Главный корпус, вахта. Студент ждет возле входа.',
        dropoffWindowStart: now.add(const Duration(hours: 3)),
        dropoffWindowEnd: now.add(const Duration(hours: 4)),
        createdAt: now.subtract(const Duration(minutes: 30)),
        updatedAt: now.subtract(const Duration(minutes: 30)),
      ),

      // Заказ 4: В пути к забору (onWayToPickup)
      Order(
        id: 'order-004',
        courierId: 'courier_001',
        status: OrderStatus.onWayToPickup,
        pickupAddress: 'Супермаркет Народный, мкр. Джал, 40/1',
        pickupLocation: Location(latitude: 42.8225, longitude: 74.6305, timestamp: now),
        pickupContact: '+996 555 111 222 (Магазин)',
        pickupNotes: 'Зеленое здание, главный вход. Документы на груз готовы.',
        pickupWindowStart: now.add(const Duration(minutes: 45)),
        pickupWindowEnd: now.add(const Duration(hours: 1, minutes: 45)),
        dropoffAddress: 'мкр. Восток-5, ул. Ахунбаева, 67',
        dropoffLocation: Location(latitude: 42.8665, longitude: 74.6385, timestamp: now),
        dropoffContact: '+996 555 333 444 (Нурлан)',
        dropoffNotes: 'Подъезд 1, квартира 8. Домофон работает.',
        dropoffWindowStart: now.add(const Duration(hours: 2)),
        dropoffWindowEnd: now.add(const Duration(hours: 3)),
        createdAt: now.subtract(const Duration(minutes: 45)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
      ),

      // Заказ 5: Новый срочный заказ (assigned)
      Order(
        id: 'order-005',
        courierId: 'courier_001',
        status: OrderStatus.assigned,
        pickupAddress: 'Аптека "Фармация", ул. Токтогула, 90',
        pickupLocation: Location(latitude: 42.8765, longitude: 74.6050, timestamp: now),
        pickupContact: '+996 555 777 888 (Аптека)',
        pickupNotes: 'СРОЧНО! Лекарства, хранить при комнатной температуре.',
        pickupWindowStart: now.add(const Duration(minutes: 20)),
        pickupWindowEnd: now.add(const Duration(minutes: 40)),
        dropoffAddress: 'мкр. Джал, ул. Турусбекова, 109/1',
        dropoffLocation: Location(latitude: 42.8225, longitude: 74.6312, timestamp: now),
        dropoffContact: '+996 555 999 000 (Салтанат)',
        dropoffNotes: 'Подъезд 2, квартира 28. Человек болеет, оставить у двери.',
        dropoffWindowStart: now.add(const Duration(minutes: 50)),
        dropoffWindowEnd: now.add(const Duration(hours: 1, minutes: 20)),
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 5)),
      ),

      // Заказ 6: В пути к доставке (onWayToDropoff)
      Order(
        id: 'order-006',
        courierId: 'courier_001',
        status: OrderStatus.onWayToDropoff,
        pickupAddress: 'ТЦ "Дордой Плаза", ул. Ибраимова, 67',
        pickupLocation: Location(latitude: 42.8660, longitude: 74.6130, timestamp: now),
        pickupContact: '+996 555 123 789 (Магазин одежды)',
        pickupNotes: 'Большая упаковка с одеждой',
        pickupWindowStart: now.subtract(const Duration(hours: 1)),
        pickupWindowEnd: now.subtract(const Duration(minutes: 30)),
        dropoffAddress: 'мкр. Кок-Жар, ул. Жукеева-Пудовкина, 77/1',
        dropoffLocation: Location(latitude: 42.8125, longitude: 74.5525, timestamp: now),
        dropoffContact: '+996 555 456 789 (Жибек)',
        dropoffNotes: 'Подъезд 4, квартира 67, 8 этаж',
        dropoffWindowStart: now.add(const Duration(minutes: 30)),
        dropoffWindowEnd: now.add(const Duration(hours: 1, minutes: 30)),
        pickedUpAt: now.subtract(const Duration(minutes: 20)),
        pickedUpLocation: Location(
          latitude: 42.8660,
          longitude: 74.6130,
          timestamp: now.subtract(const Duration(minutes: 20)),
        ),
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(minutes: 20)),
      ),

      // Заказ 7: Новый заказ (assigned) - книги
      Order(
        id: 'order-007',
        courierId: 'courier_001',
        status: OrderStatus.assigned,
        pickupAddress: 'Книжный магазин "Раритет", ул. Исанова, 42',
        pickupLocation: Location(latitude: 42.8705, longitude: 74.6025, timestamp: now),
        pickupContact: '+996 555 321 654 (Книжный)',
        pickupNotes: '5 учебников в коробке, хрупкое',
        pickupWindowStart: now.add(const Duration(hours: 3)),
        pickupWindowEnd: now.add(const Duration(hours: 4)),
        dropoffAddress: 'БГУ, корпус 2, ул. Фрунзе, 547',
        dropoffLocation: Location(latitude: 42.8695, longitude: 74.6175, timestamp: now),
        dropoffContact: '+996 555 654 321 (Эмиль)',
        dropoffNotes: 'Оставить на вахте 2 корпуса, студент заберет сам',
        dropoffWindowStart: now.add(const Duration(hours: 4)),
        dropoffWindowEnd: now.add(const Duration(hours: 5)),
        createdAt: now.subtract(const Duration(minutes: 15)),
        updatedAt: now.subtract(const Duration(minutes: 15)),
      ),

      // Заказ 8: Забран (pickedUp) - цветы
      Order(
        id: 'order-008',
        courierId: 'courier_001',
        status: OrderStatus.pickedUp,
        pickupAddress: 'Цветочный салон "Роза", пр. Манаса, 34',
        pickupLocation: Location(latitude: 42.8765, longitude: 74.6060, timestamp: now),
        pickupContact: '+996 555 111 333 (Салон)',
        pickupNotes: 'Букет цветов, держать вертикально!',
        pickupWindowStart: now.subtract(const Duration(minutes: 40)),
        pickupWindowEnd: now.subtract(const Duration(minutes: 10)),
        dropoffAddress: 'Ресторан "Навруз", ул. Абдрахманова, 170',
        dropoffLocation: Location(latitude: 42.8810, longitude: 74.6085, timestamp: now),
        dropoffContact: '+996 555 222 444 (Администратор ресторана)',
        dropoffNotes: 'Доставка к 18:00, день рождения. Аккуратно!',
        dropoffWindowStart: now.add(const Duration(minutes: 20)),
        dropoffWindowEnd: now.add(const Duration(minutes: 50)),
        pickedUpAt: now.subtract(const Duration(minutes: 8)),
        pickedUpLocation: Location(
          latitude: 42.8765,
          longitude: 74.6060,
          timestamp: now.subtract(const Duration(minutes: 8)),
        ),
        createdAt: now.subtract(const Duration(hours: 1, minutes: 20)),
        updatedAt: now.subtract(const Duration(minutes: 8)),
      ),
    ];

    for (final order in mockOrders) {
      await insertOrder(order);
    }
  }
}