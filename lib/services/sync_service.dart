import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../storage/prefs_helper.dart';
import '../storage/sqlite_helper.dart';
import 'firebase_service.dart';

/// Hasil proses sinkronisasi data lokal SQLite ke Cloud Firestore.
class SyncResult {
  final int pushedHabits;
  final int pushedLogs;
  final int pulledHabits;
  final int pulledLogs;
  final bool syncedToCloud;
  final String message;

  const SyncResult({
    this.pushedHabits = 0,
    this.pushedLogs = 0,
    this.pulledHabits = 0,
    this.pulledLogs = 0,
    this.syncedToCloud = false,
    required this.message,
  });
}

/// Menjalankan sinkronisasi dua arah antara SQLite lokal dan Cloud Firestore (offline-first).
class SyncService {
  static const Duration networkTimeout = Duration(seconds: 6);

  final SqliteHelper _sqliteHelper;
  final FirebaseService _firebaseService;
  final PrefsHelper _prefsHelper;

  SyncService({
    SqliteHelper? sqliteHelper,
    FirebaseService? firebaseService,
    PrefsHelper? prefsHelper,
  }) : _sqliteHelper = sqliteHelper ?? SqliteHelper(),
       _firebaseService = firebaseService ?? FirebaseService(),
       _prefsHelper = prefsHelper ?? PrefsHelper();

  Future<int> countPendingSync(String userId) {
    return _sqliteHelper.countUnsyncedItems(userId);
  }

  Future<SyncResult> syncAll(String userId) async {
    if (!_firebaseService.isFirebaseReady) {
      final pending = await _sqliteHelper.countUnsyncedItems(userId);
      return SyncResult(
        syncedToCloud: false,
        message: pending > 0
            ? 'Mode offline/lokal aktif. $pending perubahan tersimpan aman di SQLite.'
            : 'Mode offline/lokal aktif. Semua data tersimpan di SQLite.',
      );
    }

    int pushedHabits = 0;
    int pushedLogs = 0;
    int pulledHabits = 0;
    int pulledLogs = 0;

    try {
      // 1. Push kebiasaan yang belum tersinkron dari SQLite -> Firestore
      final unsyncedHabits = await _sqliteHelper.getUnsyncedHabits(userId);
      for (final habit in unsyncedHabits) {
        if (habit.isDeleted) {
          await _firebaseService
              .deleteHabit(userId, habit.id)
              .timeout(networkTimeout);
          await _sqliteHelper.hardDeleteHabit(habit.id);
        } else {
          await _firebaseService
              .upsertHabit(userId, habit)
              .timeout(networkTimeout);
          await _sqliteHelper.markHabitSynced(habit.id);
        }
        pushedHabits++;
      }

      // 2. Push log harian yang belum tersinkron dari SQLite -> Firestore
      final unsyncedLogs = await _sqliteHelper.getUnsyncedLogs(userId);
      for (final log in unsyncedLogs) {
        if (!log.isCompleted) {
          await _firebaseService
              .deleteHabitLog(userId, log.id)
              .timeout(networkTimeout);
        } else {
          await _firebaseService
              .upsertHabitLog(userId, log)
              .timeout(networkTimeout);
        }
        await _sqliteHelper.markLogSynced(log.id);
        pushedLogs++;
      }

      // 3. Pull data terbaru dari Firestore -> SQLite (tanpa menimpa perubahan lokal yang belum sync)
      final remoteHabits = await _firebaseService
          .fetchRemoteHabits(userId)
          .timeout(networkTimeout);
      final localHabits = await _sqliteHelper.getHabits(userId);
      final localHabitMap = {for (final h in localHabits) h.id: h};

      for (final remote in remoteHabits) {
        final local = localHabitMap[remote.id];
        if (local == null ||
            (local.isSynced &&
                remote.updatedAt.compareTo(local.updatedAt) > 0)) {
          await _sqliteHelper.upsertHabit(remote.copyWith(isSynced: true));
          pulledHabits++;
        }
      }

      // Ambil daftar ID kebiasaan aktif di SQLite agar log yatim (parent sudah dihapus)
      // tidak memicu error FOREIGN KEY constraint failed.
      final activeHabitIds = (await _sqliteHelper.getHabits(userId))
          .map((h) => h.id)
          .toSet();

      final remoteLogs = await _firebaseService
          .fetchRemoteLogs(userId)
          .timeout(networkTimeout);
      final localLogs = await _sqliteHelper.getHabitLogs(userId);
      final localLogMap = {for (final l in localLogs) l.id: l};

      for (final remoteLog in remoteLogs) {
        if (!activeHabitIds.contains(remoteLog.habitId)) {
          // Bersihkan orphan log di Firestore agar tidak terus ditarik ulang.
          unawaited(
            _firebaseService
                .deleteHabitLog(userId, remoteLog.id)
                .catchError((_) {}),
          );
          continue;
        }
        final localLog = localLogMap[remoteLog.id];
        if (localLog == null ||
            (localLog.isSynced &&
                remoteLog.updatedAt.compareTo(localLog.updatedAt) > 0)) {
          await _sqliteHelper.upsertHabitLog(
            remoteLog.copyWith(isSynced: true),
          );
          pulledLogs++;
        }
      }

      await _prefsHelper.saveLastSyncAt(DateTime.now().toIso8601String());

      return SyncResult(
        pushedHabits: pushedHabits,
        pushedLogs: pushedLogs,
        pulledHabits: pulledHabits,
        pulledLogs: pulledLogs,
        syncedToCloud: true,
        message: 'Sinkronisasi ke Cloud Firestore berhasil.',
      );
    } on TimeoutException {
      return SyncResult(
        pushedHabits: pushedHabits,
        pushedLogs: pushedLogs,
        syncedToCloud: false,
        message:
            'Sinkronisasi tertunda (koneksi timeout): data tersimpan di SQLite.',
      );
    } on FirebaseException catch (e) {
      debugPrint('SyncService FirebaseException (${e.code}): ${e.message}');
      final msg = e.code == 'permission-denied'
          ? 'Sinkronisasi ditolak oleh Firestore Security Rules. Publikasikan firestore.rules terlebih dahulu.'
          : (e.code == 'unavailable'
                ? 'Sinkronisasi tertunda (offline): data tetap tersimpan di SQLite.'
                : 'Sinkronisasi tertunda (${e.code}): data tetap tersimpan di SQLite.');
      return SyncResult(
        pushedHabits: pushedHabits,
        pushedLogs: pushedLogs,
        syncedToCloud: false,
        message: msg,
      );
    } catch (e) {
      debugPrint('SyncService error: $e');
      return SyncResult(
        pushedHabits: pushedHabits,
        pushedLogs: pushedLogs,
        syncedToCloud: false,
        message: 'Sinkronisasi gagal: $e',
      );
    }
  }

  /// Menyimpan perubahan lokal SQLite sebagai tersinkron jika berhasil ke Firestore.
  /// Menggunakan timeout singkat agar saat offline UI tidak menunggu lama.
  Future<void> syncSingleHabit(String userId, HabitModel habit) async {
    if (!_firebaseService.isFirebaseReady) return;
    try {
      if (habit.isDeleted) {
        await _firebaseService
            .deleteHabit(userId, habit.id)
            .timeout(networkTimeout);
        await _sqliteHelper.hardDeleteHabit(habit.id);
      } else {
        await _firebaseService
            .upsertHabit(userId, habit)
            .timeout(networkTimeout);
        await _sqliteHelper.markHabitSynced(habit.id);
      }
    } catch (_) {}
  }

  Future<void> syncSingleLog(String userId, HabitLogModel log) async {
    if (!_firebaseService.isFirebaseReady) return;
    try {
      if (!log.isCompleted) {
        await _firebaseService
            .deleteHabitLog(userId, log.id)
            .timeout(networkTimeout);
      } else {
        await _firebaseService
            .upsertHabitLog(userId, log)
            .timeout(networkTimeout);
      }
      await _sqliteHelper.markLogSynced(log.id);
    } catch (_) {}
  }
}
