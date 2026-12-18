import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quote_model.dart';

/// Helper penyimpanan lokal berbasis shared_preferences untuk preferensi & cache kutipan.
class PrefsHelper {
  static const _darkModeKey = 'dark_mode';
  static const _reminderKey = 'reminder_on';
  static const _defaultReminderTimeKey = 'default_reminder_time';
  static const _quoteKey = 'last_quote';
  static const _lastSyncKey = 'last_sync_at';
  static const _fcmTokenKey = 'fcm_token';
  static const _lastUserEmailKey = 'last_user_email';

  Future<void> saveDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveReminder(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderKey, value);
  }

  Future<bool> getReminder() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_reminderKey) ?? true;
  }

  Future<void> saveDefaultReminderTime(String time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultReminderTimeKey, time);
  }

  Future<String> getDefaultReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_defaultReminderTimeKey) ?? '07:00';
  }

  Future<void> saveQuote(QuoteModel quote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quoteKey, jsonEncode(quote.toJson()));
  }

  Future<QuoteModel?> getCachedQuote() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_quoteKey);
    if (text == null || text.trim().isEmpty) return null;
    try {
      return QuoteModel.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastSyncAt(String isoTimestamp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, isoTimestamp);
  }

  Future<String?> getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSyncKey);
  }

  Future<void> saveFcmToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fcmTokenKey, token);
  }

  Future<String?> getFcmToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_fcmTokenKey);
  }

  Future<void> saveLastUserEmail(String? email) async {
    final prefs = await SharedPreferences.getInstance();
    if (email == null || email.trim().isEmpty) {
      await prefs.remove(_lastUserEmailKey);
    } else {
      await prefs.setString(_lastUserEmailKey, email.trim());
    }
  }

  Future<String?> getLastUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastUserEmailKey);
  }
}
