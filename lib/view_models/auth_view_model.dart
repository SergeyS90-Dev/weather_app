import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import '../services/auth_service.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._service) {
    restore();
  }
  final AuthService _service;
  StreamSubscription<AuthUser?>? _subscription;
  AuthUser? user;
  bool restoring = true;
  bool busy = false;
  bool stateFailed = false;
  String? error;
  bool _disposed = false;

  void restore() {
    if (_disposed) return;
    _subscription?.cancel();
    restoring = true;
    stateFailed = false;
    error = null;
    _subscription = _service.authStateChanges().listen(
      (value) {
        if (_disposed) return;
        user = value;
        restoring = false;
        stateFailed = false;
        error = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_disposed) return;
        user = null;
        restoring = false;
        stateFailed = true;
        error = 'Не удалось восстановить сессию. Повторите попытку.';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  void clearError() {
    if (_disposed) return;
    error = null;
    notifyListeners();
  }

  Future<bool> submit({
    required String email,
    required String password,
    required bool registration,
    String confirmation = '',
  }) async {
    if (busy || restoring || _disposed) return false;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim()) ||
        password.isEmpty ||
        (registration && (password.length < 6 || password != confirmation))) {
      error = 'Проверьте email и пароль. При регистрации пароль должен содержать минимум 6 символов и совпадать с подтверждением.';
      notifyListeners();
      return false;
    }
    return _run(
      () => registration
          ? _service.register(email.trim(), password)
          : _service.signIn(email.trim(), password),
    );
  }

  Future<bool> signOut() async {
    if (busy || _disposed) return false;
    return _run(_service.signOut);
  }

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthFailure catch (failure) {
      if (!_disposed) {
        error = switch (failure.code) {
          'invalid-email' => 'Некорректный email.',
          'email-already-in-use' => 'Этот email уже зарегистрирован.',
          'weak-password' =>
            'Пароль слишком простой. Используйте минимум 6 символов.',
          'invalid-credential' ||
          'wrong-password' ||
          'user-not-found' => 'Неверный email или пароль.',
          'user-disabled' => 'Этот аккаунт отключён.',
          'network-request-failed' =>
            'Ошибка сети. Проверьте интернет и повторите попытку.',
          'too-many-requests' => 'Слишком много попыток. Попробуйте позже.',
          'operation-not-allowed' =>
            'Вход по email и паролю недоступен. Проверьте настройки Firebase.',
          _ => 'Не удалось выполнить действие. Попробуйте ещё раз.',
        };
      }
      return false;
    } catch (_) {
      if (!_disposed) {
        error = 'Не удалось выполнить действие. Попробуйте ещё раз.';
      }
      return false;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
