import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:weather_app/models/weather_post.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/profile_screen.dart';
import 'package:weather_app/screens/profile_photo_view.dart';
import 'package:weather_app/screens/profile_cover.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/view_models/profile_view_model.dart';
import 'package:weather_app/view_models/posts_view_model.dart';
import 'package:weather_app/main.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_post_storage.dart';
import 'helpers/fake_photo_picker.dart';
import 'helpers/fake_weather_service.dart';

Future<void> showProfile(
  WidgetTester tester,
  ProfileViewModel model, {
  PostsViewModel? posts,
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.atmospheric,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: ProfileScreen(viewModel: model, postsViewModel: posts),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Пустой и частичные профили: только существующие сведения и нужная подсказка',
    (tester) async {
      for (final profile in [
        const UserProfile.empty(),
        const UserProfile(name: 'Анна', city: '', about: ''),
        const UserProfile(name: '', city: 'Тула', about: ''),
      ]) {
        final model = ProfileViewModel(
          FakeProfileStorage()..value = profile,
          photoPicker: FakePhotoPicker(),
        );
        await model.loadProfile();
        await showProfile(tester, model);
        expect(find.text('Заполнить профиль'), findsOneWidget);
        expect(find.text('Мой профиль'), findsOneWidget);
        expect(find.text('Имя: Не указано'), findsNothing);
        expect(find.text('Город: Не указан'), findsNothing);
        expect(find.text('О себе: Пока без описания'), findsNothing);
        expect(
          find.text(
            profile.name.isNotEmpty
                ? 'Город пока не указан'
                : profile.city.isNotEmpty
                ? 'Имя пока не указано'
                : 'Имя и город пока не указаны',
          ),
          findsOneWidget,
        );
        if (profile.name.isNotEmpty) {
          expect(find.text(profile.name), findsOneWidget);
        }
        if (profile.city.isNotEmpty) {
          expect(find.text(profile.city), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        model.dispose();
      }
    },
  );

  testWidgets(
    'Выступающая часть аватара нажимается; фото вызывает сервис без заполнения',
    (tester) async {
      final picker = FakePhotoPicker();
      final model = ProfileViewModel(FakeProfileStorage(), photoPicker: picker);
      addTearDown(model.dispose);
      await model.loadProfile();
      await showProfile(tester, model);
      final avatar = tester.getRect(find.byType(ProfilePhotoView));
      expect(avatar.width, 88);
      expect(avatar.height, 88);
      final cover = tester.getRect(find.byType(ProfileCover));
      expect(avatar.bottom, greaterThan(cover.bottom));
      await tester.tapAt(Offset(avatar.center.dx, avatar.bottom - 8));
      await tester.pumpAndSettle();
      expect(picker.calls, 1);
      expect(model.profile.isComplete, isFalse);
    },
  );

  testWidgets('Меню фото: отмена замены, отмена удаления и подтверждение', (
    tester,
  ) async {
    final bytes = await tester.runAsync(
      () => makeTestPhoto(const ui.Color(0xFF336699)),
    );
    final storage = FakeProfileStorage()
      ..value = UserProfile(
        name: 'Анна',
        city: 'Тула',
        about: '',
        photoBase64: base64Encode(bytes!),
      );
    final picker = FakePhotoPicker();
    final model = ProfileViewModel(storage, photoPicker: picker);
    addTearDown(model.dispose);
    await tester.runAsync(model.loadProfile);
    await showProfile(tester, model);
    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Заменить фото'));
    await tester.pumpAndSettle();
    expect(storage.saves, 0);
    expect(model.photoBytes, orderedEquals(bytes));
    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить фото'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить фото?'), findsOneWidget);
    expect(find.text('Имя, город и записи сохранятся'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(storage.saves, 0);
    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(model.photoBytes, isNull);
    expect(storage.value!.name, 'Анна');
    expect(storage.value!.city, 'Тула');
  });

  testWidgets(
    'Пустые записи только после успешной загрузки; ошибка и загрузка не маскируются',
    (tester) async {
      final profile = ProfileViewModel(FakeProfileStorage());
      final storage = WaitingPostStorage()..failLoad = true;
      final posts = PostsViewModel(storage);
      addTearDown(profile.dispose);
      addTearDown(posts.dispose);
      await profile.loadProfile();
      await showProfile(tester, profile, posts: posts);
      expect(find.text('Записей пока нет'), findsNothing);
      storage.pending = Completer<List<WeatherPost>>();
      final loading = posts.loadPosts();
      await tester.pump();
      expect(posts.isLoading, isTrue);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Записей пока нет'), findsNothing);
      storage.pending!.completeError(StateError('load failed'));
      await loading;
      storage.pending = null;
      await tester.pumpAndSettle();
      expect(find.text('Записей пока нет'), findsNothing);
      expect(
        find.textContaining('Не удалось восстановить записи'),
        findsOneWidget,
      );
      storage.failLoad = false;
      await posts.loadPosts();
      await tester.pumpAndSettle();
      expect(find.text('Записей пока нет'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Фото и записи хранятся только в этом браузере'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Фото и записи хранятся только в этом браузере'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Перейти к погоде переключает существующую вкладку без нового запроса',
    (tester) async {
      final weather = FakeWeatherService();
      await tester.pumpWidget(
        MyApp(
          authService: FakeAuthService.signedIn(),
          weatherService: weather,
          profileStorage: FakeProfileStorage(),
          postStorage: FakePostStorage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Перейти к погоде'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Перейти к погоде'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
      expect(weather.calls, 1);
      expect(find.byType(BackButton), findsNothing);
    },
  );

  for (final size in [const Size(320, 400), const Size(1440, 900)]) {
    testWidgets('Дневник $size, длинные сведения и масштаб текста 2', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profile = ProfileViewModel(
        FakeProfileStorage()
          ..value = UserProfile(
            name: List.filled(8, 'Длинное имя').join(' '),
            city: List.filled(8, 'Длинный город').join(' '),
            about: List.filled(20, 'Описание профиля.').join(' '),
          ),
      );
      final posts = PostsViewModel(FakePostStorage());
      addTearDown(profile.dispose);
      addTearDown(posts.dispose);
      await profile.loadProfile();
      await posts.loadPosts();
      await showProfile(tester, profile, posts: posts, scale: 2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'Контраст заголовков, основного и вспомогательного текста не ниже 4.5',
    () {
      final theme = AppTheme.atmospheric;
      double contrast(Color a, Color b) {
        final first = a.computeLuminance();
        final second = b.computeLuminance();
        return first > second
            ? (first + 0.05) / (second + 0.05)
            : (second + 0.05) / (first + 0.05);
      }

      for (final background in [
        AppTheme.background,
        AppTheme.surface,
        const Color(0xFF263747),
      ]) {
        for (final text in [
          theme.textTheme.headlineMedium!.color!,
          theme.textTheme.titleLarge!.color!,
          theme.colorScheme.onSurface,
          theme.colorScheme.onSurfaceVariant,
        ]) {
          expect(contrast(text, background), greaterThanOrEqualTo(4.5));
        }
      }
    },
  );
}

class WaitingPostStorage extends FakePostStorage {
  Completer<List<WeatherPost>>? pending;
  @override
  Future<List<WeatherPost>> load() => pending?.future ?? super.load();
}
