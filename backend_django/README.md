# Logistics Backend Django

Django REST Framework backend для курьерского приложения.

## Установка и запуск

1. Активируйте виртуальное окружение:
```bash
source venv_backend/bin/activate
```

2. Примените миграции:
```bash
python manage.py migrate
```

3. Импортируйте данные из FastAPI:
```bash
python manage.py import_fastapi_data
```

4. Запустите сервер:
```bash
python manage.py runserver 0.0.0.0:8001
```

## Учетные данные

### Админ
- Email: `admin@test.com`
- Username: `admin`
- Пароль: `admin123`

### Курьеры
- Email: `courier1@test.com`, Username: `courier1`, Пароль: `password123`
- Email: `courier2@test.com`, Username: `courier2`, Пароль: `password123`

## Импортированные данные

✅ **2 курьера** (Айбек Токтогулов, Бермет Асанова)
✅ **8 заказов** из разных магазинов Бишкека:
- Манго (ТЦ Vefa Center)
- Osh Bazaar
- Zara (ТЦ Дордой Плаза)
- H&M (Asia Mall)
- Sulpak (ТЦ Bishkek Park)
- LC Waikiki (ТЦ Гум)
- Beta Stores
- Mega

## API Endpoints

### Авторизация
- `POST /api/login/` - Вход
- `POST /api/logout/` - Выход
- `GET /api/me/` - Текущий пользователь

### Заказы
- `GET /api/orders/` - Список всех заказов
- `GET /api/orders/active/` - Активные заказы курьера
- `POST /api/orders/{id}/mark_picked_up/` - Отметить заказ как забранный
- `POST /api/orders/{id}/mark_delivered/` - Отметить заказ как доставленный

### Статус курьера
- `GET /api/courier-status/` - Статус курьера
- `POST /api/courier-status/start_shift/` - Начать смену
- `POST /api/courier-status/end_shift/` - Закончить смену
- `POST /api/courier-status/update_location/` - Обновить локацию

## HTML Админ-панель

Откройте в браузере: **http://localhost:8001/dashboard/**

Здесь можно просмотреть:
- Статистику заказов (ожидают назначения, активные, доставлено)
- Список всех заказов с фильтрацией по статусу
- Список курьеров с контактами

## Django Admin

Откройте в браузере: **http://localhost:8001/admin/**

Полноценная админка Django для управления:
- Пользователями (Users)
- Заказами (Orders)
- Локациями (Locations)
- Статусами курьеров (Courier Statuses)
- Остановками маршрута (Route Stops)
- Планами работы (Work Plans)

## База данных

SQLite база: `backend_django/db.sqlite3`

Все данные из старого FastAPI backend перенесены в Django!
