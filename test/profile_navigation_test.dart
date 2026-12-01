import 'package:weather_app/screens/profile_screen.dart';

import 'helpers/fake_auth_service.dart';

import 'helpers/fake_post_storage.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';

import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_weather_service.dart';

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Настройки открываются из профиля; Назад возвращает вкладку', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        postStorage: FakePostStorage(),
        weatherService: FakeWeatherService(),
        profileStorage: FakeProfileStorage(),
      ),
    );
    await tester.pumpAndSettle();
    await openProfile(tester);
    await tester.ensureVisible(find.text('Настройки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('О приложении'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Заполнить профиль'),
      -200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Заполнить профиль'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
  });

  testWidgets(
    'Карточка ленты открывает демонстрационного автора и возвращается назад',
    (tester) async {
      await tester.pumpWidget(
        MyApp(
          authService: FakeAuthService.signedIn(),
          postStorage: FakePostStorage(),
          weatherService: FakeWeatherService(),
          profileStorage: FakeProfileStorage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.feed_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Демонстрационная запись'));
      await tester.pumpAndSettle();
      expect(find.text('Профиль пользователя'), findsOneWidget);
      expect(find.text('Имя: Анна (пример)'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Демонстрационная запись'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    },
  );

  testWidgets('Проверка формы, сохранение и восстановление при перезапуске', (
    tester,
  ) async {
    final preferences = MemoryPreferences();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        postStorage: FakePostStorage(),
        weatherService: FakeWeatherService(),
        profileStorage: SharedPreferencesProfileStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openProfile(tester);
    await tester.ensureVisible(find.text('Заполнить профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Заполнить профиль'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile_name')), ' ');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Введите имя'), findsOneWidget);
    expect(find.text('Введите город'), findsOneWidget);
    expect(preferences.values, isEmpty);
    await tester.enterText(find.byKey(const Key('profile_name')), ' Ирина ');
    await tester.enterText(find.byKey(const Key('profile_city')), ' Тула ');
    await tester.enterText(
      find.byKey(const Key('profile_about')),
      'Люблю прогулки',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Ирина'), findsOneWidget);
    expect(find.text('Тула'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        postStorage: FakePostStorage(),
        weatherService: FakeWeatherService(),
        profileStorage: SharedPreferencesProfileStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openProfile(tester);
    expect(find.text('Ирина'), findsOneWidget);
    expect(find.text('Люблю прогулки'), findsOneWidget);
  });

  testWidgets(
    'Отмена не меняет профиль; ошибка записи оставляет форму открытой',
    (tester) async {
      final storage = FakeProfileStorage();
      await tester.pumpWidget(
        MyApp(
          authService: FakeAuthService.signedIn(),
          postStorage: FakePostStorage(),
          weatherService: FakeWeatherService(),
          profileStorage: storage,
        ),
      );
      await tester.pumpAndSettle();
      await openProfile(tester);
      await tester.ensureVisible(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile_name')), 'Ирина');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(storage.value, isNull);
      await tester.ensureVisible(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile_name')), 'Ирина');
      await tester.enterText(find.byKey(const Key('profile_city')), 'Тула');
      storage.failSave = true;
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text('Не удалось сохранить профиль. Попробуйте ещё раз.'),
        findsOneWidget,
      );
      storage.failSave = false;
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Ирина'), findsOneWidget);
    },
  );
}
