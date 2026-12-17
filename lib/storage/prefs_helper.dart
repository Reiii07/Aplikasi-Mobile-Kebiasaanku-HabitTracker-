import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quote_model.dart';

class PrefsHelper {
  static const _darkModeKey = 'dark_mode';
  static const _reminderKey = 'reminder_on';
  static const _quoteKey = 'last_quote';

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

  Future<void> saveQuote(QuoteModel quote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quoteKey, jsonEncode(quote.toJson()));
  }

  Future<QuoteModel?> getCachedQuote() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_quoteKey);
    if (text == null) return null;
    return QuoteModel.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}