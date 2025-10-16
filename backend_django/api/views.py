from django.shortcuts import render
from django.contrib.auth import authenticate, login, logout
from django.utils import timezone
from django.views.decorators.csrf import csrf_exempt
from django.utils.decorators import method_decorator
from rest_framework import viewsets, status
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.authentication import SessionAuthentication
from .models import User, Location, Courier, CourierDocument, Warehouse, CourierStatus, Order, PackageBatch, RouteStop, CourierWorkPlan, Issue


class CsrfExemptSessionAuthentication(SessionAuthentication):
    def enforce_csrf(self, request):
        return  # To not perform the csrf check previously happening
from .serializers import (
    UserSerializer, LocationSerializer, CourierSerializer, CourierDocumentSerializer, WarehouseSerializer,
    CourierStatusSerializer, OrderSerializer, PackageBatchSerializer, RouteStopSerializer, CourierWorkPlanSerializer,
    IssueSerializer
)


@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def login_view(request):
    username = request.data.get('username')
    password = request.data.get('password')

    user = authenticate(request, username=username, password=password)
    if user is not None:
        login(request, user)
        return Response({
            'id': user.id,
            'username': user.username,
            'email': user.email,
            'role': user.role,
            'firstName': user.first_name,
            'lastName': user.last_name,
        })
    return Response({'error': 'Invalid credentials'}, status=status.HTTP_401_UNAUTHORIZED)


@api_view(['POST'])
def logout_view(request):
    logout(request)
    return Response({'message': 'Logged out successfully'})


@api_view(['GET'])
def current_user_view(request):
    if request.user.is_authenticated:
        return Response({
            'id': request.user.id,
            'username': request.user.username,
            'email': request.user.email,
            'role': request.user.role,
            'firstName': request.user.first_name,
            'lastName': request.user.last_name,
        })
    return Response({'error': 'Not authenticated'}, status=status.HTTP_401_UNAUTHORIZED)


class CourierViewSet(viewsets.ModelViewSet):
    queryset = Courier.objects.all()
    serializer_class = CourierSerializer
    permission_classes = [AllowAny]

    @action(detail=True, methods=['get'], url_path='status')
    def get_status(self, request, pk=None):
        """Получить статус курьера"""
        try:
            courier = User.objects.get(id=pk, role='courier')
            status_obj, created = CourierStatus.objects.get_or_create(courier=courier)
            return Response(CourierStatusSerializer(status_obj).data)
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)

    @action(detail=True, methods=['get'], url_path='work-plan')
    def get_work_plan(self, request, pk=None):
        """Получить план работы курьера"""
        try:
            courier = User.objects.get(id=pk, role='courier')
            work_plan, created = CourierWorkPlan.objects.get_or_create(
                courier=courier,
                date=timezone.now().date()
            )
            return Response(CourierWorkPlanSerializer(work_plan).data)
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)

    @action(detail=True, methods=['post'], url_path='shift/start')
    def start_shift(self, request, pk=None):
        """Начать смену курьера"""
        try:
            courier = User.objects.get(id=pk, role='courier')
            status_obj, created = CourierStatus.objects.get_or_create(courier=courier)
            status_obj.shift_status = 'online'
            status_obj.shift_start = timezone.now()
            status_obj.save()
            return Response(CourierStatusSerializer(status_obj).data)
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)

    @action(detail=True, methods=['post'], url_path='shift/end')
    def end_shift(self, request, pk=None):
        """Закончить смену курьера"""
        try:
            courier = User.objects.get(id=pk, role='courier')

            # Проверяем наличие активных заказов
            active_orders = Order.objects.filter(
                courier=courier
            ).exclude(
                status__in=['delivered', 'failed', 'cancelled']
            )

            if active_orders.exists():
                active_count = active_orders.count()
                return Response({
                    'error': 'Невозможно закончить смену',
                    'message': f'У вас есть {active_count} активных заказов. Завершите все заказы перед окончанием смены.',
                    'active_orders_count': active_count
                }, status=status.HTTP_400_BAD_REQUEST)

            status_obj = CourierStatus.objects.get(courier=courier)
            status_obj.shift_status = 'offline'
            status_obj.shift_end = timezone.now()
            status_obj.save()
            return Response(CourierStatusSerializer(status_obj).data)
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)
        except CourierStatus.DoesNotExist:
            return Response({'error': 'Courier status not found'}, status=status.HTTP_404_NOT_FOUND)


class WarehouseViewSet(viewsets.ModelViewSet):
    queryset = Warehouse.objects.all()
    serializer_class = WarehouseSerializer


class PackageBatchViewSet(viewsets.ModelViewSet):
    queryset = PackageBatch.objects.all()
    serializer_class = PackageBatchSerializer


class CourierDocumentViewSet(viewsets.ModelViewSet):
    queryset = CourierDocument.objects.all()
    serializer_class = CourierDocumentSerializer

    def get_queryset(self):
        queryset = CourierDocument.objects.all()
        courier_id = self.request.query_params.get('courier', None)
        if courier_id is not None:
            queryset = queryset.filter(courier_id=courier_id)
        return queryset


class CourierStatusViewSet(viewsets.ModelViewSet):
    queryset = CourierStatus.objects.all()
    serializer_class = CourierStatusSerializer

    @action(detail=False, methods=['post'])
    def start_shift(self, request):
        courier = request.user
        status_obj, created = CourierStatus.objects.get_or_create(courier=courier)
        status_obj.shift_status = 'online'
        status_obj.shift_start = timezone.now()
        status_obj.save()
        return Response(CourierStatusSerializer(status_obj).data)

    @action(detail=False, methods=['post'])
    def end_shift(self, request):
        courier = request.user
        status_obj = CourierStatus.objects.get(courier=courier)
        status_obj.shift_status = 'offline'
        status_obj.shift_end = timezone.now()
        status_obj.save()
        return Response(CourierStatusSerializer(status_obj).data)

    @action(detail=False, methods=['post'])
    def update_location(self, request):
        courier = request.user
        lat = request.data.get('latitude')
        lon = request.data.get('longitude')

        location = Location.objects.create(latitude=lat, longitude=lon)
        status_obj = CourierStatus.objects.get(courier=courier)
        status_obj.current_location = location
        status_obj.save()
        return Response(CourierStatusSerializer(status_obj).data)

    @action(detail=False, methods=['post'], url_path='heartbeat')
    def heartbeat(self, request):
        """Обновить last_seen_at для отслеживания онлайн статуса курьера"""
        courier_id = request.data.get('courier_id')

        if not courier_id:
            return Response({'error': 'Courier ID required'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            courier_user = User.objects.get(id=courier_id, role='courier')
            courier_profile = Courier.objects.filter(user=courier_user).first()

            if courier_profile:
                courier_profile.last_seen_at = timezone.now()

                # Опционально обновляем геолокацию если передана
                lat = request.data.get('latitude')
                lng = request.data.get('longitude')
                if lat and lng:
                    courier_profile.current_lat = float(lat)
                    courier_profile.current_lng = float(lng)

                courier_profile.save()

                return Response({
                    'status': 'ok',
                    'last_seen_at': courier_profile.last_seen_at,
                    'is_online': True
                })
            else:
                return Response({'error': 'Courier profile not found'}, status=status.HTTP_404_NOT_FOUND)
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)


class OrderViewSet(viewsets.ModelViewSet):
    queryset = Order.objects.all()
    serializer_class = OrderSerializer
    permission_classes = [AllowAny]
    authentication_classes = [CsrfExemptSessionAuthentication]

    def get_queryset(self):
        """Фильтруем заказы: админ видит все, курьер - только свои назначенные"""
        user = self.request.user
        queryset = Order.objects.all()

        # Фильтр по courier_id из query параметров
        courier_id = self.request.query_params.get('courier_id')

        if user.is_authenticated and user.role == 'admin':
            # Админ видит все заказы (или фильтрует по courier_id если передан)
            if courier_id:
                queryset = queryset.filter(courier_id=courier_id)
            return queryset
        else:
            # Курьер видит только свои заказы (назначенные ему)
            if courier_id:
                queryset = queryset.filter(courier_id=courier_id)
            return queryset

    @action(detail=False, methods=['get'])
    def active(self, request):
        courier = request.user
        orders = Order.objects.filter(
            courier=courier,
            status__in=['assigned_to_courier', 'with_courier', 'in_delivery'],
            is_scanned=True  # Показываем только отсканированные заказы
        )
        return Response(OrderSerializer(orders, many=True).data)

    @action(detail=True, methods=['post'])
    def assign(self, request, pk=None):
        """Назначить курьера на заказ"""
        # Получаем заказ напрямую, игнорируя фильтры get_queryset
        try:
            order = Order.objects.get(pk=pk)
        except Order.DoesNotExist:
            return Response({'error': 'Заказ не найден'}, status=status.HTTP_404_NOT_FOUND)

        courier_id = request.data.get('courier_id')

        print(f"=== ASSIGN REQUEST ===")
        print(f"Order ID: {order.id}, Tracking: {order.tracking_number}")
        print(f"is_scanned: {order.is_scanned}")
        print(f"Current courier: {order.courier_id}")
        print(f"New Courier ID: {courier_id}")
        print(f"=====================")

        # Проверяем, что заказ активирован (отсканирован)
        if not order.is_scanned:
            return Response(
                {'error': 'Посылка не отсканирована. Сначала отсканируйте посылку через "Добавить" или активируйте её.'},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Проверяем, не назначен ли заказ уже другому курьеру
        if order.courier_id is not None:
            if str(order.courier_id) == str(courier_id):
                return Response(
                    {'error': 'Этот заказ уже назначен этому курьеру'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            else:
                courier_name = order.courier.get_full_name() or order.courier.username
                return Response(
                    {'error': f'Этот заказ уже назначен курьеру: {courier_name}'},
                    status=status.HTTP_400_BAD_REQUEST
                )

        try:
            courier = User.objects.get(id=courier_id, role='courier')
            order.courier = courier
            order.status = 'assigned_to_courier'
            order.assigned_to_courier_at = timezone.now()
            order.save()
            return Response(OrderSerializer(order).data)
        except User.DoesNotExist:
            return Response({'error': 'Курьер не найден'}, status=status.HTTP_404_NOT_FOUND)
        except Exception as e:
            return Response({'error': f'Ошибка назначения: {str(e)}'}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    @action(detail=False, methods=['post'])
    def add_by_qr(self, request):
        """Активация или добавление заказа по QR-коду посылки (для админа)"""
        tracking_number = request.data.get('tracking_number')

        if not tracking_number:
            return Response({'error': 'Tracking number required'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            # Проверяем, существует ли уже заказ
            order = Order.objects.filter(tracking_number=tracking_number).first()

            if order:
                # Если заказ существует - активируем его
                if not order.is_scanned:
                    order.is_scanned = True
                    order.scanned_at = timezone.now()
                    order.save()
                    return Response(OrderSerializer(order).data, status=status.HTTP_200_OK)
                else:
                    # Заказ уже активирован
                    return Response(OrderSerializer(order).data, status=status.HTTP_200_OK)

            # Если заказ не существует - создаем новый
            warehouse = Warehouse.objects.first()
            if not warehouse:
                return Response({'error': 'No warehouse found'}, status=status.HTTP_400_BAD_REQUEST)

            order = Order.objects.create(
                tracking_number=tracking_number,
                warehouse=warehouse,
                status='created',
                recipient_name='',
                recipient_phone='',
                dropoff_address='',
                region='',
                is_scanned=True,  # Отмечаем как отсканированный
                scanned_at=timezone.now(),  # Сохраняем время сканирования
            )

            return Response(OrderSerializer(order).data, status=status.HTTP_201_CREATED)
        except Exception as e:
            return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    @action(detail=True, methods=['get'])
    def qr_code(self, request, pk=None):
        """Получить QR-код заказа"""
        order = self.get_object()

        if not order.qr_code:
            return Response({'error': 'QR code not generated'}, status=status.HTTP_404_NOT_FOUND)

        # Возвращаем URL QR-кода
        qr_url = request.build_absolute_uri(order.qr_code.url)
        return Response({
            'qr_code_url': qr_url,
            'tracking_number': order.tracking_number
        })

    @action(detail=False, methods=['post'])
    def find_by_qr(self, request):
        """
        Сканирование QR-кода курьером для активации заказа.
        Логика:
        - Курьер может активировать только заказы, которые назначены ему (status='assigned_to_courier')
        - После сканирования статус меняется на 'with_courier' (у курьера)
        - Если заказ не назначен этому курьеру - возвращается ошибка
        """
        print(f"=== FIND_BY_QR REQUEST ===")
        print(f"Request data: {request.data}")

        tracking_number = request.data.get('tracking_number')
        courier_id = request.data.get('courier_id')

        print(f"tracking_number: {tracking_number}")
        print(f"courier_id: {courier_id}")
        print(f"=========================")

        if not tracking_number:
            return Response({'error': 'Tracking number required'}, status=status.HTTP_400_BAD_REQUEST)

        if not courier_id:
            return Response({'error': 'Courier ID required'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            # Ищем заказ по tracking_number
            order = Order.objects.get(tracking_number=tracking_number)

            # Проверяем, что заказ назначен этому курьеру
            if order.courier_id != int(courier_id):
                return Response({
                    'error': 'Ошибка: данный товар не назначен вам. Обратитесь к администратору.'
                }, status=status.HTTP_403_FORBIDDEN)

            # Проверяем, что заказ ещё не активирован курьером
            if order.status in ['with_courier', 'in_delivery', 'delivered', 'cancelled']:
                return Response({
                    'error': f'Заказ уже обработан. Текущий статус: {order.get_status_display()}'
                }, status=status.HTTP_400_BAD_REQUEST)

            # Активируем заказ - курьер подтверждает получение
            # Принимаем заказы в статусах: created, at_warehouse, sorted, assigned_to_courier
            order.status = 'with_courier'
            order.courier_accepted_at = timezone.now()

            # Отмечаем как отсканированный курьером
            if not order.is_scanned:
                order.is_scanned = True
                order.scanned_at = timezone.now()

            order.save()

            # Возвращаем информацию о заказе
            return Response(OrderSerializer(order).data, status=status.HTTP_200_OK)

        except Order.DoesNotExist:
            return Response(
                {'error': f'Заказ с номером {tracking_number} не найден'},
                status=status.HTTP_404_NOT_FOUND
            )
        except Exception as e:
            return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    @action(detail=False, methods=['post'])
    def scan_qr(self, request):
        """Сканирование QR-кода заказа курьером"""
        tracking_number = request.data.get('tracking_number')
        courier = request.user

        if not tracking_number:
            return Response({'error': 'Tracking number required'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            order = Order.objects.get(tracking_number=tracking_number)

            # Проверка что заказ назначен этому курьеру
            if order.courier != courier:
                return Response({'error': 'Order not assigned to you'}, status=status.HTTP_403_FORBIDDEN)

            # Проверка статуса - должен быть assigned_to_courier
            if order.status != 'assigned_to_courier':
                return Response({'error': 'Order already scanned or not ready'}, status=status.HTTP_400_BAD_REQUEST)

            # Активация заказа
            order.status = 'with_courier'
            order.courier_accepted_at = timezone.now()
            order.save()

            return Response(OrderSerializer(order).data)
        except Order.DoesNotExist:
            return Response({'error': 'Order not found'}, status=status.HTTP_404_NOT_FOUND)

    @action(detail=True, methods=['post'])
    def mark_picked_up(self, request, pk=None):
        order = self.get_object()
        order.status = 'with_courier'
        order.courier_accepted_at = timezone.now()
        order.save()
        return Response(OrderSerializer(order).data)

    @action(detail=True, methods=['post'])
    def mark_delivered(self, request, pk=None):
        order = self.get_object()
        order.status = 'delivered'
        order.delivered_at = timezone.now()
        order.save()

        # Update courier stats
        if order.courier:
            courier_status, _ = CourierStatus.objects.get_or_create(courier=order.courier)
            courier_status.today_delivered += 1
            courier_status.save()

        return Response(OrderSerializer(order).data)

    @action(detail=True, methods=['post'], url_path='fail')
    def fail_order(self, request, pk=None):
        """Курьер отмечает заказ как проблемный - создается Issue для админа"""
        order = self.get_object()
        reason = request.data.get('reason')
        comment = request.data.get('comment')
        photo_url = request.data.get('photo_url')

        if not reason:
            return Response({'error': 'Reason is required'}, status=status.HTTP_400_BAD_REQUEST)

        # Получаем ID курьера из запроса или из заказа
        courier_id = request.data.get('courier_id') or (order.courier.id if order.courier else None)

        if not courier_id:
            return Response({'error': 'Courier not identified'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            courier = User.objects.get(id=courier_id, role='courier')
        except User.DoesNotExist:
            return Response({'error': 'Courier not found'}, status=status.HTTP_404_NOT_FOUND)

        # Создаем Issue
        issue = Issue.objects.create(
            order=order,
            courier=courier,
            reason=reason,
            comment=comment,
            photo_url=photo_url,
            status='pending'
        )

        # Меняем статус заказа на failed
        order.status = 'failed'
        order.save()

        return Response({
            'message': 'Issue created successfully',
            'issue_id': issue.id,
            'order': OrderSerializer(order).data
        }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([AllowAny])
def metrics_dashboard(request):
    """Получить метрики для dashboard"""
    orders = Order.objects.all()

    kpi = {
        'total': orders.count(),
        'at_warehouse': orders.filter(status__in=['created', 'at_warehouse', 'sorted']).count(),
        'assigned': orders.filter(status='assigned_to_courier').count(),
        'pickup': orders.filter(status='assigned_to_courier').count(),
        'in_transit': orders.filter(status__in=['with_courier', 'in_delivery']).count(),
        'delivered': orders.filter(status='delivered').count(),
        'cancelled': orders.filter(status='cancelled').count(),
    }

    return Response({'kpi': kpi})


class IssueViewSet(viewsets.ModelViewSet):
    queryset = Issue.objects.all()
    serializer_class = IssueSerializer
    permission_classes = [AllowAny]
    authentication_classes = [CsrfExemptSessionAuthentication]

    def get_queryset(self):
        """Фильтруем: админ видит все, курьер - только свои"""
        queryset = Issue.objects.all()
        status_filter = self.request.query_params.get('status')

        if status_filter:
            queryset = queryset.filter(status=status_filter)

        return queryset.order_by('-created_at')

    @action(detail=True, methods=['post'])
    def resolve(self, request, pk=None):
        """Админ решает проблему"""
        issue = self.get_object()
        admin_comment = request.data.get('admin_comment')
        resolution = request.data.get('resolution')  # 'resolved' or 'rejected'

        if resolution not in ['resolved', 'rejected']:
            return Response({'error': 'Invalid resolution'}, status=status.HTTP_400_BAD_REQUEST)

        issue.status = resolution
        issue.admin_comment = admin_comment
        issue.resolved_by = request.user if request.user.is_authenticated else None
        issue.resolved_at = timezone.now()
        issue.save()

        # Если админ подтверждает отмену - заказ остается failed
        # Если отклоняет - возвращаем заказ в предыдущий статус
        if resolution == 'rejected':
            order = issue.order
            order.status = 'with_courier'  # Возвращаем курьеру
            order.save()

        return Response(IssueSerializer(issue).data)


# HTML Admin Views
def admin_dashboard(request):
    if not request.user.is_authenticated or request.user.role != 'admin':
        return render(request, 'admin/login.html')

    orders = Order.objects.all()
    couriers = User.objects.filter(role='courier')

    context = {
        'orders': orders,
        'couriers': couriers,
        'pending_orders': orders.filter(status__in=['created', 'at_warehouse']).count(),
        'active_orders': orders.filter(status__in=['assigned_to_courier', 'with_courier', 'in_delivery']).count(),
        'delivered_orders': orders.filter(status='delivered').count(),
    }
    return render(request, 'admin/dashboard.html', context)
