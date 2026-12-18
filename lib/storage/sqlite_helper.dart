import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';

/// Helper SQLite dengan 2 tabel (`habits` dan `habit_logs`) menggunakan parameterized query.
class SqliteHelper {
  static const String tableHabits = 'habits';
  static const String tableHabitLogs = 'habit_logs';
  static const int _dbVersion = 1;

  final String? _customPath;
  final DatabaseFactory? _customFactory;
  Database? _db;

  SqliteHelper({String? dbPath, DatabaseFactory? databaseFactory})
    : _customPath = dbPath,
      _customFactory = databaseFactory;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;

    final factory = _customFactory ?? databaseFactory;
    final path =
        _customPath ?? p.join(await getDatabasesPath(), 'kebiasaanku.db');

    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableHabits (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        target_per_week INTEGER NOT NULL,
        duration_minutes INTEGER,
        reminder_time TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableHabitLogs (
        id TEXT PRIMARY KEY,
        habit_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        log_date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        quick_note TEXT NOT NULL DEFAULT '',
        is_synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (habit_id) REFERENCES $tableHabits (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_habits_user ON $tableHabits (user_id, is_deleted)',
    );
    await db.execute(
      'CREATE INDEX idx_logs_user_date ON $tableHabitLogs (user_id, log_date)',
    );
  }

  // ==================== CRUD TABEL HABITS ====================

  Future<void> upsertHabit(HabitModel habit) async {
    final db = await database;
    await db.insert(
      tableHabits,
      habit.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HabitModel>> getHabits(String userId) async {
    final db = await database;
    final rows = await db.query(
      tableHabits,
      where: 'user_id = ? AND is_deleted = ?',
      whereArgs: [userId, 0],
      orderBy: 'reminder_time ASC, title ASC',
    );
    return rows.map(HabitModel.fromMap).toList();
  }

  Future<HabitModel?> getHabitById(String habitId) async {
    final db = await database;
    final rows = await db.query(
      tableHabits,
      where: 'id = ?',
      whereArgs: [habitId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return HabitModel.fromMap(rows.first);
  }

  Future<List<HabitModel>> getUnsyncedHabits(String userId) async {
    final db = await database;
    final rows = await db.query(
      tableHabits,
      where: 'user_id = ? AND is_synced = ?',
      whereArgs: [userId, 0],
    );
    return rows.map(HabitModel.fromMap).toList();
  }

  Future<int> markHabitSynced(String habitId) async {
    final db = await database;
    return db.update(
      tableHabits,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<int> softDeleteHabit(String habitId) async {
    final db = await database;
    return db.update(
      tableHabits,
      {
        'is_deleted': 1,
        'is_synced': 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<int> hardDeleteHabit(String habitId) async {
    final db = await database;
    return db.delete(
      tableHabits,
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  // ==================== CRUD TABEL HABIT_LOGS ====================

  Future<void> upsertHabitLog(HabitLogModel log) async {
    final db = await database;
    await db.insert(
      tableHabitLogs,
      log.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? habitId,
    String? startDate,
    String? endDate,
  }) async {
    final db = await database;
    final conditions = <String>['user_id = ?'];
    final args = <Object?>[userId];

    if (habitId != null) {
      conditions.add('habit_id = ?');
      args.add(habitId);
    }
    if (startDate != null) {
      conditions.add('log_date >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      conditions.add('log_date <= ?');
      args.add(endDate);
    }

    final rows = await db.query(
      tableHabitLogs,
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'log_date DESC',
    );
    return rows.map(HabitLogModel.fromMap).toList();
  }

  Future<List<HabitLogModel>> getLogsByDate(
    String userId,
    String logDate,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableHabitLogs,
      where: 'user_id = ? AND log_date = ? AND is_completed = ?',
      whereArgs: [userId, logDate, 1],
    );
    return rows.map(HabitLogModel.fromMap).toList();
  }

  Future<List<HabitLogModel>> getUnsyncedLogs(String userId) async {
    final db = await database;
    final rows = await db.query(
      tableHabitLogs,
      where: 'user_id = ? AND is_synced = ?',
      whereArgs: [userId, 0],
    );
    return rows.map(HabitLogModel.fromMap).toList();
  }

  Future<int> markLogSynced(String logId) async {
    final db = await database;
    return db.update(
      tableHabitLogs,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  Future<int> deleteHabitLog(String habitId, String logDate) async {
    final db = await database;
    return db.delete(
      tableHabitLogs,
      where: 'habit_id = ? AND log_date = ?',
      whereArgs: [habitId, logDate],
    );
  }

  Future<int> countUnsyncedItems(String userId) async {
    final db = await database;
    final habitResult = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $tableHabits WHERE user_id = ? AND is_synced = ?',
      [userId, 0],
    );
    final logResult = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $tableHabitLogs WHERE user_id = ? AND is_synced = ?',
      [userId, 0],
    );
    final habitCount = (habitResult.first['cnt'] as int?) ?? 0;
    final logCount = (logResult.first['cnt'] as int?) ?? 0;
    return habitCount + logCount;
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
      _db = null;
    }
  }
}
