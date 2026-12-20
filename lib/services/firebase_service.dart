import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../storage/prefs_helper.dart';

/// Handler top-level wajib untuk pesan FCM saat aplikasi berada di background / terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

/// Layanan integrasi Cloud Firestore (CRUD + Realtime StreamBuilder) dan FCM.
class FirebaseService {
  static final ValueNotifier<String?> lastNotificationGlobal =
      ValueNotifier(null);
  static bool _listenersAttached = false;
  static String? _activeMessagingUserId;

  final ValueNotifier<String?> lastNotificationNotifier =
      lastNotificationGlobal;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _habitsRef(String userId) {
    return _firestore.collection('users').doc(userId).collection('habits');
  }

  CollectionReference<Map<String, dynamic>> _logsRef(String userId) {
    return _firestore.collection('users').doc(userId).collection('habit_logs');
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String userId) {
    return _firestore.collection('users').doc(userId);
  }

  /// Stream realtime kebiasaan milik pengguna untuk StreamBuilder.
  Stream<List<HabitModel>> watchHabits(String userId) {
    if (!isFirebaseReady) {
      return const Stream<List<HabitModel>>.empty();
    }
    return _habitsRef(userId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => HabitModel.fromMap({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  /// Stream realtime catatan harian milik pengguna untuk StreamBuilder.
  Stream<List<HabitLogModel>> watchHabitLogs(
    String userId, {
    String? habitId,
  }) {
    if (!isFirebaseReady) {
      return const Stream<List<HabitLogModel>>.empty();
    }
    Query<Map<String, dynamic>> query = _logsRef(userId);
    if (habitId != null) {
      query = query.where('habitId', isEqualTo: habitId);
    }
    return query.snapshots().map(
      (snap) => snap.docs
          .map((doc) => HabitLogModel.fromMap({...doc.data(), 'id': doc.id}))
          .toList(),
    );
  }

  Future<void> upsertHabit(String userId, HabitModel habit) async {
    if (!isFirebaseReady) return;
    await _habitsRef(userId)
        .doc(habit.id)
        .set(habit.copyWith(isSynced: true).toMap(), SetOptions(merge: true));
  }

  Future<void> deleteHabit(String userId, String habitId) async {
    if (!isFirebaseReady) return;
    await _habitsRef(userId).doc(habitId).delete();
    // Hapus juga log terkait di Firestore agar tidak menjadi orphan log.
    final orphanLogs = await _logsRef(userId)
        .where('habitId', isEqualTo: habitId)
        .get();
    for (final doc in orphanLogs.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> upsertHabitLog(String userId, HabitLogModel log) async {
    if (!isFirebaseReady) return;
    await _logsRef(userId)
        .doc(log.id)
        .set(log.copyWith(isSynced: true).toMap(), SetOptions(merge: true));
  }

  Future<void> deleteHabitLog(String userId, String logId) async {
    if (!isFirebaseReady) return;
    await _logsRef(userId).doc(logId).delete();
  }

  Future<List<HabitModel>> fetchRemoteHabits(String userId) async {
    if (!isFirebaseReady) return [];
    final snap = await _habitsRef(
      userId,
    ).get(const GetOptions(source: Source.server));
    return snap.docs
        .map((doc) => HabitModel.fromMap({...doc.data(), 'id': doc.id}))
        .where((h) => !h.isDeleted)
        .toList();
  }

  Future<List<HabitLogModel>> fetchRemoteLogs(String userId) async {
    if (!isFirebaseReady) return [];
    final snap = await _logsRef(
      userId,
    ).get(const GetOptions(source: Source.server));
    return snap.docs
        .map((doc) => HabitLogModel.fromMap({...doc.data(), 'id': doc.id}))
        .toList();
  }

  Future<void> saveUserProfile({
    required String userId,
    required String email,
    String? displayName,
  }) async {
    if (!isFirebaseReady) return;
    final cleanName = displayName?.trim();
    await _userDoc(userId).set({
      'email': email.trim(),
      if (cleanName != null && cleanName.isNotEmpty) 'displayName': cleanName,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  Future<String?> fetchUserDisplayName(String userId) async {
    if (!isFirebaseReady) return null;
    try {
      final snap = await _userDoc(userId).get();
      final name = snap.data()?['displayName']?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {}
    return null;
  }

  Future<void> saveUserSettings({
    required String userId,
    required bool reminderEnabled,
    required String defaultReminderTime,
    String? fcmToken,
  }) async {
    if (!isFirebaseReady) return;
    await _userDoc(userId).set({
      'reminderEnabled': reminderEnabled,
      'defaultReminderTime': defaultReminderTime,
      'fcmToken': ?fcmToken,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  /// Menginisialisasi Firebase Cloud Messaging: izin, token, foreground, background, dan terminated.
  Future<String?> initializeMessaging({
    required PrefsHelper prefsHelper,
    String? userId,
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onOpenedFromNotification,
  }) async {
    if (!isFirebaseReady) return null;

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return null;
    }

    _activeMessagingUserId = userId;

    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    if (token != null && token.isNotEmpty) {
      await prefsHelper.saveFcmToken(token);
      if (userId != null) {
        await _userDoc(userId).set({
          'fcmToken': token,
          'updatedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      }
    }

    if (_listenersAttached) {
      return token;
    }
    _listenersAttached = true;

    _subscriptions.add(
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((newToken) async {
        await prefsHelper.saveFcmToken(newToken);
        final uid = _activeMessagingUserId;
        if (uid != null) {
          await _userDoc(uid).set({
            'fcmToken': newToken,
            'updatedAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));
        }
      }),
    );

    // Kondisi Foreground
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
        final body = message.notification?.body ?? 'Waktunya cek kebiasaan harianmu!';
        lastNotificationNotifier.value = '[Foreground] $title: $body';
        onForegroundMessage?.call(message);
      }),
    );

    // Kondisi Background (saat pengguna mengetuk notifikasi)
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
        final body = message.notification?.body ?? 'Notifikasi dibuka.';
        lastNotificationNotifier.value = '[Background] $title: $body';
        onOpenedFromNotification?.call(message);
      }),
    );

    // Kondisi Terminated (saat aplikasi dibuka dari kondisi tertutup)
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      final title = initialMessage.notification?.title ?? 'Pengingat KebiasaanKu';
      final body = initialMessage.notification?.body ?? 'Dibuka dari notifikasi.';
      lastNotificationNotifier.value = '[Terminated] $title: $body';
      onOpenedFromNotification?.call(initialMessage);
    }

    return token;
  }

  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
  }
}
