import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/models/auth_user.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/models/weather_post.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';
import 'package:weather_app/services/shared_preferences_post_storage.dart';
import 'package:weather_app/view_models/auth_view_model.dart';
import 'package:weather_app/view_models/posts_view_model.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_post_storage.dart';
import 'helpers/fake_weather_service.dart';

Future<void> flush() => Future<void>.delayed(Duration.zero);
const accountA = AuthUser(uid: 'user-A', email: 'a@example.com');
const accountB = AuthUser(uid: 'user-B', email: 'b@example.com');

void main() {
  testWidgets('Публикация доступна после восстановления имени автора', (
    tester,
  ) async {
    final profile = Completer<UserProfile?>();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        weatherService: FakeWeatherService(),
        profileStorage: _PendingProfile(profile),
        postStorage: FakePostStorage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    final button = find.byKey(const Key('share_weather'));
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    profile.complete(const UserProfile(name: 'Ирина', city: 'Тула', about: ''));
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
  });

  test('Ожидание восстановления, вход, смена пользователя и выход', () async {
    final service = FakeAuthService()..restoration = Completer<void>();
    final model = AuthViewModel(service);
    addTearDown(model.dispose);
    expect(model.restoring, isTrue);
    service.restoration!.complete();
    await flush();
    expect(model.restoring, isFalse);
    expect(model.user, isNull);
    expect(
      await model.submit(
        email: ' a@example.com ',
        password: 'secret123',
        registration: false,
      ),
      isTrue,
    );
    await flush();
    expect(model.user!.uid, 'user-A');
    service.emit(accountB);
    await flush();
    expect(model.user!.uid, 'user-B');
    expect(await model.signOut(), isTrue);
    await flush();
    expect(model.user, isNull);
    expect(service.exits, 1);
  });

  test('Восстановление уже существующей сессии без повторного входа', () async {
    final service = FakeAuthService()..user = accountA;
    final model = AuthViewModel(service);
    addTearDown(model.dispose);
    await flush();
    expect(model.user!.email, accountA.email);
    expect(service.logins, 0);
  });

  test(
    'Валидация, регистрация, русские ошибки и защита от повторного нажатия',
    () async {
      final service = FakeAuthService();
      final model = AuthViewModel(service);
      addTearDown(model.dispose);
      await flush();
      expect(
        await model.submit(email: 'bad', password: '', registration: false),
        isFalse,
      );
      expect(
        await model.submit(
          email: 'a@example.com',
          password: 'secret123',
          confirmation: 'different',
          registration: true,
        ),
        isFalse,
      );
      expect(service.registrations, 0);
      service.failCode = 'email-already-in-use';
      expect(
        await model.submit(
          email: 'a@example.com',
          password: 'secret123',
          confirmation: 'secret123',
          registration: true,
        ),
        isFalse,
      );
      expect(model.error, 'Этот email уже зарегистрирован.');
      service.failCode = 'invalid-credential';
      await model.submit(
        email: 'a@example.com',
        password: 'secret123',
        registration: false,
      );
      expect(model.error, 'Неверный email или пароль.');
      service.failCode = null;
      service.pendingAction = Completer<void>();
      final action = model.submit(
        email: 'a@example.com',
        password: 'secret123',
        confirmation: 'secret123',
        registration: true,
      );
      expect(model.busy, isTrue);
      expect(
        await model.submit(
          email: 'a@example.com',
          password: 'secret123',
          registration: false,
        ),
        isFalse,
      );
      service.pendingAction!.complete();
      expect(await action, isTrue);
      expect(service.registrations, 2);
    },
  );

  test('Ошибка выхода не теряет текущий аккаунт', () async {
    final service = FakeAuthService()..user = accountA;
    final model = AuthViewModel(service);
    addTearDown(model.dispose);
    await flush();
    service.failCode = 'network-request-failed';
    expect(await model.signOut(), isFalse);
    expect(model.user!.uid, accountA.uid);
    expect(model.error, contains('интернет'));
  });

  test(
    'Изоляция профиля, фото и записей двух UID; старые данные нетронуты',
    () async {
      final preferences = MemoryPreferences();
      preferences.values['weather_app.user_profile.v1'] = 'OLD PROFILE';
      preferences.values['weather_app.posts.v1'] = 'OLD local-user POSTS';
      final storageA = SharedPreferencesProfileStorage(
        uid: accountA.uid,
        preferences: preferences,
      );
      final storageB = SharedPreferencesProfileStorage(
        uid: accountB.uid,
        preferences: preferences,
      );
      expect(await storageA.load(), isNull);
      expect(await storageB.load(), isNull);
      const profileA = UserProfile(
        name: 'Анна',
        city: 'Тула',
        about: 'А',
        photoBase64: 'photo-A',
      );
      const profileB = UserProfile(
        name: 'Борис',
        city: 'Омск',
        about: 'Б',
        photoBase64: 'photo-B',
      );
      await storageA.save(profileA);
      await storageB.save(profileB);
      expect((await storageA.load())!.photoBase64, 'photo-A');
      expect((await storageB.load())!.photoBase64, 'photo-B');
      final postsA = PostsViewModel(
        SharedPreferencesPostStorage(
          uid: accountA.uid,
          preferences: preferences,
        ),
        uid: accountA.uid,
      );
      final postsB = PostsViewModel(
        SharedPreferencesPostStorage(
          uid: accountB.uid,
          preferences: preferences,
        ),
        uid: accountB.uid,
      );
      addTearDown(postsA.dispose);
      addTearDown(postsB.dispose);
      await postsA.loadPosts();
      await postsB.loadPosts();
      await postsA.createPost(
        weather: sampleWeather,
        author: profileA,
        comment: 'Запись А',
      );
      expect(postsA.posts.single.author.id, accountA.uid);
      expect(postsA.posts.single.isOwn(accountA.uid), isTrue);
      expect(postsA.posts.single.isOwn(accountB.uid), isFalse);
      expect(postsB.posts, isEmpty);
      await postsB.createPost(
        weather: sampleWeather,
        author: profileB,
        comment: 'Запись Б',
      );
      await postsA.loadPosts();
      expect(postsA.posts.single.comment, 'Запись А');
      expect(preferences.values['weather_app.user_profile.v1'], 'OLD PROFILE');
      expect(
        preferences.values['weather_app.posts.v1'],
        'OLD local-user POSTS',
      );
      final keyA = preferences.values.keys.singleWhere(
        (key) => key.startsWith(
          '${SharedPreferencesPostStorage.keyFor(accountA.uid)}.item.',
        ),
      );
      final json = jsonDecode(preferences.values[keyA]!) as Map;
      json['author']['id'] = localAuthorId;
      preferences.values[keyA] = jsonEncode(json);
      await postsA.loadPosts();
      expect(postsA.loadError, isNotNull);
      expect(postsA.posts.single.author.id, accountA.uid);
    },
  );

  test('Поздний ответ старого профиля не влияет на новый UID', () async {
    final pending = Completer<UserProfile?>();
    final old = ProfileViewModel(_PendingProfile(pending));
    final loading = old.loadProfile();
    old.dispose();
    final current = ProfileViewModel(FakeProfileStorage());
    addTearDown(current.dispose);
    await current.loadProfile();
    pending.complete(
      const UserProfile(name: 'Старый', city: 'Тула', about: ''),
    );
    await loading;
    expect(current.profile.name, isEmpty);
  });

  testWidgets('Ошибка инициализации и повторная попытка без Firebase', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MyApp(
        initializeAuth: () async {
          if (attempts++ == 0) throw StateError('offline');
          return FakeAuthService();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Не удалось подключить Firebase'),
      findsOneWidget,
    );
    await tester.tap(find.text('Повторить попытку'));
    await tester.pumpAndSettle();
    expect(find.text('Вход'), findsOneWidget);
  });

  testWidgets(
    'Сессия восстанавливается до показа входа; смена UID закрывает диалоги',
    (tester) async {
      final service = FakeAuthService()..user = accountA;
      service.restoration = Completer<void>();
      final preferences = MemoryPreferences();
      await SharedPreferencesProfileStorage(
        uid: accountA.uid,
        preferences: preferences,
      ).save(const UserProfile(name: 'Анна', city: 'Тула', about: ''));
      await tester.pumpWidget(
        MyApp(
          authService: service,
          weatherService: FakeWeatherService(),
          profileStorageForUser: (uid) => SharedPreferencesProfileStorage(
            uid: uid,
            preferences: preferences,
          ),
          postStorageForUser: (uid) =>
              SharedPreferencesPostStorage(uid: uid, preferences: preferences),
        ),
      );
      await tester.pump();
      expect(find.text('Восстанавливаем сессию…'), findsOneWidget);
      expect(find.text('Вход'), findsNothing);
      service.restoration!.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      expect(find.text('Анна'), findsOneWidget);
      await tester.ensureVisible(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      service.emit(accountB);
      await tester.idle();
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Анна'), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      expect(find.text('Мой профиль'), findsOneWidget);
      await tester.ensureVisible(find.text('Настройки'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();
      expect(find.text('Email: b@example.com'), findsOneWidget);
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      expect(find.text('Вход'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets(
    'Форма регистрации: поля, видимость пароля, подтверждение и вход',
    (tester) async {
      final service = FakeAuthService();
      await tester.pumpWidget(
        MyApp(
          authService: service,
          weatherService: FakeWeatherService(),
          profileStorage: FakeProfileStorage(),
          postStorage: FakePostStorage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      expect(find.text('Введите корректный email'), findsOneWidget);
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('auth_email')),
        'a@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth_password')),
        'secret123',
      );
      await tester.enterText(
        find.byKey(const Key('auth_confirmation')),
        'different',
      );
      await tester.tap(find.text('Зарегистрироваться'));
      await tester.pumpAndSettle();
      expect(find.text('Пароли не совпадают'), findsOneWidget);
      expect(service.registrations, 0);
      await tester.tap(find.byTooltip('Показать пароль'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('auth_password')),
                matching: find.byType(TextField),
              ),
            )
            .obscureText,
        isFalse,
      );
      await tester.enterText(
        find.byKey(const Key('auth_confirmation')),
        'secret123',
      );
      await tester.tap(find.text('Зарегистрироваться'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(service.registrations, 1);
    },
  );
}

class _PendingProfile extends FakeProfileStorage {
  _PendingProfile(this.result);
  final Completer<UserProfile?> result;
  @override
  Future<UserProfile?> load() => result.future;
}
