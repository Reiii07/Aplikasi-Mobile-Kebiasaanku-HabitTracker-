import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import 'pages/home_habit_page.dart';
import 'pages/login_page.dart';
import 'services/firebase_service.dart';
import 'state/app_settings_provider.dart';
import 'state/auth_provider.dart';
import 'state/habit_provider.dart';
import 'storage/prefs_helper.dart';

/// Gerbang autentikasi yang menjaga sesi pengguna tetap aktif (Firebase Auth / sesi lokal)
/// dan menginisialisasi data pengguna serta FCM saat berhasil masuk.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _loadedForUserId;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (!mounted || _bootstrapped) return;
    _bootstrapped = true;

    final auth = context.read<AuthProvider>();
    final settings = context.read<AppSettingsProvider>();

    await Future.wait([
      auth.initialize(),
      settings.loadSettings(),
    ]);

    if (!mounted) return;
    if (auth.isLoggedIn && auth.userId != null) {
      await _onAuthenticated(auth.userId!);
    }
  }

  Future<void> _onAuthenticated(String userId) async {
    if (_loadedForUserId == userId) return;
    _loadedForUserId = userId;

    final habitProvider = context.read<HabitProvider>();
    final settingsProvider = context.read<AppSettingsProvider>();

    await habitProvider.loadInitialData(userId: userId);

    final firebaseService = FirebaseService();
    if (firebaseService.isFirebaseReady) {
      unawaited(habitProvider.syncNow());
      final token = await firebaseService.initializeMessaging(
        prefsHelper: PrefsHelper(),
        userId: userId,
        onForegroundMessage: (message) {
          final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
          final body =
              message.notification?.body ?? 'Waktunya cek kebiasaan harianmu!';
          rootScaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(content: Text('$title — $body')),
          );
        },
        onOpenedFromNotification: (message) {
          final title = message.notification?.title ?? 'Pengingat KebiasaanKu';
          final body = message.notification?.body ?? 'Notifikasi dibuka.';
          rootScaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(content: Text('$title — $body')),
          );
        },
      );
      if (mounted && token != null) {
        settingsProvider.setFcmToken(token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (!auth.isInitialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (auth.isLoggedIn) {
          final uid = auth.userId ?? 'local-user';
          if (_loadedForUserId != uid) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _onAuthenticated(uid);
            });
          }
          return const HomeHabitPage();
        }

        _loadedForUserId = null;
        return const LoginPage();
      },
    );
  }
}
