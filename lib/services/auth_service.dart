import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';

import '../storage/prefs_helper.dart';

/// Representasi user terautentikasi yang seragam untuk mode Firebase maupun lokal.
class AuthUser {
  final String uid;
  final String email;

  const AuthUser({required this.uid, required this.email});
}

/// Layanan autentikasi yang mendukung Firebase Authentication saat aktif
/// dan fallback sesi lokal untuk pengujian/pengembangan offline.
class AuthService {
  final PrefsHelper _prefsHelper;
  final StreamController<AuthUser?> _localAuthController =
      StreamController<AuthUser?>.broadcast();

  final Map<String, String> _localAccounts = {
    'mahasiswa@kebiasaanku.id': '123456',
  };

  AuthUser? _localUser;

  AuthService({PrefsHelper? prefsHelper})
    : _prefsHelper = prefsHelper ?? PrefsHelper();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  AuthUser? get currentUser {
    if (isFirebaseReady) {
      final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
      if (fbUser == null) return null;
      return AuthUser(uid: fbUser.uid, email: fbUser.email ?? '');
    }
    return _localUser;
  }

  String? get activeUserId => currentUser?.uid;
  String? get activeEmail => currentUser?.email;
  bool get isLoggedIn => currentUser != null;

  Stream<AuthUser?> get authStateChanges {
    if (isFirebaseReady) {
      return fb_auth.FirebaseAuth.instance.authStateChanges().map((user) {
        if (user == null) return null;
        return AuthUser(uid: user.uid, email: user.email ?? '');
      });
    }
    return _localAuthController.stream;
  }

  /// Memulihkan sesi lokal jika aplikasi berjalan dalam mode tanpa konfigurasi Firebase.
  Future<void> restoreSession() async {
    if (isFirebaseReady) return;
    final lastEmail = await _prefsHelper.getLastUserEmail();
    if (lastEmail != null && lastEmail.isNotEmpty) {
      _localUser = AuthUser(uid: lastEmail, email: lastEmail);
      _localAuthController.add(_localUser);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (isFirebaseReady) {
      final credential = await fb_auth.FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );
      final user = credential.user;
      if (user != null) {
        await _prefsHelper.saveLastUserEmail(user.email ?? normalizedEmail);
        return true;
      }
      return false;
    }

    await Future.delayed(const Duration(milliseconds: 150));
    final savedPassword = _localAccounts[normalizedEmail];
    if (savedPassword == null || savedPassword != password) {
      return false;
    }
    _localUser = AuthUser(uid: normalizedEmail, email: normalizedEmail);
    await _prefsHelper.saveLastUserEmail(normalizedEmail);
    _localAuthController.add(_localUser);
    return true;
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty ||
        !normalizedEmail.contains('@') ||
        password.length < 6) {
      return false;
    }

    if (isFirebaseReady) {
      final credential = await fb_auth.FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );
      final user = credential.user;
      if (user != null) {
        await _prefsHelper.saveLastUserEmail(user.email ?? normalizedEmail);
        return true;
      }
      return false;
    }

    await Future.delayed(const Duration(milliseconds: 150));
    if (_localAccounts.containsKey(normalizedEmail)) {
      return false;
    }
    _localAccounts[normalizedEmail] = password;
    _localUser = AuthUser(uid: normalizedEmail, email: normalizedEmail);
    await _prefsHelper.saveLastUserEmail(normalizedEmail);
    _localAuthController.add(_localUser);
    return true;
  }

  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (isFirebaseReady) {
      await fb_auth.FirebaseAuth.instance.sendPasswordResetEmail(
        email: normalizedEmail,
      );
      return true;
    }

    await Future.delayed(const Duration(milliseconds: 150));
    if (!_localAccounts.containsKey(normalizedEmail) ||
        newPassword.length < 6) {
      return false;
    }
    _localAccounts[normalizedEmail] = newPassword;
    return true;
  }

  Future<void> logout() async {
    if (isFirebaseReady) {
      await fb_auth.FirebaseAuth.instance.signOut();
    } else {
      await Future.delayed(const Duration(milliseconds: 100));
      _localUser = null;
      _localAuthController.add(null);
    }
    await _prefsHelper.saveLastUserEmail(null);
  }

  void dispose() {
    _localAuthController.close();
  }
}
