import 'package:flutter_test/flutter_test.dart';
import 'package:kebiasaanku/models/habit_log_model.dart';
import 'package:kebiasaanku/models/habit_model.dart';
import 'package:kebiasaanku/services/firebase_service.dart';
import 'package:kebiasaanku/services/sync_service.dart';
import 'package:kebiasaanku/storage/sqlite_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_services.dart';

class _FakeCloudFirebaseService extends FirebaseService {
  final List<HabitModel> remoteHabits;
  final List<HabitLogModel> remoteLogs;
  final List<String> deletedLogIds = [];
  final List<HabitLogModel> upsertedLogs = [];

  _FakeCloudFirebaseService({
    required this.remoteHabits,
    required this.remoteLogs,
  });

  @override
  bool get isFirebaseReady => true;

  @override
  Future<List<HabitModel>> fetchRemoteHabits(String userId) async =>
      remoteHabits;

  @override
  Future<List<HabitLogModel>> fetchRemoteLogs(String userId) async =>
      remoteLogs;

  @override
  Future<void> upsertHabitLog(String userId, HabitLogModel log) async {
    upsertedLogs.add(log);
  }

  @override
  Future<void> deleteHabitLog(String userId, String logId) async {
    deletedLogIds.add(logId);
  }
}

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

  test('SyncService skips and cleans up orphan remote habit_logs without failing FK', () async {
    final activeHabit = HabitModel(
      id: 'h-active',
      userId: 'u1',
      title: 'Olahraga',
      targetPerWeek: 3,
      reminderTime: '06:30',
      isSynced: true,
    );
    final validLog = HabitLogModel(
      id: 'log_active',
      habitId: 'h-active',
      userId: 'u1',
      logDate: '2026-12-20',
      isCompleted: true,
    );
    final orphanLog = HabitLogModel(
      id: 'log_orphan',
      habitId: 'h-deleted-earlier',
      userId: 'u1',
      logDate: '2026-12-19',
      isCompleted: true,
    );

    final fakeFirebase = _FakeCloudFirebaseService(
      remoteHabits: [activeHabit],
      remoteLogs: [validLog, orphanLog],
    );

    final syncService = SyncService(
      sqliteHelper: sqliteHelper,
      firebaseService: fakeFirebase,
      prefsHelper: FakePrefsHelper(),
    );

    final result = await syncService.syncAll('u1');

    expect(result.syncedToCloud, isTrue);
    expect(result.pulledHabits, 1);
    expect(result.pulledLogs, 1);
    expect(fakeFirebase.deletedLogIds, contains('log_orphan'));

    final savedLogs = await sqliteHelper.getHabitLogs('u1');
    expect(savedLogs.length, 1);
    expect(savedLogs.first.id, 'log_active');
  });

  test('SyncService pushes incomplete (Belum selesai) daily log to Firestore', () async {
    final habit = HabitModel(
      id: 'h1',
      userId: 'u1',
      title: 'Tidur Teratur',
      targetPerWeek: 7,
      reminderTime: '22:30',
      isSynced: true,
    );
    await sqliteHelper.upsertHabit(habit);
    await sqliteHelper.upsertHabitLog(
      HabitLogModel(
        id: 'log_h1_2026-12-21',
        habitId: 'h1',
        userId: 'u1',
        logDate: '2026-12-21',
        isCompleted: false,
        quickNote: 'Belum tidur tepat waktu',
        isSynced: false,
      ),
    );

    final fakeFirebase = _FakeCloudFirebaseService(
      remoteHabits: [habit],
      remoteLogs: [],
    );
    final syncService = SyncService(
      sqliteHelper: sqliteHelper,
      firebaseService: fakeFirebase,
      prefsHelper: FakePrefsHelper(),
    );

    final result = await syncService.syncAll('u1');
    expect(result.syncedToCloud, isTrue);
    expect(result.pushedLogs, 1);
    expect(fakeFirebase.upsertedLogs.length, 1);
    expect(fakeFirebase.upsertedLogs.first.isCompleted, isFalse);
  });
}
