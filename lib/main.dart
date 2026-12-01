import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/main_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/post_storage.dart';
import 'services/profile_photo_picker.dart';
import 'services/profile_storage.dart';
import 'services/weather_service.dart';
import 'theme/app_theme.dart';
import 'view_models/auth_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authService,
    this.initializeAuth,
    this.weatherService,
    this.profileStorage,
    this.photoPicker,
    this.postStorage,
    this.profileStorageForUser,
    this.postStorageForUser,
  });
  final AuthService? authService;
  final Future<AuthService> Function()? initializeAuth;
  final WeatherService? weatherService;
  final ProfileStorage? profileStorage;
  final ProfilePhotoPicker? photoPicker;
  final PostStorage? postStorage;
  final ProfileStorage Function(String uid)? profileStorageForUser;
  final PostStorage Function(String uid)? postStorageForUser;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  AuthViewModel? _auth;
  bool _initializing = true;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _initializing = true;
      _failed = false;
    });
    try {
      final service =
          widget.authService ??
          await (widget.initializeAuth ?? initializeFirebaseAuth)();
      if (!mounted) return;
      _auth = AuthViewModel(service)..addListener(_changed);
      setState(() => _initializing = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _failed = true;
        });
      }
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _auth?.removeListener(_changed);
    _auth?.dispose();
    super.dispose();
  }

  Widget _status(String message, {VoidCallback? retry}) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (retry != null)
              FilledButton(
                onPressed: retry,
                child: const Text('Повторить попытку'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _home() {
    if (_initializing) return _status('Подключаем Firebase…');
    if (_failed) {
      return _status(
        'Не удалось подключить Firebase. Проверьте интернет и повторите попытку.',
        retry: _initialize,
      );
    }
    final auth = _auth!;
    if (auth.restoring) return _status('Восстанавливаем сессию…');
    if (auth.stateFailed) return _status(auth.error!, retry: auth.restore);
    final user = auth.user;
    if (user == null) return AuthScreen(viewModel: auth);
    return MainScreen(
      key: ValueKey(user.uid),
      user: user,
      authViewModel: auth,
      weatherService: widget.weatherService,
      profileStorage:
          widget.profileStorageForUser?.call(user.uid) ?? widget.profileStorage,
      photoPicker: widget.photoPicker,
      postStorage:
          widget.postStorageForUser?.call(user.uid) ?? widget.postStorage,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      key: ValueKey(_auth?.user?.uid),
      debugShowCheckedModeBanner: false,
      title: 'Погода рядом',
      theme: AppTheme.atmospheric,
      home: _home(),
    );
  }
}
