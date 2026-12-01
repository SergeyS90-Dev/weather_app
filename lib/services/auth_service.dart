import '../models/auth_user.dart';

abstract class AuthService {
  Stream<AuthUser?> authStateChanges();
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signOut();
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final String code;
}
