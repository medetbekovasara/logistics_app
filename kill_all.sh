#!/bin/bash

echo "Killing all Flutter and Python processes..."

# Kill all Flutter/Dart processes
killall -9 dart 2>/dev/null
killall -9 Flutter 2>/dev/null
killall -9 flutter 2>/dev/null
killall -9 Runner 2>/dev/null

# Kill all Python backend processes
killall -9 python 2>/dev/null
killall -9 python3 2>/dev/null
pkill -9 -f "backend/main.py" 2>/dev/null
pkill -9 -f "uvicorn" 2>/dev/null

# Kill all flutter run processes
pkill -9 -f "flutter run" 2>/dev/null

# Shutdown all simulators
xcrun simctl shutdown all 2>/dev/null

sleep 2

echo "All processes killed. Simulators shut down."
echo ""
echo "Run this to start clean:"
echo "1. xcrun simctl boot 1C00635F-A3AE-497C-BD95-65AE5ECAE801"
echo "2. source venv/bin/activate && python backend/main.py &"
echo "3. flutter run -d 1C00635F-A3AE-497C-BD95-65AE5ECAE801"
