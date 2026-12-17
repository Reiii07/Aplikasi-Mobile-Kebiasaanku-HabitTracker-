class AuthService {
  final Map<String, String> _registeredAccounts = {
    'aco@gmail.com': '123456',
  };

  String? _activeEmail;

  String? get activeEmail => _activeEmail;
  bool get isLoggedIn => _activeEmail != null;

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final normalizedEmail = email.trim().toLowerCase();
    final savedPassword = _registeredAccounts[normalizedEmail];

    if (savedPassword == null || savedPassword != password) {
      return false;
    }

    _activeEmail = normalizedEmail;
    return true;
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty ||
        !normalizedEmail.contains('@') ||
        password.length < 6) {
      return false;
    }

    if (_registeredAccounts.containsKey(normalizedEmail)) {
      return false;
    }

    _registeredAccounts[normalizedEmail] = password;
    _activeEmail = normalizedEmail;
    return true;
  }

  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final normalizedEmail = email.trim().toLowerCase();

    if (!_registeredAccounts.containsKey(normalizedEmail) ||
        newPassword.length < 6) {
      return false;
    }

    _registeredAccounts[normalizedEmail] = newPassword;
    return true;
  }

  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 150));
    _activeEmail = null;
  }
}