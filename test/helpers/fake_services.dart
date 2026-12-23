import 'dart:async';

import 'package:kebiasaanku/services/api_service.dart';
import 'package:kebiasaanku/models/habit_log_model.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/models/quote_model.dart';
import 'package:kebiasaanku/services/auth_service.dart';
import 'package:kebiasaanku/services/firebase_service.dart';
import 'package:kebiasaanku/services/habit_service.dart';
import 'package:kebiasaanku/services/quote_service.dart';
import 'package:kebiasaanku/services/sync_service.dart';
import 'package:kebiasaanku/storage/prefs_helper.dart';

class FakePrefsHelper extends PrefsHelper {
  bool darkMode = false;
  bool reminder = true;
  String defaultReminderTime = '07:00';
  QuoteModel? cachedQuote;
  String? lastSyncAt;
  String? fcmToken;
  String? lastUserEmail;

  @override
  Future<void> saveDarkMode(bool value) async => darkMode = value;

  @override
  Future<bool> getDarkMode() async => darkMode;

  @override
  Future<void> saveReminder(bool value) async => reminder = value;

  @override
  Future<bool> getReminder() async => reminder;

  @override
  Future<void> saveDefaultReminderTime(String time) async =>
      defaultReminderTime = time;

  @override
  Future<String> getDefaultReminderTime() async => defaultReminderTime;

  @override
  Future<void> saveQuote(QuoteModel quote) async => cachedQuote = quote;

  @override
  Future<QuoteModel?> getCachedQuote() async => cachedQuote;

  @override
  Future<void> saveLastSyncAt(String isoTimestamp) async =>
      lastSyncAt = isoTimestamp;

  @override
  Future<String?> getLastSyncAt() async => lastSyncAt;

  @override
  Future<void> saveFcmToken(String token) async => fcmToken = token;

  @override
  Future<String?> getFcmToken() async => fcmToken;

  @override
  Future<void> saveLastUserEmail(String? email) async => lastUserEmail = email;

  @override
  Future<String?> getLastUserEmail() async => lastUserEmail;
}

class FakeFirebaseService extends FirebaseService {
  @override
  bool get isFirebaseReady => false;
}

class FakeAuthService extends AuthService {
  final Map<String, String> accounts = {'mahasiswa@kebiasaanku.id': '123456'};
  final Map<String, String> displayNames = {
    'mahasiswa@kebiasaanku.id': 'Mahasiswa',
  };
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _user;

  FakeAuthService({super.prefsHelper, AuthUser? initialUser})
    : _user = initialUser;

  @override
  bool get isFirebaseReady => false;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<bool> login({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final key = email.trim().toLowerCase();
    if (accounts[key] != password) return false;
    final cleanName = displayName?.trim();
    if (cleanName != null && cleanName.isNotEmpty) {
      displayNames[key] = cleanName;
    }
    _user = AuthUser(uid: key, email: key, displayName: displayNames[key]);
    _controller.add(_user);
    return true;
  }

  @override
  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final key = email.trim().toLowerCase();
    if (key.isEmpty || !key.contains('@') || password.length < 6) {
      return false;
    }
    if (accounts.containsKey(key)) return false;
    accounts[key] = password;
    final cleanName = displayName?.trim();
    if (cleanName != null && cleanName.isNotEmpty) {
      displayNames[key] = cleanName;
    }
    _user = AuthUser(uid: key, email: key, displayName: displayNames[key]);
    _controller.add(_user);
    return true;
  }

  @override
  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    final key = email.trim().toLowerCase();
    if (!accounts.containsKey(key) || newPassword.length < 6) return false;
    accounts[key] = newPassword;
    return true;
  }

  @override
  Future<void> logout() async {
    _user = null;
    _controller.add(null);
  }

  @override
  void dispose() {
    _controller.close();
  }
}

class FakeHabitService extends HabitService {
  final List<HabitModel> storeHabits;
  final List<HabitLogModel> storeLogs;

  FakeHabitService({
    List<HabitModel>? initialHabits,
    List<HabitLogModel>? initialLogs,
  }) : storeHabits = initialHabits ?? [],
       storeLogs = initialLogs ?? [];

  @override
  Future<List<HabitModel>> fetchHabits({
    required String userId,
    bool seedIfEmpty = true,
  }) async {
    if (storeHabits.isEmpty && seedIfEmpty) {
      storeHabits.addAll([
        HabitModel(
          id: 'h1',
          userId: userId,
          title: 'Belajar Rutin',
          category: 'Belajar',
          targetPerWeek: 5,
          durationMinutes: 45,
          reminderTime: '19:30',
        ),
        HabitModel(
          id: 'h2',
          userId: userId,
          title: 'Olahraga Pagi',
          category: 'Olahraga',
          targetPerWeek: 4,
          durationMinutes: 30,
          reminderTime: '06:30',
        ),
      ]);
    }
    return storeHabits
        .where((h) => h.userId == userId && !h.isDeleted)
        .toList();
  }

  @override
  Future<List<HabitLogModel>> fetchLogs({
    required String userId,
    String? habitId,
    String? startDate,
    String? endDate,
  }) async {
    return storeLogs.where((l) {
      if (l.userId != userId) return false;
      if (habitId != null && l.habitId != habitId) return false;
      return true;
    }).toList();
  }

  @override
  Future<List<HabitLogModel>> fetchTodayLogs({required String userId}) async {
    final today = DateTime.now().toIso8601String().split('T').first;
    return storeLogs
        .where((l) => l.userId == userId && l.logDate == today && l.isCompleted)
        .toList();
  }

  @override
  Future<void> saveHabit(HabitModel habit) async {
    final idx = storeHabits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) {
      storeHabits[idx] = habit;
    } else {
      storeHabits.add(habit);
    }
  }

  @override
  Future<void> deleteHabit(String userId, String habitId) async {
    storeHabits.removeWhere((h) => h.id == habitId);
    storeLogs.removeWhere((l) => l.habitId == habitId);
  }

  @override
  Future<void> saveLog(HabitLogModel log) async {
    final idx = storeLogs.indexWhere((l) => l.id == log.id);
    if (idx >= 0) {
      storeLogs[idx] = log;
    } else {
      storeLogs.add(log);
    }
  }

  @override
  Future<void> removeLog(String userId, String habitId, String logDate) async {
    storeLogs.removeWhere((l) => l.habitId == habitId && l.logDate == logDate);
  }

  @override
  Future<int> countPendingSync(String userId) async {
    final unsyncedHabits = storeHabits
        .where((h) => h.userId == userId && !h.isSynced)
        .length;
    final unsyncedLogs = storeLogs
        .where((l) => l.userId == userId && !l.isSynced)
        .length;
    return unsyncedHabits + unsyncedLogs;
  }

  @override
  Future<SyncResult> syncNow(String userId) async {
    for (var i = 0; i < storeHabits.length; i++) {
      storeHabits[i] = storeHabits[i].copyWith(isSynced: true);
    }
    for (var i = 0; i < storeLogs.length; i++) {
      storeLogs[i] = storeLogs[i].copyWith(isSynced: true);
    }
    return const SyncResult(
      syncedToCloud: true,
      message: 'Sinkronisasi berhasil (fake).',
    );
  }
}

class FakeQuoteService extends QuoteService {
  QuoteModel quoteToReturn;
  FavoriteQuoteSyncResult? favoriteSyncResultToReturn;
  Object? errorToThrow;
  QuoteModel? cached;
  int sendFavoriteCalls = 0;

  FakeQuoteService({
    QuoteModel? quoteToReturn,
    this.favoriteSyncResultToReturn,
    this.errorToThrow,
    this.cached,
  }) : quoteToReturn =
           quoteToReturn ??
           const QuoteModel(
             id: 101,
             quote: 'Disiplin adalah jembatan antara tujuan dan pencapaian.',
             author: 'Jim Rohn',
           );

  @override
  Future<QuoteModel> fetchRemoteQuote() async {
    if (errorToThrow != null) throw errorToThrow!;
    cached = quoteToReturn;
    return quoteToReturn;
  }

  @override
  Future<QuoteModel?> getCachedQuote() async => cached;

  @override
  Future<QuoteModel> fetchDailyQuote() async {
    if (errorToThrow != null) {
      return cached ?? QuoteService.defaultFallbackQuote;
    }
    return quoteToReturn;
  }

  @override
  Future<FavoriteQuoteSyncResult> sendFavoriteQuote(QuoteModel quote) async {
    sendFavoriteCalls++;
    return favoriteSyncResultToReturn ??
        FavoriteQuoteSyncResult(
          savedLocally: true,
          synced: true,
          isOffline: false,
          message: 'Tersimpan ke favorit (ID: 999)',
          serverResponse: <String, dynamic>{'id': 999, 'quoteId': quote.id},
        );
  }
}
