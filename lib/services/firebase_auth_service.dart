import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../models/auth_user.dart';
import 'auth_service.dart';

Future<AuthService> initializeFirebaseAuth() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  return FirebaseAuthService(FirebaseAuth.instance);
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);
  final FirebaseAuth _auth;

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) =>
        user == null ? null : AuthUser(uid: user.uid, email: user.email ?? ''),
  );

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(error.code);
    }
  }

  @override
  Future<void> signIn(String email, String password) => _run(() async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  });
  @override
  Future<void> register(String email, String password) => _run(() async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  });
  @override
  Future<void> signOut() => _run(_auth.signOut);
}
