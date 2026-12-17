import 'package:flutter/material.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/quote_model.dart';
import '../services/habit_service.dart';
import '../services/quote_service.dart';

class HabitProvider extends ChangeNotifier {
  final HabitService _habitService;
  final QuoteService _quoteService;

  HabitProvider({HabitService? habitService, QuoteService? quoteService})
    : _habitService = habitService ?? HabitService(),
      _quoteService = quoteService ?? QuoteService();

  List<HabitModel> _habits = [];
  final Map<String, HabitLogModel> _todayLogs = {};
  QuoteModel _quote = QuoteModel(
    id: 1,
    quote: 'Konsistensi kecil setiap hari mengalahkan usaha besar yang jarang dilakukan.',
    author: 'KebiasaanKu',
  );

  bool _isLoading = false;
  String? _errorMessage;

  List<HabitModel> get habits => List.unmodifiable(_habits);
  Map<String, HabitLogModel> get todayLogs => Map.unmodifiable(_todayLogs);
  QuoteModel get quote => _quote;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get completedTodayCount =>
      _todayLogs.values.where((log) => log.isCompleted).length;

  double get completionRatioToday {
    if (_habits.isEmpty) return 0.0;
    return completedTodayCount / _habits.length;
  }

  int get currentStreak {
    if (completedTodayCount == 0) return 0;
    return completedTodayCount;
  }

  Future<void> loadInitialData({String userId = 'local-user'}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _habitService.fetchHabits(userId: userId),
        _habitService.fetchTodayLogs(),
        _quoteService.fetchDailyQuote(),
      ]);

      _habits = results[0] as List<HabitModel>;
      final logs = results[1] as List<HabitLogModel>;
      _todayLogs
        ..clear()
        ..addEntries(logs.map((l) => MapEntry(l.habitId, l)));
      _quote = results[2] as QuoteModel;
    } catch (e) {
      _errorMessage = 'Gagal memuat data kebiasaan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addOrUpdateHabit(HabitModel habit) async {
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index >= 0) {
      _habits[index] = habit;
    } else {
      _habits.add(habit);
    }
    notifyListeners();

    await _habitService.saveHabit(habit);
  }

  Future<void> deleteHabit(String habitId) async {
    _habits.removeWhere((h) => h.id == habitId);
    _todayLogs.remove(habitId);
    notifyListeners();

    await _habitService.deleteHabit(habitId);
  }

  Future<void> toggleHabitCompletion(
    HabitModel habit, {
    required bool isCompleted,
    String quickNote = '',
  }) async {
    final todayStr = DateTime.now().toIso8601String().split('T').first;

    if (isCompleted) {
      final log = HabitLogModel(
        id: 'log_${habit.id}_$todayStr',
        habitId: habit.id,
        logDate: todayStr,
        isCompleted: true,
        quickNote: quickNote.trim(),
      );
      _todayLogs[habit.id] = log;
      notifyListeners();
      await _habitService.saveLog(log);
    } else {
      _todayLogs.remove(habit.id);
      notifyListeners();
      await _habitService.removeTodayLog(habit.id, todayStr);
    }
  }

  Future<void> refreshQuote() async {
    _quote = await _quoteService.fetchDailyQuote();
    notifyListeners();
  }
}
