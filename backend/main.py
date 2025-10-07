from fastapi import FastAPI, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime
from enum import Enum
from pathlib import Path
import uvicorn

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

@app.post("/api/orders/{order_id}/assign")
async def assign_order(order_id: str, courier_id: str):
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

    # Обновляем статус курьера
    courier.status = CourierWorkStatus.BUSY
    courier.totalOrders += 1
    courier.todayTotal += 1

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
