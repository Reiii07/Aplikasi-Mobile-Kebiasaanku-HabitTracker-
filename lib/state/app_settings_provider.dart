import 'package:flutter/material.dart';

class AppSettingsProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool _isReminderActive = true;
  String _defaultReminderTime = '07:00';
  String? _currentUserEmail;

  bool get isDarkMode => _isDarkMode;
  bool get isReminderActive => _isReminderActive;
  String get defaultReminderTime => _defaultReminderTime;
  String? get currentUserEmail => _currentUserEmail;

  void toggleDarkMode(bool value) {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    notifyListeners();
  }

  void toggleReminder(bool value) {
    if (_isReminderActive == value) return;
    _isReminderActive = value;
    notifyListeners();
  }

  void setDefaultReminderTime(String time) {
    if (time.trim().isEmpty || _defaultReminderTime == time.trim()) return;
    _defaultReminderTime = time.trim();
    notifyListeners();
  }

  void setCurrentUserEmail(String? email) {
    _currentUserEmail = email?.trim().isEmpty == true ? null : email?.trim();
    notifyListeners();
  }

  void resetSettings() {
    _isDarkMode = false;
    _isReminderActive = true;
    _defaultReminderTime = '07:00';
    _currentUserEmail = null;
    notifyListeners();
  }
}
