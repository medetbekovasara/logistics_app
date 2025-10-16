from rest_framework import serializers
from django.utils import timezone
from datetime import timedelta
from .models import User, Location, Courier, CourierDocument, Warehouse, CourierStatus, Order, PackageBatch, RouteStop, CourierWorkPlan, Issue


class LocationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Location
        fields = ['id', 'latitude', 'longitude', 'address', 'created_at']


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'first_name', 'last_name', 'role', 'phone']


class CourierDocumentSerializer(serializers.ModelSerializer):
    file_url = serializers.SerializerMethodField()

    class Meta:
        model = CourierDocument
        fields = ['id', 'courier', 'document_type', 'file', 'file_url', 'description', 'uploaded_at']
        read_only_fields = ['uploaded_at']

    def get_file_url(self, obj):
        request = self.context.get('request')
        if obj.file and hasattr(obj.file, 'url'):
            if request is not None:
                return request.build_absolute_uri(obj.file.url)
            return obj.file.url
        return None


class CourierSerializer(serializers.ModelSerializer):
    user_info = UserSerializer(source='user', read_only=True)
    documents = CourierDocumentSerializer(many=True, read_only=True)
    is_online = serializers.SerializerMethodField()

    class Meta:
        model = Courier
        fields = [
            'id', 'user', 'user_info', 'full_name', 'phone_number', 'email', 'photo_url',
            'vehicle_type', 'license_plate', 'region_area',
            'is_active', 'verified_at', 'created_at', 'updated_at',
            'current_lat', 'current_lng', 'last_seen_at', 'status', 'speed_kmh', 'battery_level',
            'total_orders', 'successful_deliveries', 'failed_deliveries', 'rating',
            'last_delivery_at', 'average_delivery_time',
            'passport_number', 'id_number', 'driver_license_number', 'verified_by_admin',
            'device_id', 'fcm_token', 'apns_token', 'app_version', 'last_ip', 'session_token',
            'documents', 'is_online'
        ]
        read_only_fields = ['created_at', 'updated_at', 'last_seen_at', 'last_delivery_at']

    def get_is_online(self, obj):
        """Определяем онлайн статус курьера по last_seen_at (в пределах 5 минут)"""
        if obj.last_seen_at:
            # Курьер онлайн если last_seen_at был в последние 5 минут
            time_threshold = timezone.now() - timedelta(minutes=5)
            return obj.last_seen_at >= time_threshold
        return False


class WarehouseSerializer(serializers.ModelSerializer):
    location = LocationSerializer(read_only=True)
    manager_name = serializers.CharField(source='manager.get_full_name', read_only=True, allow_null=True)

    class Meta:
        model = Warehouse
        fields = ['id', 'name', 'address', 'location', 'manager', 'manager_name', 'is_active', 'created_at', 'updated_at']
        read_only_fields = ['created_at', 'updated_at']


class CourierStatusSerializer(serializers.ModelSerializer):
    current_location = LocationSerializer(read_only=True)

    class Meta:
        model = CourierStatus
        fields = [
            'id', 'courier', 'shift_status', 'current_location',
            'shift_start', 'shift_end', 'today_delivered', 'today_total', 'updated_at'
        ]


class RouteStopSerializer(serializers.ModelSerializer):
    location = LocationSerializer(read_only=True)

    class Meta:
        model = RouteStop
        fields = ['id', 'order', 'stop_type', 'location', 'sequence', 'completed', 'completed_at']


class PackageBatchSerializer(serializers.ModelSerializer):
    warehouse_name = serializers.CharField(source='warehouse.name', read_only=True)
    courier_name = serializers.CharField(source='courier.get_full_name', read_only=True, allow_null=True)
    qr_code_url = serializers.SerializerMethodField()
    orders_count = serializers.SerializerMethodField()

    class Meta:
        model = PackageBatch
        fields = [
            'id', 'batch_number', 'qr_code', 'qr_code_url',
            'warehouse', 'warehouse_name', 'courier', 'courier_name', 'region',
            'created_by', 'is_handed_over', 'is_accepted',
            'created_at', 'handed_over_at', 'accepted_at',
            'orders_count'
        ]
        read_only_fields = ['batch_number', 'qr_code', 'created_at']

    def get_qr_code_url(self, obj):
        request = self.context.get('request')
        if obj.qr_code and hasattr(obj.qr_code, 'url'):
            if request is not None:
                return request.build_absolute_uri(obj.qr_code.url)
            return obj.qr_code.url
        return None

    def get_orders_count(self, obj):
        return obj.orders.count()


class OrderSerializer(serializers.ModelSerializer):
    dropoff_location = LocationSerializer(read_only=True)
    courier_name = serializers.CharField(source='courier.get_full_name', read_only=True, allow_null=True)
    warehouse_name = serializers.CharField(source='warehouse.name', read_only=True, allow_null=True)
    qr_code_url = serializers.SerializerMethodField()
    courier_is_online = serializers.SerializerMethodField()

    class Meta:
        model = Order
        fields = [
            'id', 'tracking_number', 'qr_code', 'qr_code_url',
            'warehouse', 'warehouse_name', 'batch', 'courier', 'courier_name', 'courier_is_online',
            'status', 'region',
            'recipient_name', 'recipient_phone', 'dropoff_address', 'dropoff_location',
            'delivery_notes', 'package_description', 'weight', 'dimensions',
            'created_at', 'updated_at', 'arrived_at_warehouse_at', 'sorted_at',
            'assigned_to_courier_at', 'courier_accepted_at', 'delivered_at'
        ]
        read_only_fields = ['tracking_number', 'qr_code', 'created_at', 'updated_at']

    def get_qr_code_url(self, obj):
        request = self.context.get('request')
        if obj.qr_code and hasattr(obj.qr_code, 'url'):
            if request is not None:
                return request.build_absolute_uri(obj.qr_code.url)
            return obj.qr_code.url
        return None

    def get_courier_is_online(self, obj):
        """Определяем онлайн статус курьера по last_seen_at (в пределах 5 минут)"""
        if not obj.courier:
            return False

        try:
            courier_profile = Courier.objects.filter(user=obj.courier).first()
            if courier_profile and courier_profile.last_seen_at:
                # Курьер онлайн если last_seen_at был в последние 5 минут
                time_threshold = timezone.now() - timedelta(minutes=5)
                return courier_profile.last_seen_at >= time_threshold
        except Exception:
            pass

        return False


class CourierWorkPlanSerializer(serializers.ModelSerializer):
    courier = UserSerializer(read_only=True)

    class Meta:
        model = CourierWorkPlan
        fields = [
            'id', 'courier', 'date', 'total_orders', 'completed_orders',
            'distance_km', 'working_hours', 'created_at', 'updated_at'
        ]


class IssueSerializer(serializers.ModelSerializer):
    order_tracking = serializers.CharField(source='order.tracking_number', read_only=True)
    courier_name = serializers.CharField(source='courier.get_full_name', read_only=True)
    resolved_by_name = serializers.CharField(source='resolved_by.get_full_name', read_only=True, allow_null=True)
    order = OrderSerializer(read_only=True)
    order_id = serializers.IntegerField(write_only=True)
    courier_id = serializers.IntegerField(write_only=True)

    class Meta:
        model = Issue
        fields = [
            'id', 'order', 'order_id', 'order_tracking', 'courier', 'courier_id', 'courier_name',
            'reason', 'comment', 'photo_url', 'status', 'admin_comment',
            'resolved_by', 'resolved_by_name', 'created_at', 'updated_at', 'resolved_at'
        ]
        read_only_fields = ['created_at', 'updated_at', 'resolved_at']
