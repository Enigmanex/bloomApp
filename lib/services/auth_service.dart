class AuthService {
  static Future<bool> login(String username, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return username.isNotEmpty && password.isNotEmpty;
  }
}
