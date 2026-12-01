import 'dart:async';

import 'package:weather_app/models/auth_user.dart';
import 'package:weather_app/services/auth_service.dart';

class FakeAuthService implements AuthService {
  FakeAuthService();
  FakeAuthService.signedIn()
    : user = const AuthUser(uid: 'local-user', email: 'test@example.com');
  AuthUser? user;
  final controller = StreamController<AuthUser?>.broadcast();
  Completer<void>? restoration;
  Completer<void>? pendingAction;
  String? failCode;
  int logins = 0;
  int registrations = 0;
  int exits = 0;

  void emit(AuthUser? value) {
    user = value;
    controller.add(value);
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    if (restoration != null) await restoration!.future;
    yield user;
    yield* controller.stream;
  }

  Future<void> _complete() async {
    if (pendingAction != null) await pendingAction!.future;
    if (failCode != null) throw AuthFailure(failCode!);
  }

  @override
  Future<void> signIn(String email, String password) async {
    logins++;
    await _complete();
    emit(AuthUser(uid: 'user-A', email: email));
  }

  @override
  Future<void> register(String email, String password) async {
    registrations++;
    await _complete();
    emit(AuthUser(uid: 'user-A', email: email));
  }

  @override
  Future<void> signOut() async {
    exits++;
    await _complete();
    emit(null);
  }
}
