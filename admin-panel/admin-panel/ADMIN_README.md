# Logistics Admin Panel (React)

Красивая админ-панель на React + Material-UI для управления курьерами и заказами.

## Технологии

- **React** 18
- **Material-UI** (@mui/material)
- **React Router** для навигации
- **Axios** для API запросов
- **Recharts** для графиков

## Запуск

```bash
cd admin-panel
npm install
npm start
```

Приложение откроется на **http://localhost:3001/**

## Учетные данные

- **Admin:** username: `admin`, password: `admin123`

## Функциональность

### 📊 Dashboard
- Статистика заказов в красивых карточках
- Список последних заказов
- Статус курьеров в реальном времени

### 📦 Orders
- Полная таблица всех заказов
- Фильтрация по статусу
- Цветные чипы для статусов

### 🚚 Couriers  
- Карточки курьеров
- Статус (онлайн/оффлайн)
- Статистика доставок

## API

Подключается к Django REST API: **http://localhost:8001/api/**
