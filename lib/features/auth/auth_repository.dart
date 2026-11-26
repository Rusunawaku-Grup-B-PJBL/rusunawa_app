import '../../core/models/app_user.dart';

class AuthResult {
  const AuthResult({required this.user, required this.token});

  final AppUser user;
  final String token;
}

abstract interface class AuthRepository {
  void setUnauthorizedHandler(Future<void> Function() handler);

  Future<String?> readToken();

  Future<void> saveToken(String token);

  Future<void> clearToken();

  Future<AuthResult> login({required String email, required String password});

  Future<AuthResult> register({
    required String name,
    required String nim,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  });

  Future<AppUser> me();
}
