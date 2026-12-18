import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../storage/prefs_helper.dart';

/// Provider preferensi aplikasi yang tersimpan secara persisten di shared_preferences.
class AppSettingsProvider extends ChangeNotifier {
  final PrefsHelper _prefsHelper;
  final FirebaseService _firebaseService;

  AppSettingsProvider({
    PrefsHelper? prefsHelper,
    FirebaseService? firebaseService,
  }) : _prefsHelper = prefsHelper ?? PrefsHelper(),
       _firebaseService = firebaseService ?? FirebaseService();

  bool _isDarkMode = false;
  bool _isReminderActive = true;
  String _defaultReminderTime = '07:00';
  String? _currentUserEmail;
  String? _fcmToken;
  String? _lastSyncAt;
  bool _isLoaded = false;

  bool get isDarkMode => _isDarkMode;
  bool get isReminderActive => _isReminderActive;
  String get defaultReminderTime => _defaultReminderTime;
  String? get currentUserEmail => _currentUserEmail;
  String? get fcmToken => _fcmToken;
  String? get lastSyncAt => _lastSyncAt;
  bool get isLoaded => _isLoaded;

  Future<void> loadSettings() async {
    _isDarkMode = await _prefsHelper.getDarkMode();
    _isReminderActive = await _prefsHelper.getReminder();
    _defaultReminderTime = await _prefsHelper.getDefaultReminderTime();
    _fcmToken = await _prefsHelper.getFcmToken();
    _lastSyncAt = await _prefsHelper.getLastSyncAt();
    _currentUserEmail = await _prefsHelper.getLastUserEmail();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    notifyListeners();
    await _prefsHelper.saveDarkMode(value);
  }

  Future<void> toggleReminder(bool value, {String? userId}) async {
    if (_isReminderActive == value) return;
    _isReminderActive = value;
    notifyListeners();
    await _prefsHelper.saveReminder(value);
    if (userId != null && _firebaseService.isFirebaseReady) {
      await _firebaseService.saveUserSettings(
        userId: userId,
        reminderEnabled: _isReminderActive,
        defaultReminderTime: _defaultReminderTime,
        fcmToken: _fcmToken,
      );
    }
  }

  Future<void> setDefaultReminderTime(String time, {String? userId}) async {
    final trimmed = time.trim();
    if (trimmed.isEmpty || _defaultReminderTime == trimmed) return;
    _defaultReminderTime = trimmed;
    notifyListeners();
    await _prefsHelper.saveDefaultReminderTime(trimmed);
    if (userId != null && _firebaseService.isFirebaseReady) {
      await _firebaseService.saveUserSettings(
        userId: userId,
        reminderEnabled: _isReminderActive,
        defaultReminderTime: _defaultReminderTime,
        fcmToken: _fcmToken,
      );
    }
  }

  void setFcmToken(String? token) {
    _fcmToken = token;
    notifyListeners();
  }

  Future<void> refreshSyncMetadata() async {
    _lastSyncAt = await _prefsHelper.getLastSyncAt();
    _fcmToken = await _prefsHelper.getFcmToken();
    notifyListeners();
  }

  void setCurrentUserEmail(String? email) {
    _currentUserEmail = email?.trim().isEmpty == true ? null : email?.trim();
    notifyListeners();
  }

  Future<void> resetSettings() async {
    _isDarkMode = false;
    _isReminderActive = true;
    _defaultReminderTime = '07:00';
    _currentUserEmail = null;
    notifyListeners();
    await _prefsHelper.saveDarkMode(false);
    await _prefsHelper.saveReminder(true);
    await _prefsHelper.saveDefaultReminderTime('07:00');
  }
}
