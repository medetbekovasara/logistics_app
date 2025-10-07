from fastapi import FastAPI, HTTPException, Depends, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime, timedelta
from enum import Enum
from pathlib import Path
import uvicorn
import asyncio

app = FastAPI(title="Logistics API", version="1.0.0")

# CORS middleware для доступа из Flutter приложения
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Модели данных
class UserRole(str, Enum):
    ADMIN = "admin"
    COURIER = "courier"

class OrderStatus(str, Enum):
    PENDING = "pending"
    ASSIGNED = "assigned"
    ACCEPTED = "accepted"
    PICKED_UP = "picked_up"
    IN_TRANSIT = "in_transit"
    DELIVERED = "delivered"
    CANCELLED = "cancelled"

class CourierWorkStatus(str, Enum):
    OFFLINE = "offline"
    ONLINE = "online"
    BUSY = "busy"

class Location(BaseModel):
    latitude: float
    longitude: float
    accuracy: Optional[float] = None
    timestamp: datetime

class User(BaseModel):
    id: str
    email: str
    name: str
    phone: str
    role: UserRole

class LoginRequest(BaseModel):
    email: str
    password: str

class LoginResponse(BaseModel):
    user: User
    token: str

class Order(BaseModel):
    id: str
    senderBrand: Optional[str] = None
    pickupAddress: str
    pickupLocation: Location
    dropoffAddress: str
    dropoffLocation: Location
    recipientName: str
    recipientPhone: str
    status: OrderStatus
    createdAt: datetime
    updatedAt: datetime
    courierId: Optional[str] = None
    pickupPhotoUrl: Optional[str] = None
    deliveryPhotoUrl: Optional[str] = None
    barcode: Optional[str] = None
    notes: Optional[str] = None
    isSynced: bool = True
    assignedAt: Optional[datetime] = None

class CourierStatus(BaseModel):
    id: str
    courierId: str
    status: CourierWorkStatus
    currentLocation: Optional[Location] = None
    shiftStartTime: Optional[datetime] = None
    shiftEndTime: Optional[datetime] = None
    totalOrders: int = 0
    completedOrders: int = 0
    todayDelivered: int = 0
    todayTotal: int = 0
    weekDelivered: int = 0
    monthDelivered: int = 0
    totalDelivered: int = 0
    rating: float = 0.0

class CourierInfo(BaseModel):
    id: str
    name: str
    phone: str
    status: CourierWorkStatus
    currentLocation: Optional[Location] = None
    currentOrderId: Optional[str] = None
    todayDelivered: int = 0
    todayTotal: int = 0
    rating: float = 0.0
    lastActive: Optional[datetime] = None

class FailOrderRequest(BaseModel):
    reason: str
    comment: Optional[str] = None
    photo_url: Optional[str] = None

class RouteStop(BaseModel):
    """Одна остановка в маршруте курьера"""
    orderId: str
    stopType: str  # "pickup" or "delivery"
    address: str
    location: Location
    recipientName: Optional[str] = None
    recipientPhone: Optional[str] = None
    estimatedTime: Optional[datetime] = None
    priority: int  # Приоритет: чем меньше число, тем выше приоритет
    completed: bool = False

class CourierWorkPlan(BaseModel):
    """План работы курьера на смену"""
    courierId: str
    courierName: str
    currentLocation: Optional[Location] = None
    route: List[RouteStop] = []
    totalStops: int = 0
    totalOrders: int = 0
    estimatedDuration: Optional[int] = None  # В минутах
    createdAt: datetime
    updatedAt: datetime

# Временное хранилище данных
users_db = {
    "admin@test.com": User(
        id="admin-001",
        email="admin@test.com",
        name="Админ",
        phone="+996555123456",
        role=UserRole.ADMIN
    ),
    "courier1@test.com": User(
        id="courier-001",
        email="courier1@test.com",
        name="Айбек Токтогулов",
        phone="+996555111111",
        role=UserRole.COURIER
    ),
    "courier2@test.com": User(
        id="courier-002",
        email="courier2@test.com",
        name="Бермет Асанова",
        phone="+996555222222",
        role=UserRole.COURIER
    ),
}

# Тестовые заказы для Бишкека
now = datetime.now()
orders_db = {
    "order-001": Order(
        id="order-001",
        senderBrand="Манго",
        pickupAddress="ТЦ Vefa Center, пр. Чуй, 155",
        pickupLocation=Location(latitude=42.876512, longitude=74.606766, timestamp=now),
        dropoffAddress="БЦ Максимум, ул. Московская, 62",
        dropoffLocation=Location(latitude=42.875897, longitude=74.612389, timestamp=now),
        recipientName="Азамат Исаков",
        recipientPhone="+996555123001",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
    "order-002": Order(
        id="order-002",
        senderBrand="Osh Bazaar",
        pickupAddress="Ошский базар, ул. Байтик Баатыра",
        pickupLocation=Location(latitude=42.853844, longitude=74.623847, timestamp=now),
        dropoffAddress="Аламедин-1, мкр. 12",
        dropoffLocation=Location(latitude=42.868432, longitude=74.589123, timestamp=now),
        recipientName="Гульнара Токтосунова",
        recipientPhone="+996555123002",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
    "order-003": Order(
        id="order-003",
        senderBrand="Zara",
        pickupAddress="ТЦ Дордой Плаза, пр. Чуй",
        pickupLocation=Location(latitude=42.877234, longitude=74.604567, timestamp=now),
        dropoffAddress="Асанбай, мкр. 7",
        dropoffLocation=Location(latitude=42.845123, longitude=74.635234, timestamp=now),
        recipientName="Нурбек Жумабаев",
        recipientPhone="+996555123003",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
    "order-004": Order(
        id="order-004",
        senderBrand="H&M",
        pickupAddress="Asia Mall, ул. Киевская, 129/1",
        pickupLocation=Location(latitude=42.870456, longitude=74.602123, timestamp=now),
        dropoffAddress="12 микрорайон, д. 45",
        dropoffLocation=Location(latitude=42.882234, longitude=74.618567, timestamp=now),
        recipientName="Жаныл Бекова",
        recipientPhone="+996555123004",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
    "order-005": Order(
        id="order-005",
        senderBrand="Sulpak",
        pickupAddress="ТЦ Bishkek Park, пр. Манас",
        pickupLocation=Location(latitude=42.874567, longitude=74.614890, timestamp=now),
        dropoffAddress="Арча-Бешик, ул. Ахунбаева",
        dropoffLocation=Location(latitude=42.830123, longitude=74.620456, timestamp=now),
        recipientName="Эркин Молдокулов",
        recipientPhone="+996555123005",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
    "order-006": Order(
        id="order-006",
        senderBrand="LC Waikiki",
        pickupAddress="ТЦ Гум, пр. Чуй, 155",
        pickupLocation=Location(latitude=42.876345, longitude=74.607234, timestamp=now),
        dropoffAddress="Джал, мкр. 9",
        dropoffLocation=Location(latitude=42.835678, longitude=74.568123, timestamp=now),
        recipientName="Айгерим Садыкова",
        recipientPhone="+996555123006",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
        notes="Позвонить за 15 минут до приезда",
    ),
    "order-007": Order(
        id="order-007",
        senderBrand="Beta Stores",
        pickupAddress="Beta Stores, ул. Абдрахманова",
        pickupLocation=Location(latitude=42.872123, longitude=74.609876, timestamp=now),
        dropoffAddress="Политех, общежитие №3",
        dropoffLocation=Location(latitude=42.838234, longitude=74.612345, timestamp=now),
        recipientName="Талант Усенов",
        recipientPhone="+996555123007",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
        notes="Хрупкое! Осторожно!",
    ),
    "order-008": Order(
        id="order-008",
        senderBrand="Mega",
        pickupAddress="Мега, ТЦ, ул. Ахунбаева",
        pickupLocation=Location(latitude=42.8250, longitude=74.6250, timestamp=now),
        dropoffAddress="Восток-5, д. 12",
        dropoffLocation=Location(latitude=42.8900, longitude=74.6400, timestamp=now),
        recipientName="Динара Акматова",
        recipientPhone="+996555123008",
        status=OrderStatus.PENDING,
        createdAt=now,
        updatedAt=now,
    ),
}

courier_status_db = {
    "courier-001": CourierStatus(
        id="status-courier-001",
        courierId="courier-001",
        status=CourierWorkStatus.OFFLINE,
        currentLocation=Location(latitude=42.8746, longitude=74.6074, timestamp=now),
        totalOrders=0,
        completedOrders=0,
    ),
    "courier-002": CourierStatus(
        id="status-courier-002",
        courierId="courier-002",
        status=CourierWorkStatus.OFFLINE,
        currentLocation=Location(latitude=42.8705, longitude=74.6025, timestamp=now),
        totalOrders=0,
        completedOrders=0,
    ),
}

# Хранилище планов работы курьеров
work_plans_db: dict[str, CourierWorkPlan] = {}

# Auth endpoints
@app.post("/api/auth/login", response_model=LoginResponse)
async def login(request: LoginRequest):
    user = users_db.get(request.email)
    if not user or request.password != "password123" and request.password != "admin123":
        raise HTTPException(status_code=401, detail="Invalid credentials")

    return LoginResponse(
        user=user,
        token=f"token_{user.id}_{datetime.now().timestamp()}"
    )

@app.post("/api/auth/logout")
async def logout():
    return {"message": "Logged out successfully"}

# Orders endpoints
@app.get("/api/orders", response_model=List[Order])
async def get_orders(courier_id: Optional[str] = None):
    if courier_id:
        return [order for order in orders_db.values() if order.courierId == courier_id]
    return list(orders_db.values())

@app.get("/api/orders/{order_id}", response_model=Order)
async def get_order(order_id: str):
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")
    return order

@app.post("/api/orders", response_model=Order)
async def create_order(order: Order):
    orders_db[order.id] = order
    return order

@app.put("/api/orders/{order_id}", response_model=Order)
async def update_order(order_id: str, order: Order):
    if order_id not in orders_db:
        raise HTTPException(status_code=404, detail="Order not found")
    orders_db[order_id] = order
    return order

async def auto_unassign_order(order_id: str, timeout_minutes: int = 5):
    """Автоматически возвращает заказ в статус pending если курьер не принял его за 5 минут"""
    await asyncio.sleep(timeout_minutes * 60)  # Ждем 5 минут

    order = orders_db.get(order_id)
    if order and order.status == OrderStatus.ASSIGNED:
        # Если заказ все еще в статусе ASSIGNED, возвращаем в PENDING
        courier_id = order.courierId
        order.courierId = None
        order.status = OrderStatus.PENDING
        order.updatedAt = datetime.now()
        order.assignedAt = None

        # Обновляем статус курьера
        if courier_id:
            courier = courier_status_db.get(courier_id)
            if courier and courier.status == CourierWorkStatus.BUSY:
                # Проверяем есть ли у курьера другие активные заказы
                has_active_orders = any(
                    o.courierId == courier_id and o.status in [OrderStatus.ACCEPTED, OrderStatus.PICKED_UP, OrderStatus.IN_TRANSIT]
                    for o in orders_db.values()
                )
                if not has_active_orders:
                    courier.status = CourierWorkStatus.ONLINE

        print(f"Order {order_id} auto-unassigned due to timeout (5 minutes)")

@app.post("/api/orders/{order_id}/assign")
async def assign_order(order_id: str, courier_id: str, background_tasks: BackgroundTasks):
    """Админ назначает заказ курьеру (статус: assigned - направлено)"""
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    # Проверяем что курьер онлайн
    courier = courier_status_db.get(courier_id)
    if not courier:
        raise HTTPException(status_code=404, detail="Courier not found")
    if courier.status == CourierWorkStatus.OFFLINE:
        raise HTTPException(status_code=400, detail="Cannot assign order to offline courier")

    order.courierId = courier_id
    order.status = OrderStatus.ASSIGNED
    order.updatedAt = datetime.now()
    order.assignedAt = datetime.now()

    # Обновляем статус курьера
    courier.status = CourierWorkStatus.BUSY
    courier.totalOrders += 1
    courier.todayTotal += 1

    # Запускаем фоновую задачу для автоматической отмены через 5 минут
    background_tasks.add_task(auto_unassign_order, order_id, 5)

    return order

@app.post("/api/orders/{order_id}/accept")
async def accept_order(order_id: str, courier_id: str):
    """Курьер принимает назначенный заказ (статус: accepted - принято)"""
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    if order.courierId != courier_id:
        raise HTTPException(status_code=403, detail="Order not assigned to this courier")

    order.status = OrderStatus.ACCEPTED
    order.updatedAt = datetime.now()

    # Регенерируем план работы курьера после принятия заказа
    try:
        work_plan = generate_optimized_route(courier_id)
        work_plans_db[courier_id] = work_plan
    except Exception as e:
        print(f"Failed to regenerate work plan: {e}")

    return order

@app.post("/api/orders/{order_id}/reject")
async def reject_order(order_id: str, courier_id: str, reason: Optional[str] = None):
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    # Снимаем курьера с заказа
    if order.courierId == courier_id:
        order.courierId = None
        order.status = OrderStatus.PENDING
        order.updatedAt = datetime.now()

    return {"message": "Order rejected", "order": order, "reason": reason}

@app.post("/api/orders/{order_id}/pickup")
async def pickup_order(order_id: str, photo_url: Optional[str] = None, barcode: Optional[str] = None):
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    order.status = OrderStatus.PICKED_UP
    order.pickupPhotoUrl = photo_url
    order.barcode = barcode
    order.updatedAt = datetime.now()
    return order

@app.post("/api/orders/{order_id}/deliver")
async def deliver_order(order_id: str, photo_url: Optional[str] = None):
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    order.status = OrderStatus.DELIVERED
    order.deliveryPhotoUrl = photo_url
    order.updatedAt = datetime.now()
    return order

@app.post("/api/orders/{order_id}/fail")
async def fail_order(order_id: str, request: FailOrderRequest):
    order = orders_db.get(order_id)
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    # Используем CANCELLED статус вместо отдельного FAILED
    order.status = OrderStatus.CANCELLED
    order.updatedAt = datetime.now()

    # Сохраняем информацию о причине в notes (можно добавить отдельные поля позже)
    order.notes = f"Неуспешная доставка. Причина: {request.reason}"
    if request.comment:
        order.notes += f". Комментарий: {request.comment}"

    return order

# Courier status endpoints
@app.get("/api/couriers/{courier_id}/status", response_model=CourierStatus)
async def get_courier_status(courier_id: str):
    status = courier_status_db.get(courier_id)
    if not status:
        status = CourierStatus(
            id=f"status_{courier_id}",
            courierId=courier_id,
            status=CourierWorkStatus.OFFLINE
        )
        courier_status_db[courier_id] = status
    return status

@app.put("/api/couriers/{courier_id}/status", response_model=CourierStatus)
async def update_courier_status(courier_id: str, status: CourierStatus):
    courier_status_db[courier_id] = status
    return status

@app.post("/api/couriers/{courier_id}/shift/start")
async def start_shift(courier_id: str, location: Location):
    status = courier_status_db.get(courier_id)
    if not status:
        status = CourierStatus(
            id=f"status_{courier_id}",
            courierId=courier_id,
            status=CourierWorkStatus.ONLINE,
            currentLocation=location,
            shiftStartTime=datetime.now()
        )
    else:
        status.status = CourierWorkStatus.ONLINE
        status.shiftStartTime = datetime.now()
        status.currentLocation = location

    courier_status_db[courier_id] = status
    return status

@app.post("/api/couriers/{courier_id}/shift/end")
async def end_shift(courier_id: str):
    status = courier_status_db.get(courier_id)
    if status:
        status.status = CourierWorkStatus.OFFLINE
        status.shiftEndTime = datetime.now()
        courier_status_db[courier_id] = status
    return status

@app.post("/api/couriers/{courier_id}/location")
async def update_location(courier_id: str, location: Location):
    status = courier_status_db.get(courier_id)
    if status:
        status.currentLocation = location
        courier_status_db[courier_id] = status
    return {"message": "Location updated"}

@app.get("/api/couriers/{courier_id}/status", response_model=CourierStatus)
async def get_courier_status(courier_id: str):
    status = courier_status_db.get(courier_id)
    if not status:
        # Создать новый статус если не существует
        status = CourierStatus(
            id=f"status_{courier_id}",
            courierId=courier_id,
            status=CourierWorkStatus.OFFLINE,
            todayDelivered=0,
            todayTotal=0,
            weekDelivered=0,
            monthDelivered=0,
            totalDelivered=0,
            rating=4.5
        )
        courier_status_db[courier_id] = status
    return status

# Admin endpoints
@app.get("/api/admin/couriers", response_model=List[CourierInfo])
async def get_all_couriers():
    courier_infos = []

    # Получить всех пользователей-курьеров
    for email, user in users_db.items():
        if user.role == UserRole.COURIER:
            # Получить статус курьера
            status = courier_status_db.get(user.id)

            # Найти текущий заказ
            current_order_id = None
            for order in orders_db.values():
                if order.courierId == user.id and order.status in [OrderStatus.ACCEPTED, OrderStatus.PICKED_UP, OrderStatus.IN_TRANSIT]:
                    current_order_id = order.id
                    break

            courier_info = CourierInfo(
                id=user.id,
                name=user.name,
                phone=user.phone,
                status=status.status if status else CourierWorkStatus.OFFLINE,
                currentLocation=status.currentLocation if status else None,
                currentOrderId=current_order_id,
                todayDelivered=status.todayDelivered if status else 0,
                todayTotal=status.todayTotal if status else 0,
                rating=status.rating if status else 4.5,
                lastActive=status.shiftStartTime if status and status.shiftStartTime else None
            )
            courier_infos.append(courier_info)

    return courier_infos

@app.get("/api/admin/orders", response_model=List[Order])
async def get_all_orders():
    return list(orders_db.values())

def calculate_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Вычисление приблизительного расстояния между двумя точками (в км)"""
    import math
    # Упрощенная формула (для небольших расстояний в пределах города)
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    # Примерно 111 км на градус широты, 90 км на градус долготы для Бишкека
    distance = math.sqrt((dlat * 111) ** 2 + (dlon * 90) ** 2)
    return distance

def optimize_route_order(current_loc: Location, stops: list) -> list:
    """Оптимизация порядка остановок методом ближайшего соседа (greedy algorithm)"""
    if not stops or not current_loc:
        return stops

    optimized = []
    remaining = stops.copy()
    current_lat = current_loc.latitude
    current_lon = current_loc.longitude

    while remaining:
        # Находим ближайшую остановку
        nearest = min(remaining, key=lambda s: calculate_distance(
            current_lat, current_lon,
            s['location'].latitude, s['location'].longitude
        ))

        optimized.append(nearest)
        remaining.remove(nearest)
        current_lat = nearest['location'].latitude
        current_lon = nearest['location'].longitude

    return optimized

def generate_optimized_route(courier_id: str) -> CourierWorkPlan:
    """Генерация оптимизированного маршрута для курьера с учетом расстояний и приоритета"""

    # Получаем информацию о курьере
    courier_status = courier_status_db.get(courier_id)
    user = next((u for u in users_db.values() if u.id == courier_id), None)

    if not courier_status or not user:
        raise HTTPException(status_code=404, detail="Courier not found")

    # Получаем все заказы курьера (assigned или accepted)
    courier_orders = [
        order for order in orders_db.values()
        if order.courierId == courier_id and order.status in [OrderStatus.ASSIGNED, OrderStatus.ACCEPTED, OrderStatus.PICKED_UP]
    ]

    # Сортируем по времени создания (чем раньше создан, тем выше приоритет)
    courier_orders.sort(key=lambda o: o.createdAt)

    route_stops = []
    current_location = courier_status.currentLocation

    # Группируем остановки по приоритету
    pickup_stops = []
    delivery_stops = []

    for order in courier_orders:
        # Остановки для забора (только если еще не забран)
        if order.status in [OrderStatus.ASSIGNED, OrderStatus.ACCEPTED]:
            pickup_stops.append({
                'orderId': order.id,
                'stopType': 'pickup',
                'address': order.pickupAddress,
                'location': order.pickupLocation,
                'recipientName': None,
                'recipientPhone': None,
                'completed': False,
                'order': order
            })

        # Остановки для доставки (если уже забран)
        if order.status == OrderStatus.PICKED_UP:
            delivery_stops.append({
                'orderId': order.id,
                'stopType': 'delivery',
                'address': order.dropoffAddress,
                'location': order.dropoffLocation,
                'recipientName': order.recipientName,
                'recipientPhone': order.recipientPhone,
                'completed': False,
                'order': order
            })

    # Оптимизируем порядок остановок для забора
    if current_location:
        optimized_pickups = optimize_route_order(current_location, pickup_stops)
    else:
        optimized_pickups = pickup_stops

    # Строим финальный маршрут: сначала заборы, потом доставки
    priority = 1
    for stop_data in optimized_pickups:
        route_stops.append(RouteStop(
            orderId=stop_data['orderId'],
            stopType=stop_data['stopType'],
            address=stop_data['address'],
            location=stop_data['location'],
            recipientName=stop_data['recipientName'],
            recipientPhone=stop_data['recipientPhone'],
            priority=priority,
            completed=stop_data['completed']
        ))
        priority += 1

        # Добавляем доставку сразу после забора для этого заказа
        order = stop_data['order']
        route_stops.append(RouteStop(
            orderId=order.id,
            stopType='delivery',
            address=order.dropoffAddress,
            location=order.dropoffLocation,
            recipientName=order.recipientName,
            recipientPhone=order.recipientPhone,
            priority=priority,
            completed=False
        ))
        priority += 1

    # Добавляем доставки для уже забранных заказов
    for stop_data in delivery_stops:
        route_stops.append(RouteStop(
            orderId=stop_data['orderId'],
            stopType=stop_data['stopType'],
            address=stop_data['address'],
            location=stop_data['location'],
            recipientName=stop_data['recipientName'],
            recipientPhone=stop_data['recipientPhone'],
            priority=priority,
            completed=stop_data['completed']
        ))
        priority += 1

    # Создаем план работы
    work_plan = CourierWorkPlan(
        courierId=courier_id,
        courierName=user.name,
        currentLocation=current_location,
        route=route_stops,
        totalStops=len(route_stops),
        totalOrders=len(courier_orders),
        createdAt=datetime.now(),
        updatedAt=datetime.now()
    )

    return work_plan

@app.get("/api/couriers/{courier_id}/work-plan", response_model=CourierWorkPlan)
async def get_courier_work_plan(courier_id: str, regenerate: bool = False):
    """Получить план работы курьера. Если regenerate=True, создается новый план"""

    # Проверяем есть ли уже план и нужна ли регенерация
    if regenerate or courier_id not in work_plans_db:
        work_plan = generate_optimized_route(courier_id)
        work_plans_db[courier_id] = work_plan
    else:
        work_plan = work_plans_db[courier_id]
        # Обновляем актуальность плана
        work_plan.updatedAt = datetime.now()

    return work_plan

@app.post("/api/couriers/{courier_id}/work-plan/regenerate", response_model=CourierWorkPlan)
async def regenerate_work_plan(courier_id: str):
    """Пересоздать план работы курьера (например, после принятия нового заказа)"""
    work_plan = generate_optimized_route(courier_id)
    work_plans_db[courier_id] = work_plan
    return work_plan

@app.get("/api/couriers/{courier_id}/route-coordinates")
async def get_route_coordinates(courier_id: str):
    """Получить координаты маршрута курьера для отрисовки на карте"""
    courier_status = courier_status_db.get(courier_id)
    if not courier_status:
        raise HTTPException(status_code=404, detail="Courier not found")

    # Получаем план работы
    work_plan = work_plans_db.get(courier_id)
    if not work_plan:
        work_plan = generate_optimized_route(courier_id)
        work_plans_db[courier_id] = work_plan

    # Формируем массив координат для построения маршрута
    coordinates = []

    # Начальная точка - текущее местоположение курьера
    if courier_status.currentLocation:
        coordinates.append([
            courier_status.currentLocation.latitude,
            courier_status.currentLocation.longitude
        ])

    # Добавляем все остановки по порядку
    for stop in work_plan.route:
        if not stop.completed:
            coordinates.append([
                stop.location.latitude,
                stop.location.longitude
            ])

    return {
        "courierId": courier_id,
        "courierName": work_plan.courierName,
        "coordinates": coordinates,
        "totalStops": len(work_plan.route),
        "stops": [
            {
                "orderId": stop.orderId,
                "stopType": stop.stopType,
                "address": stop.address,
                "latitude": stop.location.latitude,
                "longitude": stop.location.longitude,
                "recipientName": stop.recipientName,
                "recipientPhone": stop.recipientPhone,
                "priority": stop.priority,
                "completed": stop.completed
            }
            for stop in work_plan.route
        ]
    }

@app.get("/api/health")
async def health_check():
    return {
        "status": "healthy",
        "timestamp": datetime.now(),
        "orders_count": len(orders_db),
        "couriers_count": len(courier_status_db)
    }

# Admin web panel
@app.get("/test", response_class=HTMLResponse)
async def test_page():
    html_path = Path(__file__).parent / "templates" / "test.html"
    with open(html_path, "r", encoding="utf-8") as f:
        return f.read()

@app.get("/admin", response_class=HTMLResponse)
async def admin_panel():
    html_path = Path(__file__).parent / "templates" / "admin.html"
    with open(html_path, "r", encoding="utf-8") as f:
        return f.read()

@app.get("/", response_class=HTMLResponse)
async def root():
    return """
    <html>
        <head>
            <title>Logistics API</title>
            <style>
                body { font-family: Arial; max-width: 800px; margin: 50px auto; padding: 20px; }
                h1 { color: #2196F3; }
                a { display: inline-block; margin: 10px 0; padding: 10px 20px; background: #2196F3; color: white; text-decoration: none; border-radius: 5px; }
                a:hover { background: #1976D2; }
                ul { line-height: 2; }
            </style>
        </head>
        <body>
            <h1>📦 Logistics API</h1>
            <p>Добро пожаловать в API системы логистики курьеров</p>
            <a href="/docs">📚 API Документация (Swagger)</a>
            <a href="/admin">🔧 Админ-панель</a>
            <h3>Эндпоинты:</h3>
            <ul>
                <li><strong>POST /api/auth/login</strong> - Вход в систему</li>
                <li><strong>GET /api/orders</strong> - Список заказов</li>
                <li><strong>GET /api/admin/couriers</strong> - Все курьеры</li>
                <li><strong>GET /api/health</strong> - Статус API</li>
            </ul>
        </body>
    </html>
    """

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
