# 📦 Logistics App - Система управления курьерами

Полноценная система доставки с мобильным приложением для курьеров и веб-панелью для администраторов.

## 🏗 Архитектура

```
Flutter App (Курьеры) ◄──► Django Backend (API + DB) ◄──► React Admin (Админы)
   📱 iPhone                    Port 8001                    💻 Browser
```

## 🚀 Как запустить

### ШАГ 1: Django Backend (ОБЯЗАТЕЛЬНО!)
```bash
cd backend_django
source venv/bin/activate
python manage.py runserver 0.0.0.0:8001
```
✅ Откроется: http://localhost:8001/

### ШАГ 2: React Admin Panel
```bash
cd admin-panel
npm start
```
✅ Откроется: http://localhost:3000/

### ШАГ 3: Flutter App (опционально)
```bash
flutter run -d 00008101-001939281128001E
```

## 🔑 Учетные данные

**Администратор:**
- Username: `admin`
- Password: `admin123`

**Курьеры:**
- courier1@test.com / password123
- courier2@test.com / password123

## 📂 Что где находится

- `backend_django/` - Django REST API + база данных (8 заказов, 2 курьера)
- `admin-panel/` - React админ-панель с Material-UI
- `lib/` - Flutter приложение для курьеров

## 🌐 Полезные ссылки

- Django Admin: http://localhost:8001/admin/
- Django Dashboard: http://localhost:8001/dashboard/
- React Admin: http://localhost:3000/

## 📖 Подробная инструкция

Смотрите файл **ЗАПУСК.md** для детальной инструкции!

---

Проект готов к использованию! 🎉
