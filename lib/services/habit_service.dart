import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../storage/sqlite_helper.dart';
import 'sync_service.dart';

/// Repository offline-first untuk data Kebiasaan dan Catatan Harian.
/// Seluruh pembacaan dan penulisan utama masuk ke SQLite terlebih dahulu,
/// lalu disinkronkan secara best-effort ke Cloud Firestore melalui SyncService.
class HabitService {
  final SqliteHelper _sqliteHelper;
  final SyncService _syncService;
  final Set<String> _seededUsers = <String>{};

  HabitService({
    SqliteHelper? sqliteHelper,
    SyncService? syncService,
  }) : _sqliteHelper = sqliteHelper ?? SqliteHelper(),
       _syncService = syncService ?? SyncService(sqliteHelper: sqliteHelper);

  Future<List<HabitModel>> fetchHabits({
    required String userId,
    bool seedIfEmpty = true,
  }) async {
    var habits = await _sqliteHelper.getHabits(userId);
    if (habits.isEmpty && seedIfEmpty && !_seededUsers.contains(userId)) {
      _seededUsers.add(userId);
      final existingLogs = await _sqliteHelper.getHabitLogs(userId);
      if (existingLogs.isEmpty) {
        final starters = _buildStarterHabits(userId);
        for (final habit in starters) {
          await _sqliteHelper.upsertHabit(habit);
        }
        habits = await _sqliteHelper.getHabits(userId);
      }
    }
    return habits;
  }

  Future<List<HabitLogModel>> fetchLogs({
    required String userId,
    String? habitId,
    String? startDate,
    String? endDate,
  }) async {
    return _sqliteHelper.getHabitLogs(
      userId,
      habitId: habitId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<List<HabitLogModel>> fetchTodayLogs({required String userId}) async {
    final todayStr = _formatDate(DateTime.now());
    return _sqliteHelper.getLogsByDate(userId, todayStr);
  }

  Future<void> saveHabit(HabitModel habit) async {
    final localHabit = habit.copyWith(
      isSynced: false,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _sqliteHelper.upsertHabit(localHabit);
    await _syncService.syncSingleHabit(localHabit.userId, localHabit);
  }

  Future<void> deleteHabit(String userId, String habitId) async {
    await _sqliteHelper.softDeleteHabit(habitId);
    final deleted = await _sqliteHelper.getHabitById(habitId);
    if (deleted != null) {
      await _syncService.syncSingleHabit(userId, deleted);
    }
  }

  Future<void> saveLog(HabitLogModel log) async {
    final localLog = log.copyWith(
      isSynced: false,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _sqliteHelper.upsertHabitLog(localLog);
    await _syncService.syncSingleLog(localLog.userId, localLog);
  }

  Future<void> removeLog(String userId, String habitId, String logDate) async {
    final logId = 'log_${habitId}_$logDate';
    await _sqliteHelper.deleteHabitLog(habitId, logDate);
    await _syncService.syncSingleLog(
      userId,
      HabitLogModel(
        id: logId,
        habitId: habitId,
        userId: userId,
        logDate: logDate,
        isCompleted: false,
      ),
    );
  }

  Future<int> countPendingSync(String userId) {
    return _syncService.countPendingSync(userId);
  }

  Future<SyncResult> syncNow(String userId) {
    return _syncService.syncAll(userId);
  }

  List<HabitModel> _buildStarterHabits(String userId) {
    return [
      HabitModel(
        id: 'starter_belajar_$userId',
        userId: userId,
        title: 'Belajar Rutin & Review Materi',
        category: 'Belajar',
        targetPerWeek: 5,
        durationMinutes: 45,
        reminderTime: '19:30',
        isSynced: false,
      ),
      HabitModel(
        id: 'starter_olahraga_$userId',
        userId: userId,
        title: 'Olahraga Pagi / Jalan Kaki',
        category: 'Olahraga',
        targetPerWeek: 4,
        durationMinutes: 30,
        reminderTime: '06:30',
        isSynced: false,
      ),
      HabitModel(
        id: 'starter_tidur_$userId',
        userId: userId,
        title: 'Tidur Teratur Sebelum 23:00',
        category: 'Tidur Teratur',
        targetPerWeek: 7,
        durationMinutes: 480,
        reminderTime: '22:30',
        isSynced: false,
      ),
    ];
  }

  static String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
