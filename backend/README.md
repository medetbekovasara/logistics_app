# Logistics API Backend

FastAPI backend для приложения логистики курьеров.

## Установка

```bash
# Создать виртуальное окружение
python3 -m venv venv

# Активировать виртуальное окружение
source venv/bin/activate  # macOS/Linux
# или
venv\Scripts\activate  # Windows

# Установить зависимости
pip install -r requirements.txt
```

## Запуск

```bash
# Запуск сервера
python main.py

# Или через uvicorn
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Сервер будет доступен по адресу: http://localhost:8000

API документация (Swagger): http://localhost:8000/docs

## API Endpoints

### Authentication
- `POST /api/auth/login` - Вход в систему
- `POST /api/auth/logout` - Выход из системы

### Orders (Заказы)
- `GET /api/orders` - Получить список заказов
- `GET /api/orders/{order_id}` - Получить заказ по ID
- `POST /api/orders` - Создать новый заказ
- `PUT /api/orders/{order_id}` - Обновить заказ
- `POST /api/orders/{order_id}/accept` - Принять заказ
- `POST /api/orders/{order_id}/pickup` - Забрать заказ
- `POST /api/orders/{order_id}/deliver` - Доставить заказ

### Courier Status (Статус курьера)
- `GET /api/couriers/{courier_id}/status` - Получить статус курьера
- `PUT /api/couriers/{courier_id}/status` - Обновить статус курьера
- `POST /api/couriers/{courier_id}/shift/start` - Начать смену
- `POST /api/couriers/{courier_id}/shift/end` - Закончить смену
- `POST /api/couriers/{courier_id}/location` - Обновить локацию

### Admin
- `GET /api/admin/couriers` - Получить всех курьеров
- `GET /api/admin/orders` - Получить все заказы

### Health Check
- `GET /api/health` - Проверка работоспособности API

## Тестовые пользователи

### Админ
- Email: admin@test.com
- Password: admin123

### Курьеры
- Email: courier1@test.com, Password: password123
- Email: courier2@test.com, Password: password123

## Подключение из Flutter

Обновите `lib/core/constants/api_constants.dart`:

```dart
class ApiConstants {
  static const String baseUrl = 'http://localhost:8000/api';
  // или для iOS симулятора:
  // static const String baseUrl = 'http://127.0.0.1:8000/api';
  // или для Android эмулятора:
  // static const String baseUrl = 'http://10.0.2.2:8000/api';
}
```
