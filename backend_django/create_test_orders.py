#!/usr/bin/env python
"""Скрипт для создания тестовых заказов с QR-кодами"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'logistics_backend.settings')
django.setup()

from api.models import Order, Location, Warehouse, User
from django.utils import timezone

# Создаем склад
warehouse, created = Warehouse.objects.get_or_create(
    name='Главный склад',
    defaults={
        'address': 'г. Бишкек, ул. Киевская 1',
        'is_active': True
    }
)
print(f"Склад: {warehouse.name} {'создан' if created else 'уже существует'}")

# Получаем или создаем локацию
location, _ = Location.objects.get_or_create(
    latitude=42.8746,
    longitude=74.5698,
    defaults={'address': 'Бишкек, Центр'}
)

# Районы Бишкека
regions = [
    'Ленинский район',
    'Октябрьский район',
    'Первомайский район',
    'Свердловский район'
]

# Имена получателей
recipients = [
    ('Алиев Айбек', '+996 700 123 456'),
    ('Бекова Айгуль', '+996 701 234 567'),
    ('Исаков Нурбек', '+996 702 345 678'),
    ('Токтомушева Гульнара', '+996 703 456 789'),
    ('Жумабаев Эрмек', '+996 704 567 890'),
    ('Садыкова Назира', '+996 705 678 901'),
    ('Турсунов Улан', '+996 706 789 012'),
    ('Омурова Аида', '+996 707 890 123'),
    ('Кадыров Санжар', '+996 708 901 234'),
    ('Мамбетова Айжан', '+996 709 012 345'),
]

# Адреса доставки
addresses = [
    'мкр. Асанбай, 23-4-12',
    'ул. Чуй, 154, офис 301',
    'мкр. Джал, 15-1-45',
    'ул. Московская, 89, кв. 67',
    'мкр. Тунгуч, 7-2-23',
    'ул. Фрунзе, 234, кв. 12',
    'мкр. Аламедин-1, 34-3-56',
    'ул. Манаса, 45, офис 210',
    'мкр. Кок-Жар, 12-1-78',
    'ул. Ибраимова, 67, кв. 34'
]

# Описания посылок
packages = [
    ('Электроника (смартфон)', 0.5, '20x15x5'),
    ('Одежда', 1.2, '40x30x15'),
    ('Книги', 2.5, '30x25x20'),
    ('Косметика', 0.3, '15x10x10'),
    ('Обувь', 1.0, '35x25x15'),
    ('Детские игрушки', 0.8, '30x20x20'),
    ('Продукты питания', 3.0, '40x30x25'),
    ('Документы', 0.1, '35x25x2'),
    ('Бытовая техника', 5.0, '50x40x30'),
    ('Аксессуары', 0.4, '25x20x10')
]

print("\nСоздаю тестовые заказы...")

# Удаляем старые тестовые заказы
Order.objects.all().delete()
Location.objects.filter(address__contains='Бишкек').delete()

orders_created = 0
for i in range(20):
    recipient_name, recipient_phone = recipients[i % len(recipients)]
    address = addresses[i % len(addresses)]
    region = regions[i % len(regions)]
    package_desc, weight, dimensions = packages[i % len(packages)]

    # Варьируем статусы
    statuses = ['created', 'at_warehouse', 'sorted']
    status = statuses[i % len(statuses)]

    # Создаем уникальную локацию для каждого заказа с разными координатами
    import random
    delivery_location = Location.objects.create(
        latitude=42.8746 + random.uniform(-0.08, 0.08),
        longitude=74.5698 + random.uniform(-0.08, 0.08),
        address=f"{address}, {region}, Бишкек"
    )

    order = Order.objects.create(
        warehouse=warehouse,
        region=region,
        status=status,
        recipient_name=recipient_name,
        recipient_phone=recipient_phone,
        dropoff_address=f"{address}, {region}",
        dropoff_location=delivery_location,
        package_description=package_desc,
        weight=weight,
        dimensions=dimensions,
        delivery_notes=f"Доставка в {region}"
    )

    orders_created += 1
    print(f"✓ Заказ {order.tracking_number}: {recipient_name} - {package_desc} ({status})")

print(f"\n✅ Создано {orders_created} заказов!")
print(f"📦 Склад: {warehouse.name}")
print(f"🏢 Районы: {', '.join(regions)}")
