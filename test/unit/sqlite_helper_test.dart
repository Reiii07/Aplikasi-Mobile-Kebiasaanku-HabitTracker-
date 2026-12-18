import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/habit_log_model.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/storage/sqlite_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SqliteHelper sqliteHelper;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    sqliteHelper = SqliteHelper(
      dbPath: inMemoryDatabasePath,
      databaseFactory: databaseFactoryFfi,
    );
    await sqliteHelper.database;
  });

  tearDown(() async {
    await sqliteHelper.close();
  });

  group('SqliteHelper CRUD Unit Tests', () {
    test('creates, reads, updates, and soft-deletes habits', () async {
      final habit = HabitModel(
        id: 'h-sqlite-1',
        userId: 'user-1',
        title: 'Tidur Teratur',
        category: 'Tidur Teratur',
        targetPerWeek: 7,
        durationMinutes: 480,
        reminderTime: '22:30',
        isSynced: false,
      );

      await sqliteHelper.upsertHabit(habit);
      var list = await sqliteHelper.getHabits('user-1');
      expect(list.length, 1);
      expect(list.first.title, 'Tidur Teratur');

      await sqliteHelper.upsertHabit(habit.copyWith(title: 'Tidur 22:00'));
      list = await sqliteHelper.getHabits('user-1');
      expect(list.first.title, 'Tidur 22:00');

      await sqliteHelper.markHabitSynced('h-sqlite-1');
      final unsynced = await sqliteHelper.getUnsyncedHabits('user-1');
      expect(unsynced, isEmpty);

      await sqliteHelper.softDeleteHabit('h-sqlite-1');
      final activeAfterDelete = await sqliteHelper.getHabits('user-1');
      expect(activeAfterDelete, isEmpty);
    });

    test('creates, queries, and counts unsynced habit_logs', () async {
      await sqliteHelper.upsertHabit(
        HabitModel(
          id: 'h-log-test',
          userId: 'user-1',
          title: 'Olahraga',
          targetPerWeek: 4,
          reminderTime: '06:30',
          isSynced: true,
        ),
      );

      final log = HabitLogModel(
        id: 'log_1',
        habitId: 'h-log-test',
        userId: 'user-1',
        logDate: '2026-12-18',
        isCompleted: true,
        quickNote: 'Lari 3 km',
        isSynced: false,
      );
      await sqliteHelper.upsertHabitLog(log);

      final logs = await sqliteHelper.getLogsByDate('user-1', '2026-12-18');
      expect(logs.length, 1);
      expect(logs.first.quickNote, 'Lari 3 km');

      expect(await sqliteHelper.countUnsyncedItems('user-1'), 1);

      await sqliteHelper.markLogSynced('log_1');
      expect(await sqliteHelper.countUnsyncedItems('user-1'), 0);

      await sqliteHelper.deleteHabitLog('h-log-test', '2026-12-18');
      final remaining = await sqliteHelper.getLogsByDate('user-1', '2026-12-18');
      expect(remaining, isEmpty);
    });
  });
}
