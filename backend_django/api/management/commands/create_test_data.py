from django.core.management.base import BaseCommand
from api.models import User, Location, CourierStatus, Order


class Command(BaseCommand):
    help = 'Create test data for the logistics app'

    def handle(self, *args, **options):
        # Create admin user
        admin, created = User.objects.get_or_create(
            username='admin',
            defaults={
                'email': 'admin@logistics.kg',
                'first_name': 'Admin',
                'last_name': 'User',
                'role': 'admin',
                'is_staff': True,
                'is_superuser': True,
            }
        )
        if created:
            admin.set_password('admin123')
            admin.save()
            self.stdout.write(self.style.SUCCESS('Created admin user: admin/admin123'))

        # Create courier user
        courier, created = User.objects.get_or_create(
            username='courier1',
            defaults={
                'email': 'courier1@logistics.kg',
                'first_name': 'Алихан',
                'last_name': 'Курманов',
                'role': 'courier',
                'phone': '+996555123456',
            }
        )
        if created:
            courier.set_password('courier123')
            courier.save()
            self.stdout.write(self.style.SUCCESS('Created courier: courier1/courier123'))

            # Create courier status
            CourierStatus.objects.create(
                courier=courier,
                shift_status='offline',
                today_delivered=0,
                today_total=0
            )

        # Create test locations and orders
        pickup_loc = Location.objects.create(
            latitude=42.8746,
            longitude=74.6074,
            address='г. Бишкек, ул. Киевская 123'
        )

        dropoff_loc = Location.objects.create(
            latitude=42.8806,
            longitude=74.5944,
            address='г. Бишкек, пр. Чуй 265'
        )

        # Create test order
        Order.objects.create(
            courier=courier,
            status='assigned',
            pickup_location=pickup_loc,
            pickup_address='г. Бишкек, ул. Киевская 123',
            pickup_contact='+996555111222',
            pickup_notes='Офис на 3 этаже',
            dropoff_location=dropoff_loc,
            dropoff_address='г. Бишкек, пр. Чуй 265',
            dropoff_contact='+996555333444',
            dropoff_notes='Оставить на ресепшене',
            package_description='Документы',
            weight=0.5
        )

        self.stdout.write(self.style.SUCCESS('Created test order'))
        self.stdout.write(self.style.SUCCESS('Test data created successfully!'))
