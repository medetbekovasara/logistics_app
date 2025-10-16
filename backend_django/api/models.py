from django.db import models
from django.contrib.auth.models import AbstractUser
from django.utils import timezone
import uuid
import qrcode
from io import BytesIO
from django.core.files import File


class User(AbstractUser):
    ROLE_CHOICES = [
        ('admin', 'Admin'),
        ('courier', 'Courier'),
    ]
    role = models.CharField(max_length=10, choices=ROLE_CHOICES, default='courier')
    phone = models.CharField(max_length=20, blank=True)

    class Meta:
        db_table = 'users'


class Location(models.Model):
    latitude = models.FloatField()
    longitude = models.FloatField()
    address = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'locations'


class Courier(models.Model):
    """Полная модель курьера с всеми необходимыми данными"""

    # 1. Основные данные (идентификация)
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='courier_profile')
    full_name = models.CharField(max_length=255)
    phone_number = models.CharField(max_length=20)
    email = models.EmailField(blank=True, null=True)
    photo_url = models.URLField(blank=True, null=True)

    VEHICLE_TYPE_CHOICES = [
        ('car', 'Автомобиль'),
        ('bike', 'Мотоцикл'),
        ('bicycle', 'Велосипед'),
        ('foot', 'Пешком'),
    ]
    vehicle_type = models.CharField(max_length=20, choices=VEHICLE_TYPE_CHOICES, default='car')
    license_plate = models.CharField(max_length=20, blank=True, null=True)
    region_area = models.CharField(max_length=255, blank=True, null=True)

    # 2. Учётные и служебные данные
    is_active = models.BooleanField(default=True)
    verified_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    # 3. Геолокация и статус
    current_lat = models.FloatField(null=True, blank=True)
    current_lng = models.FloatField(null=True, blank=True)
    last_seen_at = models.DateTimeField(null=True, blank=True)

    STATUS_CHOICES = [
        ('OFFLINE', 'Оффлайн'),
        ('FREE', 'Свободен'),
        ('IN_ROUTE', 'В пути'),
        ('DELIVERING', 'Доставляет'),
    ]
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='OFFLINE')

    speed_kmh = models.FloatField(null=True, blank=True)
    battery_level = models.IntegerField(null=True, blank=True)

    # 4. Рабочие показатели и статистика
    total_orders = models.IntegerField(default=0)
    successful_deliveries = models.IntegerField(default=0)
    failed_deliveries = models.IntegerField(default=0)
    rating = models.FloatField(default=5.0)
    last_delivery_at = models.DateTimeField(null=True, blank=True)
    average_delivery_time = models.FloatField(null=True, blank=True, help_text='В минутах')

    # 5. Документы (для верификации)
    passport_number = models.CharField(max_length=50, blank=True, null=True)
    id_number = models.CharField(max_length=50, blank=True, null=True)
    driver_license_number = models.CharField(max_length=50, blank=True, null=True)
    verified_by_admin = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='verified_couriers'
    )

    # 6. Технические поля
    device_id = models.CharField(max_length=255, blank=True, null=True)
    fcm_token = models.TextField(blank=True, null=True)
    apns_token = models.TextField(blank=True, null=True)
    app_version = models.CharField(max_length=50, blank=True, null=True)
    last_ip = models.GenericIPAddressField(null=True, blank=True)
    session_token = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'couriers'
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.full_name} ({self.phone_number})"


class CourierDocument(models.Model):
    """Модель для хранения документов курьера (фото и файлы)"""

    DOCUMENT_TYPE_CHOICES = [
        ('passport', 'Паспорт'),
        ('id_card', 'ID карта'),
        ('driver_license', 'Водительское удостоверение'),
        ('vehicle_registration', 'Регистрация ТС'),
        ('other', 'Другое'),
    ]

    courier = models.ForeignKey(Courier, on_delete=models.CASCADE, related_name='documents')
    document_type = models.CharField(max_length=30, choices=DOCUMENT_TYPE_CHOICES)
    file = models.FileField(upload_to='courier_documents/%Y/%m/%d/')
    description = models.CharField(max_length=255, blank=True, null=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'courier_documents'
        ordering = ['-uploaded_at']

    def __str__(self):
        return f"{self.courier.full_name} - {self.get_document_type_display()}"


class Warehouse(models.Model):
    """Модель склада"""
    name = models.CharField(max_length=255)
    address = models.TextField()
    location = models.ForeignKey(Location, on_delete=models.SET_NULL, null=True, blank=True)
    manager = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name='managed_warehouses')
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'warehouses'
        ordering = ['name']

    def __str__(self):
        return self.name


class CourierStatus(models.Model):
    """Устаревшая модель - оставлена для обратной совместимости"""
    SHIFT_STATUS_CHOICES = [
        ('offline', 'Offline'),
        ('online', 'Online'),
    ]

    courier = models.OneToOneField(User, on_delete=models.CASCADE, related_name='courier_status')
    shift_status = models.CharField(max_length=10, choices=SHIFT_STATUS_CHOICES, default='offline')
    current_location = models.ForeignKey(Location, on_delete=models.SET_NULL, null=True, blank=True)
    shift_start = models.DateTimeField(null=True, blank=True)
    shift_end = models.DateTimeField(null=True, blank=True)
    today_delivered = models.IntegerField(default=0)
    today_total = models.IntegerField(default=0)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'courier_statuses'


class Order(models.Model):
    """Заказ - основная единица доставки"""
    STATUS_CHOICES = [
        ('created', 'Создан'),                      # Заказ только создан
        ('at_warehouse', 'На складе'),              # Посылка прибыла на склад
        ('sorted', 'Отсортирован'),                 # Посылка отсортирована по району
        ('assigned_to_courier', 'Назначен курьеру'), # Передан курьеру через QR
        ('with_courier', 'У курьера'),              # Курьер принял через QR
        ('in_delivery', 'В доставке'),              # Курьер в пути
        ('delivered', 'Доставлен'),                 # Доставлен клиенту
        ('cancelled', 'Отменен'),
    ]

    # Основная информация
    tracking_number = models.CharField(max_length=50, unique=True, editable=False, null=True, blank=True)
    qr_code = models.ImageField(upload_to='order_qr_codes/', blank=True, null=True)

    # Склад и курьер
    warehouse = models.ForeignKey('Warehouse', on_delete=models.SET_NULL, null=True, blank=True, related_name='orders')
    batch = models.ForeignKey('PackageBatch', on_delete=models.SET_NULL, null=True, blank=True, related_name='orders', help_text='Партия, в которую включена посылка')
    courier = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name='orders')
    status = models.CharField(max_length=30, choices=STATUS_CHOICES, default='created')
    region = models.CharField(max_length=100, blank=True, help_text='Район доставки для сортировки')

    # Информация о получателе
    recipient_name = models.CharField(max_length=255, null=True, blank=True)
    recipient_phone = models.CharField(max_length=20, null=True, blank=True)
    dropoff_address = models.TextField(null=True, blank=True)
    dropoff_location = models.ForeignKey(Location, on_delete=models.CASCADE, related_name='dropoff_orders', null=True, blank=True)
    delivery_notes = models.TextField(blank=True)

    # Информация о посылке
    package_description = models.TextField(blank=True)
    weight = models.FloatField(null=True, blank=True, help_text='Вес в кг')
    dimensions = models.CharField(max_length=100, blank=True, help_text='Размеры (ДхШхВ)')
    is_urgent = models.BooleanField(default=False, help_text='Срочный/критичный заказ')
    urgent_deadline = models.DateTimeField(null=True, blank=True, help_text='Крайний срок доставки для срочного заказа')

    # Активация заказа
    is_scanned = models.BooleanField(default=False, help_text='Отсканирован ли QR-код посылки администратором')
    scanned_at = models.DateTimeField(null=True, blank=True, help_text='Время сканирования QR-кода')

    # Временные метки
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    arrived_at_warehouse_at = models.DateTimeField(null=True, blank=True)
    sorted_at = models.DateTimeField(null=True, blank=True)
    assigned_to_courier_at = models.DateTimeField(null=True, blank=True)
    courier_accepted_at = models.DateTimeField(null=True, blank=True)
    delivered_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'orders'
        ordering = ['-created_at']

    def save(self, *args, **kwargs):
        if not self.tracking_number:
            self.tracking_number = f"ORD{uuid.uuid4().hex[:12].upper()}"

        # Генерируем QR-код при создании заказа
        if not self.qr_code:
            qr = qrcode.QRCode(version=1, box_size=10, border=5)
            qr.add_data(self.tracking_number)
            qr.make(fit=True)
            img = qr.make_image(fill_color="black", back_color="white")

            buffer = BytesIO()
            img.save(buffer, format='PNG')
            file_name = f'order_{self.tracking_number}.png'
            self.qr_code.save(file_name, File(buffer), save=False)
            buffer.close()

        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.tracking_number} - {self.recipient_name}"


class PackageBatch(models.Model):
    """Партия посылок для передачи курьеру"""
    batch_number = models.CharField(max_length=50, unique=True, editable=False)
    qr_code = models.ImageField(upload_to='batch_qr_codes/', blank=True, null=True)

    warehouse = models.ForeignKey(Warehouse, on_delete=models.CASCADE, related_name='batches')
    courier = models.ForeignKey(User, on_delete=models.CASCADE, related_name='package_batches')
    region = models.CharField(max_length=100, help_text='Район доставки')

    # Статусы
    created_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, related_name='created_batches')
    is_handed_over = models.BooleanField(default=False, help_text='Передана курьеру администратором')
    is_accepted = models.BooleanField(default=False, help_text='Принята курьером через QR')

    # Временные метки
    created_at = models.DateTimeField(auto_now_add=True)
    handed_over_at = models.DateTimeField(null=True, blank=True)
    accepted_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'package_batches'
        ordering = ['-created_at']

    def save(self, *args, **kwargs):
        if not self.batch_number:
            self.batch_number = f"BATCH{uuid.uuid4().hex[:10].upper()}"

        # Генерируем QR-код для партии
        if not self.qr_code:
            qr = qrcode.QRCode(version=1, box_size=10, border=5)
            qr.add_data(f"BATCH:{self.batch_number}")
            qr.make(fit=True)
            img = qr.make_image(fill_color="black", back_color="white")

            buffer = BytesIO()
            img.save(buffer, format='PNG')
            file_name = f'batch_{self.batch_number}.png'
            self.qr_code.save(file_name, File(buffer), save=False)
            buffer.close()

        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.batch_number} - {self.courier.get_full_name() if self.courier else 'Не назначен'}"


class RouteStop(models.Model):
    STOP_TYPE_CHOICES = [
        ('pickup', 'Pickup'),
        ('dropoff', 'Dropoff'),
    ]

    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name='route_stops')
    stop_type = models.CharField(max_length=10, choices=STOP_TYPE_CHOICES)
    location = models.ForeignKey(Location, on_delete=models.CASCADE)
    sequence = models.IntegerField()
    completed = models.BooleanField(default=False)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'route_stops'
        ordering = ['sequence']


class CourierWorkPlan(models.Model):
    courier = models.ForeignKey(User, on_delete=models.CASCADE, related_name='work_plans')
    date = models.DateField()
    total_orders = models.IntegerField(default=0)
    completed_orders = models.IntegerField(default=0)
    distance_km = models.FloatField(default=0)
    working_hours = models.FloatField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'courier_work_plans'
        unique_together = ['courier', 'date']


class Issue(models.Model):
    """Проблемы с заказами, созданные курьерами"""
    STATUS_CHOICES = [
        ('pending', 'Ожидает рассмотрения'),
        ('in_review', 'На рассмотрении'),
        ('resolved', 'Решено'),
        ('rejected', 'Отклонено'),
    ]

    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name='issues')
    courier = models.ForeignKey(User, on_delete=models.CASCADE, related_name='reported_issues')
    reason = models.CharField(max_length=255)
    comment = models.TextField(blank=True, null=True)
    photo_url = models.URLField(blank=True, null=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    admin_comment = models.TextField(blank=True, null=True)
    resolved_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, blank=True, related_name='resolved_issues')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    resolved_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'issues'
        ordering = ['-created_at']

    def __str__(self):
        return f"Issue #{self.id} - Order #{self.order.id} - {self.status}"
