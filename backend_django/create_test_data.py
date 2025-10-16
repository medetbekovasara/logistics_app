#!/usr/bin/env python
"""
Скрипт для создания тестовых данных
"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'logistics_backend.settings')
django.setup()

from api.models import User, Location, Order, Warehouse, Courier
from django.utils import timezone

def create_test_data():
    print("Создание тестовых данных...")

    # Создаем администратора
    admin, created = User.objects.get_or_create(
        username='admin',
        defaults={
            'email': 'admin@example.com',
            'role': 'admin',
            'first_name': 'Admin',
            'last_name': 'User',
        }
    )
    if created:
        admin.set_password('admin123')
        admin.save()
        print(f"✓ Создан администратор: {admin.username} (пароль: admin123)")
    else:
        print(f"✓ Администратор уже существует: {admin.username}")

    # Создаем курьеров
    couriers_data = [
        {'username': 'courier1', 'first_name': 'Иван', 'last_name': 'Петров', 'phone': '+996555123456'},
        {'username': 'courier2', 'first_name': 'Анна', 'last_name': 'Сидорова', 'phone': '+996555234567'},
        {'username': 'courier3', 'first_name': 'Марат', 'last_name': 'Алиев', 'phone': '+996555345678'},
    ]

    courier_users = []
    for courier_data in couriers_data:
        user, created = User.objects.get_or_create(
            username=courier_data['username'],
            defaults={
                'email': f"{courier_data['username']}@example.com",
                'role': 'courier',
                'first_name': courier_data['first_name'],
                'last_name': courier_data['last_name'],
                'phone': courier_data['phone'],
            }
        )
        if created:
            user.set_password('courier123')
            user.save()
            print(f"✓ Создан курьер: {user.username} (пароль: courier123)")
        else:
            print(f"✓ Курьер уже существует: {user.username}")

        # Создаем профиль курьера
        courier_profile, created = Courier.objects.get_or_create(
            user=user,
            defaults={
                'full_name': f"{courier_data['first_name']} {courier_data['last_name']}",
                'phone_number': courier_data['phone'],
                'vehicle_type': 'car',
                'status': 'FREE',
                'current_lat': 42.8746,
                'current_lng': 74.5698,
            }
        )
        if created:
            print(f"  ✓ Создан профиль курьера: {courier_profile.full_name}")

        courier_users.append(user)

    # Создаем склад
    location, _ = Location.objects.get_or_create(
        latitude=42.8746,
        longitude=74.5698,
        defaults={'address': 'Бишкек, ул. Ибраимова 103'}
    )

    warehouse, created = Warehouse.objects.get_or_create(
        name='Главный склад',
        defaults={
            'address': 'Бишкек, ул. Ибраимова 103',
            'location': location,
            'manager': admin,
        }
    )
    if created:
        print(f"✓ Создан склад: {warehouse.name}")
    else:
        print(f"✓ Склад уже существует: {warehouse.name}")

    # Создаем заказы
    orders_data = [
        {
            'recipient_name': 'Айгуль Токтогулова',
            'recipient_phone': '+996701234567',
            'dropoff_address': 'Бишкек, мкр. Джал, д. 23, кв. 45',
            'status': 'at_warehouse',
            'region': 'Джал',
            'weight': 2.5,
            'lat': 42.8654,
            'lng': 74.5830,
        },
        {
            'recipient_name': 'Бакыт Осмонов',
            'recipient_phone': '+996702345678',
            'dropoff_address': 'Бишкек, мкр. Восток-5, д. 12, кв. 87',
            'status': 'sorted',
            'region': 'Восток-5',
            'weight': 1.8,
            'lat': 42.8782,
            'lng': 74.6245,
        },
        {
            'recipient_name': 'Гульнара Асанова',
            'recipient_phone': '+996703456789',
            'dropoff_address': 'Бишкек, ул. Турусбекова 109/1, оф. 23',
            'status': 'assigned_to_courier',
            'region': 'Центр',
            'weight': 0.8,
            'lat': 42.8746,
            'lng': 74.5698,
            'courier': courier_users[0],
        },
        {
            'recipient_name': 'Данияр Исаков',
            'recipient_phone': '+996704567890',
            'dropoff_address': 'Бишкек, мкр. Кок-Жар, д. 45, кв. 12',
            'status': 'with_courier',
            'region': 'Кок-Жар',
            'weight': 3.2,
            'lat': 42.8456,
            'lng': 74.5234,
            'courier': courier_users[1],
        },
        {
            'recipient_name': 'Эльмира Жумабаева',
            'recipient_phone': '+996705678901',
            'dropoff_address': 'Бишкек, мкр. Асанбай, д. 78, кв. 34',
            'status': 'in_delivery',
            'region': 'Асанбай',
            'weight': 1.5,
            'lat': 42.8912,
            'lng': 74.5456,
            'courier': courier_users[2],
        },
        {
            'recipient_name': 'Жаныбек Касымов',
            'recipient_phone': '+996706789012',
            'dropoff_address': 'Бишкек, ул. Ахунбаева 127, д. 5',
            'status': 'delivered',
            'region': 'Центр',
            'weight': 2.1,
            'lat': 42.8698,
            'lng': 74.5823,
            'courier': courier_users[0],
        },
    ]

    for order_data in orders_data:
        # Создаем локацию доставки
        dropoff_location, _ = Location.objects.get_or_create(
            latitude=order_data['lat'],
            longitude=order_data['lng'],
            defaults={'address': order_data['dropoff_address']}
        )

        # Создаем заказ
        order, created = Order.objects.get_or_create(
            recipient_phone=order_data['recipient_phone'],
            defaults={
                'recipient_name': order_data['recipient_name'],
                'dropoff_address': order_data['dropoff_address'],
                'dropoff_location': dropoff_location,
                'status': order_data['status'],
                'region': order_data['region'],
                'weight': order_data['weight'],
                'warehouse': warehouse,
                'courier': order_data.get('courier'),
                'package_description': 'Тестовая посылка',
            }
        )

        if created:
            print(f"✓ Создан заказ {order.tracking_number}: {order.recipient_name} - {order.status}")
        else:
            print(f"✓ Заказ уже существует: {order.tracking_number}")

    print("\n✅ Все тестовые данные созданы!")
    print("\n📋 Учетные данные:")
    print("   Администратор: admin / admin123")
    print("   Курьеры: courier1, courier2, courier3 / courier123")
    print("\n🌐 Frontend: http://localhost:3000")
    print("🔧 Backend API: http://localhost:8000/api")
    print("🔐 Django Admin: http://localhost:8000/admin")

if __name__ == '__main__':
    create_test_data()
