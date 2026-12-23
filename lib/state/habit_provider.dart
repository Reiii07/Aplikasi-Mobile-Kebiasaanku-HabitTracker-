import 'package:flutter/material.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/quote_model.dart';
import '../services/api_service.dart';
import '../services/habit_service.dart';
import '../services/quote_service.dart';

/// Statistik progres harian untuk satu hari pada grafik mingguan.
class DailyCompletionStat {
  final String dateStr;
  final String dayLabel;
  final int completedCount;
  final int totalHabits;
  final double percentage;

  const DailyCompletionStat({
    required this.dateStr,
    required this.dayLabel,
    required this.completedCount,
    required this.totalHabits,
    required this.percentage,
  });
}

/// Provider utama untuk daftar kebiasaan, check-in harian, streak, statistik mingguan,
/// kutipan motivasi REST API, dan sinkronisasi offline-first.
class HabitProvider extends ChangeNotifier {
  final HabitService _habitService;
  final QuoteService _quoteService;

  HabitProvider({HabitService? habitService, QuoteService? quoteService})
    : _habitService = habitService ?? HabitService(),
      _quoteService = quoteService ?? QuoteService();

  List<HabitModel> _habits = [];
  List<HabitLogModel> _allLogs = [];
  final Map<String, HabitLogModel> _todayLogs = {};
  QuoteModel _quote = QuoteService.defaultFallbackQuote;

  String _activeUserId = 'local-user';
  int _pendingSyncCount = 0;
  String? _lastSyncMessage;
  String? _quoteSyncMessage;
  bool _quoteSyncPending = false;
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;

  List<HabitModel> get habits => List.unmodifiable(_habits);
  List<HabitLogModel> get allLogs => List.unmodifiable(_allLogs);
  Map<String, HabitLogModel> get todayLogs => Map.unmodifiable(_todayLogs);
  QuoteModel get quote => _quote;
  String get activeUserId => _activeUserId;
  int get pendingSyncCount => _pendingSyncCount;
  String? get lastSyncMessage => _lastSyncMessage;
  String? get quoteSyncMessage => _quoteSyncMessage;
  bool get quoteSyncPending => _quoteSyncPending;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;

  int get completedTodayCount =>
      _todayLogs.values.where((log) => log.isCompleted).length;

  int get completedMinutesToday {
    var total = 0;
    for (final habit in _habits) {
      if (_todayLogs[habit.id]?.isCompleted == true) {
        total += habit.durationMinutes ?? 20;
      }
    }
    return total;
  }

  double get completionRatioToday {
    if (_habits.isEmpty) return 0.0;
    return completedTodayCount / _habits.length;
  }

  /// Hitungan beruntun (streak) keseluruhan: jumlah hari berturut-turut
  /// minimal 1 kebiasaan diselesaikan, berakhir hari ini atau kemarin.
  int get currentStreak => calculateOverallStreak();

  /// Streak tertinggi di antara semua kebiasaan aktif.
  int get bestHabitStreak {
    if (_habits.isEmpty) return 0;
    var best = 0;
    for (final habit in _habits) {
      final streak = getHabitStreak(habit.id);
      if (streak > best) best = streak;
    }
    return best;
  }

  /// Persentase ketercapaian target mingguan terhadap total target per minggu semua kebiasaan.
  double get weeklyTargetCompletionPercentage {
    if (_habits.isEmpty) return 0.0;
    final totalWeeklyTarget = _habits.fold<int>(
      0,
      (sum, habit) => sum + habit.targetPerWeek,
    );
    if (totalWeeklyTarget <= 0) return 0.0;

    final activeIds = _habits.map((h) => h.id).toSet();
    final windowDates = _last7DateStrings();
    final completedInWeek = _allLogs
        .where(
          (log) =>
              log.isCompleted &&
              activeIds.contains(log.habitId) &&
              windowDates.contains(log.logDate),
        )
        .length;

    return ((completedInWeek / totalWeeklyTarget) * 100).clamp(0.0, 100.0);
  }

  int getHabitStreak(String habitId, {DateTime? referenceDate}) {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final completedDates = _allLogs
        .where((log) => log.habitId == habitId && log.isCompleted)
        .map((log) => log.logDate)
        .toSet();

    if (completedDates.isEmpty) return 0;

    var cursor = today;
    if (!completedDates.contains(formatDate(cursor))) {
      cursor = today.subtract(const Duration(days: 1));
      if (!completedDates.contains(formatDate(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (completedDates.contains(formatDate(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int calculateOverallStreak({DateTime? referenceDate}) {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final activeIds = _habits.map((h) => h.id).toSet();
    final completedDates = _allLogs
        .where(
          (log) =>
              log.isCompleted &&
              (activeIds.isEmpty || activeIds.contains(log.habitId)),
        )
        .map((log) => log.logDate)
        .toSet();

    if (completedDates.isEmpty) return 0;

    var cursor = today;
    if (!completedDates.contains(formatDate(cursor))) {
      cursor = today.subtract(const Duration(days: 1));
      if (!completedDates.contains(formatDate(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (completedDates.contains(formatDate(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int getHabitWeeklyCount(String habitId, {DateTime? referenceDate}) {
    final windowDates = _last7DateStrings(referenceDate: referenceDate);
    return _allLogs
        .where(
          (log) =>
              log.habitId == habitId &&
              log.isCompleted &&
              windowDates.contains(log.logDate),
        )
        .length;
  }

  List<HabitLogModel> getLogsForHabit(String habitId) {
    final list = _allLogs.where((log) => log.habitId == habitId).toList();
    list.sort((a, b) => b.logDate.compareTo(a.logDate));
    return list;
  }

  HabitLogModel? getLogForDate(String habitId, DateTime date) {
    final dateStr = formatDate(date);
    for (final log in _allLogs) {
      if (log.habitId == habitId && log.logDate == dateStr) {
        return log;
      }
    }
    return null;
  }

  List<HabitLogModel> getLogsForDate(DateTime date) {
    final dateStr = formatDate(date);
    return _allLogs.where((log) => log.logDate == dateStr).toList();
  }

  List<DailyCompletionStat> getWeeklyStats({DateTime? referenceDate}) {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    final totalHabits = _habits.length;
    final activeIds = _habits.map((h) => h.id).toSet();
    final stats = <DailyCompletionStat>[];

    for (var offset = 6; offset >= 0; offset--) {
      final date = today.subtract(Duration(days: offset));
      final dateStr = formatDate(date);
      final dayCompleted = _allLogs
          .where(
            (log) =>
                log.logDate == dateStr &&
                log.isCompleted &&
                (activeIds.isEmpty || activeIds.contains(log.habitId)),
          )
          .map((log) => log.habitId)
          .toSet()
          .length;

      final pct = totalHabits == 0
          ? 0.0
          : ((dayCompleted / totalHabits) * 100).clamp(0.0, 100.0);

      stats.add(
        DailyCompletionStat(
          dateStr: dateStr,
          dayLabel: _indonesianDayLabel(date.weekday),
          completedCount: dayCompleted,
          totalHabits: totalHabits,
          percentage: pct,
        ),
      );
    }
    return stats;
  }

  Future<void> loadInitialData({
    String userId = 'local-user',
    bool seedIfEmpty = true,
  }) async {
    _activeUserId = userId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _reloadFromLocal(userId: userId, seedIfEmpty: seedIfEmpty);
      _quote = await _quoteService.fetchDailyQuote();
    } catch (e) {
      _errorMessage = 'Gagal memuat data kebiasaan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadFromLocal({
    required String userId,
    bool seedIfEmpty = false,
  }) async {
    final habits = await _habitService.fetchHabits(
      userId: userId,
      seedIfEmpty: seedIfEmpty,
    );
    final allLogs = await _habitService.fetchLogs(userId: userId);
    final todayStr = formatDate(DateTime.now());

    _habits = habits;
    _allLogs = allLogs;
    _todayLogs
      ..clear()
      ..addEntries(
        allLogs
            .where((l) => l.logDate == todayStr && l.isCompleted)
            .map((l) => MapEntry(l.habitId, l)),
      );
    _pendingSyncCount = await _habitService.countPendingSync(userId);
  }

  Future<void> addOrUpdateHabit(HabitModel habit) async {
    final normalized = habit.copyWith(
      userId: habit.userId.isEmpty ? _activeUserId : habit.userId,
      isSynced: false,
      updatedAt: DateTime.now().toIso8601String(),
    );

    final index = _habits.indexWhere((h) => h.id == normalized.id);
    if (index >= 0) {
      _habits[index] = normalized;
    } else {
      _habits.add(normalized);
    }
    notifyListeners();

    await _habitService.saveHabit(normalized);
    await _reloadFromLocal(userId: _activeUserId);
    notifyListeners();
  }

  Future<void> deleteHabit(String habitId) async {
    _habits.removeWhere((h) => h.id == habitId);
    _allLogs.removeWhere((l) => l.habitId == habitId);
    _todayLogs.remove(habitId);
    notifyListeners();

    await _habitService.deleteHabit(_activeUserId, habitId);
    _pendingSyncCount = await _habitService.countPendingSync(_activeUserId);
    notifyListeners();
  }

  Future<void> toggleHabitCompletion(
    HabitModel habit, {
    required bool isCompleted,
    String? quickNote,
    DateTime? date,
  }) async {
    final targetDateStr = formatDate(date ?? DateTime.now());
    final todayStr = formatDate(DateTime.now());
    final logId = 'log_${habit.id}_$targetDateStr';
    final existing = getLogForDate(habit.id, date ?? DateTime.now());
    final resolvedNote = (quickNote ?? existing?.quickNote ?? '').trim();

    final log = HabitLogModel(
      id: logId,
      habitId: habit.id,
      userId: _activeUserId,
      logDate: targetDateStr,
      isCompleted: isCompleted,
      quickNote: resolvedNote,
      isSynced: false,
    );

    _upsertLocalLogInMemory(log);
    if (targetDateStr == todayStr) {
      if (isCompleted) {
        _todayLogs[habit.id] = log;
      } else {
        _todayLogs.remove(habit.id);
      }
    }
    notifyListeners();
    await _habitService.saveLog(log);

    _pendingSyncCount = await _habitService.countPendingSync(_activeUserId);
    notifyListeners();
  }

  void _upsertLocalLogInMemory(HabitLogModel log) {
    final idx = _allLogs.indexWhere((l) => l.id == log.id);
    if (idx >= 0) {
      _allLogs[idx] = log;
    } else {
      _allLogs.add(log);
    }
  }

  Future<String> syncNow() async {
    _isSyncing = true;
    notifyListeners();

    try {
      final result = await _habitService.syncNow(_activeUserId);
      await _reloadFromLocal(userId: _activeUserId);
      _lastSyncMessage = result.message;
      return result.message;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<QuoteModel> fetchRemoteQuote() async {
    final fresh = await _quoteService.fetchRemoteQuote();
    _quote = fresh;
    notifyListeners();
    return fresh;
  }

  Future<QuoteModel?> getCachedQuote() {
    return _quoteService.getCachedQuote();
  }

  Future<FavoriteQuoteSyncResult> sendFavoriteQuote(QuoteModel quote) async {
    final result = await _quoteService.sendFavoriteQuote(quote);
    _quoteSyncMessage = result.message;
    _quoteSyncPending = result.savedLocally && !result.synced;
    notifyListeners();
    return result;
  }

  Future<void> refreshQuote() async {
    _quote = await _quoteService.fetchDailyQuote();
    notifyListeners();
  }

  Set<String> _last7DateStrings({DateTime? referenceDate}) {
    final today = _dateOnly(referenceDate ?? DateTime.now());
    return {
      for (var i = 0; i < 7; i++)
        formatDate(today.subtract(Duration(days: i))),
    };
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String _indonesianDayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Sen';
      case DateTime.tuesday:
        return 'Sel';
      case DateTime.wednesday:
        return 'Rab';
      case DateTime.thursday:
        return 'Kam';
      case DateTime.friday:
        return 'Jum';
      case DateTime.saturday:
        return 'Sab';
      case DateTime.sunday:
        return 'Min';
      default:
        return '';
    }
  }
}