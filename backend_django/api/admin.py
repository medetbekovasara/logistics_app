from django.contrib import admin
from .models import User, Location, Courier, CourierDocument, Warehouse, CourierStatus, Order, PackageBatch, RouteStop, CourierWorkPlan


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ['username', 'email', 'role', 'first_name', 'last_name']
    list_filter = ['role']
    search_fields = ['username', 'email', 'first_name', 'last_name']


@admin.register(Location)
class LocationAdmin(admin.ModelAdmin):
    list_display = ['id', 'latitude', 'longitude', 'address', 'created_at']
    search_fields = ['address']


class CourierDocumentInline(admin.TabularInline):
    model = CourierDocument
    extra = 1
    fields = ['document_type', 'file', 'description', 'uploaded_at']
    readonly_fields = ['uploaded_at']


@admin.register(Courier)
class CourierAdmin(admin.ModelAdmin):
    list_display = ['id', 'full_name', 'phone_number', 'status', 'rating', 'vehicle_type', 'is_active']
    list_filter = ['status', 'vehicle_type', 'is_active', 'verified_at']
    search_fields = ['full_name', 'phone_number', 'email', 'id_number', 'passport_number']
    readonly_fields = ['created_at', 'updated_at', 'last_seen_at', 'last_delivery_at']
    inlines = [CourierDocumentInline]
    fieldsets = (
        ('Основная информация', {
            'fields': ('user', 'full_name', 'phone_number', 'email', 'photo_url', 'region_area')
        }),
        ('Транспорт', {
            'fields': ('vehicle_type', 'license_plate')
        }),
        ('Статус', {
            'fields': ('is_active', 'verified_at', 'status')
        }),
        ('Геолокация', {
            'fields': ('current_lat', 'current_lng', 'last_seen_at', 'speed_kmh', 'battery_level')
        }),
        ('Статистика', {
            'fields': ('total_orders', 'successful_deliveries', 'failed_deliveries', 'rating', 'average_delivery_time', 'last_delivery_at')
        }),
        ('Документы', {
            'fields': ('passport_number', 'id_number', 'driver_license_number', 'verified_by_admin')
        }),
        ('Технические данные', {
            'fields': ('device_id', 'fcm_token', 'apns_token', 'app_version', 'last_ip', 'session_token'),
            'classes': ('collapse',)
        }),
        ('Системные данные', {
            'fields': ('created_at', 'updated_at')
        }),
    )


@admin.register(CourierDocument)
class CourierDocumentAdmin(admin.ModelAdmin):
    list_display = ['id', 'courier', 'document_type', 'file', 'uploaded_at']
    list_filter = ['document_type', 'uploaded_at']
    search_fields = ['courier__full_name', 'description']
    readonly_fields = ['uploaded_at']


@admin.register(Warehouse)
class WarehouseAdmin(admin.ModelAdmin):
    list_display = ['id', 'name', 'address', 'manager', 'is_active', 'created_at']
    list_filter = ['is_active']
    search_fields = ['name', 'address']


@admin.register(CourierStatus)
class CourierStatusAdmin(admin.ModelAdmin):
    list_display = ['courier', 'shift_status', 'today_delivered', 'today_total', 'updated_at']
    list_filter = ['shift_status']


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = ['tracking_number', 'recipient_name', 'status', 'is_urgent', 'warehouse', 'courier', 'region', 'created_at']
    list_filter = ['status', 'is_urgent', 'warehouse', 'region', 'created_at']
    search_fields = ['tracking_number', 'recipient_name', 'recipient_phone', 'dropoff_address']
    readonly_fields = ['tracking_number', 'qr_code', 'created_at', 'updated_at']


@admin.register(PackageBatch)
class PackageBatchAdmin(admin.ModelAdmin):
    list_display = ['batch_number', 'warehouse', 'courier', 'region', 'is_handed_over', 'is_accepted', 'created_at']
    list_filter = ['warehouse', 'is_handed_over', 'is_accepted', 'created_at']
    search_fields = ['batch_number', 'region']
    readonly_fields = ['batch_number', 'qr_code', 'created_at']


@admin.register(RouteStop)
class RouteStopAdmin(admin.ModelAdmin):
    list_display = ['order', 'stop_type', 'sequence', 'completed']
    list_filter = ['stop_type', 'completed']


@admin.register(CourierWorkPlan)
class CourierWorkPlanAdmin(admin.ModelAdmin):
    list_display = ['courier', 'date', 'total_orders', 'completed_orders', 'distance_km', 'working_hours']
    list_filter = ['date']
