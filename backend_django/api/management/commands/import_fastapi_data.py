from django.core.management.base import BaseCommand
from api.models import User, Location, CourierStatus, Order
from datetime import datetime
from django.utils import timezone


class Command(BaseCommand):
    help = 'Import data from FastAPI structure to Django'

    def handle(self, *args, **options):
        now = timezone.now()

        # Создаем админа
        admin, created = User.objects.get_or_create(
            username='admin',
            defaults={
                'email': 'admin@test.com',
                'first_name': 'Админ',
                'last_name': '',
                'role': 'admin',
                'is_staff': True,
                'is_superuser': True,
            }
        )
        if created:
            admin.set_password('admin123')
            admin.save()
            self.stdout.write(self.style.SUCCESS('Created admin: admin@test.com / admin123'))

        # Создаем курьеров
        courier1, created = User.objects.get_or_create(
            username='courier1',
            defaults={
                'email': 'courier1@test.com',
                'first_name': 'Айбек',
                'last_name': 'Токтогулов',
                'role': 'courier',
                'phone': '+996555111111',
            }
        )
        if created:
            courier1.set_password('password123')
            courier1.save()
            self.stdout.write(self.style.SUCCESS('Created courier1: courier1@test.com / password123'))

            # Создаем статус курьера 1
            CourierStatus.objects.create(
                courier=courier1,
                shift_status='offline',
                current_location=Location.objects.create(
                    latitude=42.8746,
                    longitude=74.6074
                ),
                today_delivered=0,
                today_total=0
            )

        courier2, created = User.objects.get_or_create(
            username='courier2',
            defaults={
                'email': 'courier2@test.com',
                'first_name': 'Бермет',
                'last_name': 'Асанова',
                'role': 'courier',
                'phone': '+996555222222',
            }
        )
        if created:
            courier2.set_password('password123')
            courier2.save()
            self.stdout.write(self.style.SUCCESS('Created courier2: courier2@test.com / password123'))

            # Создаем статус курьера 2
            CourierStatus.objects.create(
                courier=courier2,
                shift_status='offline',
                current_location=Location.objects.create(
                    latitude=42.8705,
                    longitude=74.6025
                ),
                today_delivered=0,
                today_total=0
            )

        # Создаем заказы из FastAPI
        orders_data = [
            {
                'sender': 'Манго',
                'pickup_address': 'ТЦ Vefa Center, пр. Чуй, 155',
                'pickup_lat': 42.876512,
                'pickup_lon': 74.606766,
                'dropoff_address': 'БЦ Максимум, ул. Московская, 62',
                'dropoff_lat': 42.875897,
                'dropoff_lon': 74.612389,
                'recipient_name': 'Азамат Исаков',
                'recipient_phone': '+996555123001',
            },
            {
                'sender': 'Osh Bazaar',
                'pickup_address': 'Ошский базар, ул. Байтик Баатыра',
                'pickup_lat': 42.853844,
                'pickup_lon': 74.623847,
                'dropoff_address': 'Аламедин-1, мкр. 12',
                'dropoff_lat': 42.868432,
                'dropoff_lon': 74.589123,
                'recipient_name': 'Гульнара Токтосунова',
                'recipient_phone': '+996555123002',
            },
            {
                'sender': 'Zara',
                'pickup_address': 'ТЦ Дордой Плаза, пр. Чуй',
                'pickup_lat': 42.877234,
                'pickup_lon': 74.604567,
                'dropoff_address': 'Асанбай, мкр. 7',
                'dropoff_lat': 42.845123,
                'dropoff_lon': 74.635234,
                'recipient_name': 'Нурбек Жумабаев',
                'recipient_phone': '+996555123003',
            },
            {
                'sender': 'H&M',
                'pickup_address': 'Asia Mall, ул. Киевская, 129/1',
                'pickup_lat': 42.870456,
                'pickup_lon': 74.602123,
                'dropoff_address': '12 микрорайон, д. 45',
                'dropoff_lat': 42.882234,
                'dropoff_lon': 74.618567,
                'recipient_name': 'Жаныл Бекова',
                'recipient_phone': '+996555123004',
            },
            {
                'sender': 'Sulpak',
                'pickup_address': 'ТЦ Bishkek Park, пр. Манас',
                'pickup_lat': 42.874567,
                'pickup_lon': 74.614890,
                'dropoff_address': 'Арча-Бешик, ул. Ахунбаева',
                'dropoff_lat': 42.830123,
                'dropoff_lon': 74.620456,
                'recipient_name': 'Эркин Молдокулов',
                'recipient_phone': '+996555123005',
            },
            {
                'sender': 'LC Waikiki',
                'pickup_address': 'ТЦ Гум, пр. Чуй, 155',
                'pickup_lat': 42.876345,
                'pickup_lon': 74.607234,
                'dropoff_address': 'Джал, мкр. 9',
                'dropoff_lat': 42.835678,
                'dropoff_lon': 74.568123,
                'recipient_name': 'Айгерим Садыкова',
                'recipient_phone': '+996555123006',
                'notes': 'Позвонить за 15 минут до приезда',
            },
            {
                'sender': 'Beta Stores',
                'pickup_address': 'Beta Stores, ул. Абдрахманова',
                'pickup_lat': 42.872123,
                'pickup_lon': 74.609876,
                'dropoff_address': 'Политех, общежитие №3',
                'dropoff_lat': 42.838234,
                'dropoff_lon': 74.612345,
                'recipient_name': 'Талант Усенов',
                'recipient_phone': '+996555123007',
                'notes': 'Хрупкое! Осторожно!',
            },
            {
                'sender': 'Mega',
                'pickup_address': 'Мега, ТЦ, ул. Ахунбаева',
                'pickup_lat': 42.8250,
                'pickup_lon': 74.6250,
                'dropoff_address': 'Восток-5, д. 12',
                'dropoff_lat': 42.8900,
                'dropoff_lon': 74.6400,
                'recipient_name': 'Динара Акматова',
                'recipient_phone': '+996555123008',
            },
        ]

        for idx, order_data in enumerate(orders_data, 1):
            # Создаем локации
            pickup_loc = Location.objects.create(
                latitude=order_data['pickup_lat'],
                longitude=order_data['pickup_lon'],
                address=order_data['pickup_address']
            )

            dropoff_loc = Location.objects.create(
                latitude=order_data['dropoff_lat'],
                longitude=order_data['dropoff_lon'],
                address=order_data['dropoff_address']
            )

            # Создаем заказ
            Order.objects.create(
                status='pending',
                pickup_location=pickup_loc,
                pickup_address=order_data['pickup_address'],
                pickup_contact=order_data['sender'],
                pickup_notes=order_data.get('notes', ''),
                dropoff_location=dropoff_loc,
                dropoff_address=order_data['dropoff_address'],
                dropoff_contact=order_data['recipient_name'],
                dropoff_notes='',
                package_description=f'Посылка от {order_data["sender"]}',
                weight=1.0
            )

            self.stdout.write(f'Created order {idx}: {order_data["sender"]} -> {order_data["recipient_name"]}')

        self.stdout.write(self.style.SUCCESS(f'\nSuccessfully imported {len(orders_data)} orders!'))
        self.stdout.write(self.style.SUCCESS('\nCredentials:'))
        self.stdout.write('Admin: admin@test.com / admin123')
        self.stdout.write('Courier1: courier1@test.com / password123')
        self.stdout.write('Courier2: courier2@test.com / password123')
