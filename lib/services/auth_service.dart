class AuthService {
  String? _activeEmail;

  String? get activeEmail => _activeEmail;
  bool get isLoggedIn => _activeEmail != null;

  Future<bool> login({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (email.trim().isEmpty || password.length < 6) {
      return false;
    }
    _activeEmail = email.trim();
    return true;
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (email.trim().isEmpty || password.length < 6) {
      return false;
    }
    _activeEmail = email.trim();
    return true;
  }

  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 150));
    _activeEmail = null;
  }
}
