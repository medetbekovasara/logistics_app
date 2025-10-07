import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class StorageService {
  static const String _courierIdKey = 'courier_id';
  static const String _courierNameKey = 'courier_name';
  static const String _shiftStatusKey = 'shift_status';
  static const String _pendingEventsKey = 'pending_events';

  Future<void> saveCourierId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_courierIdKey, id);
  }

  Future<String?> getCourierId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_courierIdKey);
  }

  Future<void> saveCourierName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_courierNameKey, name);
  }

  Future<String?> getCourierName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_courierNameKey);
  }

  Future<void> saveShiftStatus(bool isActive) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shiftStatusKey, isActive);
  }

  Future<bool> getShiftStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_shiftStatusKey) ?? false;
  }

  /// Сохранить события для оффлайн синхронизации
  Future<void> savePendingEvent(Map<String, dynamic> event) async {
    final prefs = await SharedPreferences.getInstance();
    final events = await getPendingEvents();
    events.add(event);
    await prefs.setString(_pendingEventsKey, jsonEncode(events));
  }

  Future<List<Map<String, dynamic>>> getPendingEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final eventsString = prefs.getString(_pendingEventsKey);
    if (eventsString == null) return [];

    final List<dynamic> decoded = jsonDecode(eventsString);
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> clearPendingEvents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingEventsKey);
  }

  Future<void> removePendingEvent(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final events = await getPendingEvents();
    events.removeWhere((event) => event['id'] == eventId);
    await prefs.setString(_pendingEventsKey, jsonEncode(events));
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}