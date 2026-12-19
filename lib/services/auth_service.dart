import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart' show Firebase;

import '../storage/prefs_helper.dart';
import 'firebase_service.dart';

/// Representasi user terautentikasi yang seragam untuk mode Firebase maupun lokal.
class AuthUser {
  final String uid;
  final String email;
  final String? displayName;

  const AuthUser({
    required this.uid,
    required this.email,
    this.displayName,
  });
}

/// Layanan autentikasi yang mendukung Firebase Authentication saat aktif
/// dan fallback sesi lokal untuk pengujian/pengembangan offline.
class AuthService {
  final PrefsHelper _prefsHelper;
  final FirebaseService _firebaseService;
  final StreamController<AuthUser?> _localAuthController =
      StreamController<AuthUser?>.broadcast();

  final Map<String, String> _localAccounts = {
    'mahasiswa@kebiasaanku.id': '123456',
  };
  final Map<String, String> _localDisplayNames = {
    'mahasiswa@kebiasaanku.id': 'Mahasiswa',
  };

  AuthUser? _localUser;

  AuthService({
    PrefsHelper? prefsHelper,
    FirebaseService? firebaseService,
  }) : _prefsHelper = prefsHelper ?? PrefsHelper(),
       _firebaseService = firebaseService ?? FirebaseService();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  AuthUser? get currentUser {
    if (isFirebaseReady) {
      final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
      if (fbUser == null) return null;
      return AuthUser(
        uid: fbUser.uid,
        email: fbUser.email ?? '',
        displayName: fbUser.displayName,
      );
    }
    return _localUser;
  }

  String? get activeUserId => currentUser?.uid;
  String? get activeEmail => currentUser?.email;
  String? get activeDisplayName => currentUser?.displayName;
  bool get isLoggedIn => currentUser != null;

  Stream<AuthUser?> get authStateChanges {
    if (isFirebaseReady) {
      return fb_auth.FirebaseAuth.instance.authStateChanges().map((user) {
        if (user == null) return null;
        return AuthUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
        );
      });
    }
    return _localAuthController.stream;
  }

  /// Memulihkan sesi lokal jika aplikasi berjalan dalam mode tanpa konfigurasi Firebase.
  Future<void> restoreSession() async {
    if (isFirebaseReady) return;
    final lastEmail = await _prefsHelper.getLastUserEmail();
    if (lastEmail != null && lastEmail.isNotEmpty) {
      _localUser = AuthUser(
        uid: lastEmail,
        email: lastEmail,
        displayName: _localDisplayNames[lastEmail],
      );
      _localAuthController.add(_localUser);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cleanName = displayName?.trim();

    if (isFirebaseReady) {
      final credential = await fb_auth.FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );
      final user = credential.user;
      if (user != null) {
        if (cleanName != null && cleanName.isNotEmpty) {
          try {
            await user.updateDisplayName(cleanName);
          } catch (_) {}
        }
        final resolvedName =
            (cleanName != null && cleanName.isNotEmpty)
                ? cleanName
                : user.displayName;
        try {
          await _firebaseService.saveUserProfile(
            userId: user.uid,
            email: user.email ?? normalizedEmail,
            displayName: resolvedName,
          );
        } catch (_) {}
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
    if (cleanName != null && cleanName.isNotEmpty) {
      _localDisplayNames[normalizedEmail] = cleanName;
    }
    _localUser = AuthUser(
      uid: normalizedEmail,
      email: normalizedEmail,
      displayName: _localDisplayNames[normalizedEmail],
    );
    await _prefsHelper.saveLastUserEmail(normalizedEmail);
    _localAuthController.add(_localUser);
    return true;
  }

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cleanName = displayName?.trim();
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
        if (cleanName != null && cleanName.isNotEmpty) {
          try {
            await user.updateDisplayName(cleanName);
          } catch (_) {}
        }
        try {
          await _firebaseService.saveUserProfile(
            userId: user.uid,
            email: user.email ?? normalizedEmail,
            displayName: cleanName,
          );
        } catch (_) {}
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
    if (cleanName != null && cleanName.isNotEmpty) {
      _localDisplayNames[normalizedEmail] = cleanName;
    }
    _localUser = AuthUser(
      uid: normalizedEmail,
      email: normalizedEmail,
      displayName: _localDisplayNames[normalizedEmail],
    );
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
