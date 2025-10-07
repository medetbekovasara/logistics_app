# 🚨 КАК ЗАПУСТИТЬ ПРИЛОЖЕНИЕ

## ПРОБЛЕМА
Сейчас работает 38+ старых процессов Flutter и backend одновременно. Из-за этого вы видите старую версию приложения БЕЗ моих исправлений (карта белая, координаты неверные).

## РЕШЕНИЕ

### Вариант 1: Перезагрузка компьютера (РЕКОМЕНДУЕТСЯ)
1. Перезагрузите Mac
2. После перезагрузки откройте Terminal и выполните:

```bash
cd ~/Desktop/logistics_app

# Запустить backend
source venv/bin/activate
python backend/main.py &

# Запустить симулятор
open -a Simulator
xcrun simctl boot 1C00635F-A3AE-497C-BD95-65AE5ECAE801

# Запустить Flutter
flutter run -d 1C00635F-A3AE-497C-BD95-65AE5ECAE801
```

### Вариант 2: Убить процессы вручную
```bash
cd ~/Desktop/logistics_app

# Убить ВСЕ процессы
sudo killall -9 dart Flutter flutter python Runner
pkill -9 -f "flutter run"
pkill -9 -f "backend/main.py"

# Подождать 5 секунд
sleep 5

# Перезапустить симулятор
xcrun simctl shutdown all
xcrun simctl boot 1C00635F-A3AE-497C-BD95-65AE5ECAE801

# Запустить backend
source venv/bin/activate
python backend/main.py &

# Запустить Flutter
flutter run -d 1C00635F-A3AE-497C-BD95-65AE5ECAE801
```

## ЧТО ИСПРАВЛЕНО

✅ **Координаты на карте** - поменяны местами latitude/longitude для Yandex MapKit
✅ **Тестовые данные для входа:**
  - Курьер: `courier1@test.com` / `123456`
  - Админ: `admin@test.com` / `123456`
✅ **Админка удалена** из Flutter (только веб-админка на http://localhost:8000/admin)
✅ **Yandex MapKit инициализирован** в main.dart

## ⚠️ ВАЖНО: НУЖЕН API КЛЮЧ

Карта показывает белый фон потому что нужен API ключ от Yandex MapKit:

1. Получите бесплатный ключ: https://developer.tech.yandex.ru/services/
2. Замените `YOUR_YANDEX_MAPKIT_API_KEY` в файле `ios/Runner/Info.plist` на ваш ключ
3. Перезапустите приложение

## ПРАВИЛЬНЫЕ КООРДИНАТЫ (Бишкек)

После добавления API ключа на карте будут отображаться:
- 🟠 Оранжевые точки (pickup): ТЦ Vefa Center (42.8746, 74.6074), Ош Базар (42.8520, 74.6240)
- 🟢 Зеленые точки (dropoff): БЦ Максимум, Аламедин-1, и другие
- 🔵 Синяя точка: ваша текущая позиция

## Backend API
- Запущен на: http://localhost:8000
- Веб-админка: http://localhost:8000/admin
- API документация: http://localhost:8000/docs
