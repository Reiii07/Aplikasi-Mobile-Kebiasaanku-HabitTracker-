import '../models/habit_log_model.dart';
import '../models/habit_model.dart';

class HabitService {
  final List<HabitModel> _habits = [
    HabitModel(
      id: 'h1',
      userId: 'local-user',
      title: 'Belajar Flutter & Dart',
      targetPerWeek: 5,
      durationMinutes: 30,
      reminderTime: '20:00',
      isSynced: true,
    ),
    HabitModel(
      id: 'h2',
      userId: 'local-user',
      title: 'Olahraga Ringan',
      targetPerWeek: 3,
      durationMinutes: 20,
      reminderTime: '06:30',
      isSynced: true,
    ),
  ];

  final List<HabitLogModel> _logs = [];

  Future<List<HabitModel>> fetchHabits({String userId = 'local-user'}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _habits.where((h) => h.userId == userId).toList();
  }

  Future<List<HabitLogModel>> fetchTodayLogs() async {
    await Future.delayed(const Duration(milliseconds: 150));
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    return _logs.where((l) => l.logDate == todayStr && l.isCompleted).toList();
  }

  Future<void> saveHabit(HabitModel habit) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) {
      _habits[idx] = habit;
    } else {
      _habits.add(habit);
    }
  }

  Future<void> deleteHabit(String habitId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _habits.removeWhere((h) => h.id == habitId);
    _logs.removeWhere((l) => l.habitId == habitId);
  }

  Future<void> saveLog(HabitLogModel log) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final idx = _logs.indexWhere((l) => l.id == log.id);
    if (idx >= 0) {
      _logs[idx] = log;
    } else {
      _logs.add(log);
    }
  }

  Future<void> removeTodayLog(String habitId, String logDate) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _logs.removeWhere((l) => l.habitId == habitId && l.logDate == logDate);
  }
}