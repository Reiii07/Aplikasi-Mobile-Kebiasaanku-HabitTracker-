import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

/// Provider autentikasi yang membungkus AuthService dan memantau perubahan sesi aktif.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<AuthUser?>? _authSub;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService() {
    _authSub = _authService.authStateChanges.listen((_) {
      notifyListeners();
    });
  }

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _authService.isLoggedIn;
  bool get isFirebaseBacked => _authService.isFirebaseReady;
  String? get userId => _authService.activeUserId;
  String? get userEmail => _authService.activeEmail;
  String? get displayName => _authService.activeDisplayName;
  String? get errorMessage => _errorMessage;
  Stream<AuthUser?> get authStateChanges => _authService.authStateChanges;

  Future<void> initialize() async {
    if (_isInitialized) return;
    await _authService.restoreSession();
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _authService.login(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (!success) {
        _errorMessage =
            'Email belum terdaftar atau kata sandi salah. Silakan daftar dulu jika belum punya akun.';
      }
      return success;
    } catch (e) {
      _errorMessage = 'Gagal masuk: ${_friendlyError(e)}';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (!success) {
        _errorMessage =
            'Pendaftaran gagal. Email mungkin sudah terdaftar atau format tidak valid.';
      }
      return success;
    } catch (e) {
      _errorMessage = 'Gagal mendaftar: ${_friendlyError(e)}';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _authService.resetPassword(
        email: email,
        newPassword: newPassword,
      );
      if (!success) {
        _errorMessage =
            'Email tidak ditemukan atau kata sandi baru minimal 6 karakter.';
      }
      return success;
    } catch (e) {
      _errorMessage = 'Gagal mereset kata sandi: ${_friendlyError(e)}';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.logout();
      _errorMessage = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau kata sandi salah.';
        case 'email-already-in-use':
          return 'Email sudah terdaftar. Silakan masuk.';
        case 'weak-password':
          return 'Kata sandi terlalu lemah (minimal 6 karakter).';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        default:
          return e.message ?? e.code;
      }
    }
    final text = e.toString();
    return text.replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
