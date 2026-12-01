import 'helpers/fake_auth_service.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/shared_preferences_post_storage.dart';

import 'helpers/fake_post_storage.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_weather_service.dart';

Future<void> share(WidgetTester tester) async {
  final button = find.byKey(const Key('share_weather'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Создание недоступно без загруженной погоды', (tester) async {
    final pending = Completer<Weather>();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        weatherService: FakeWeatherService(response: () => pending.future),
        profileStorage: FakeProfileStorage(),
        postStorage: FakePostStorage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('share_weather')))
          .onPressed,
      isNull,
    );
    pending.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('share_weather')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Пустой комментарий отклоняется, отмена ничего не создаёт', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final posts = FakePostStorage();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        weatherService: FakeWeatherService(),
        profileStorage: FakeProfileStorage(),
        postStorage: posts,
      ),
    );
    await tester.pumpAndSettle();
    await share(tester);
    await tester.enterText(find.byKey(const Key('post_comment')), ' ');
    await tester.tap(find.text('Сохранить запись'));
    await tester.pumpAndSettle();
    expect(find.text('Введите комментарий'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final dialogScroll = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(Scrollable),
        )
        .first;
    expect(
      tester.state<ScrollableState>(dialogScroll).position.maxScrollExtent,
      greaterThan(0),
    );
    await tester.ensureVisible(find.text('Введите комментарий'));
    await tester.pumpAndSettle();
    final viewport = tester.getRect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    final errorRect = tester.getRect(find.text('Введите комментарий'));
    expect(errorRect.top, greaterThanOrEqualTo(viewport.top));
    expect(errorRect.bottom, lessThanOrEqualTo(viewport.bottom));
    await tester.enterText(
      find.byKey(const Key('post_comment')),
      'Не сохранять',
    );
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(posts.saves, 0);
    expect(posts.value, isEmpty);
  });

  testWidgets('Ошибка сохраняет комментарий; повтор и двойное нажатие', (
    tester,
  ) async {
    final posts = FakePostStorage()..failSave = true;
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        weatherService: FakeWeatherService(),
        profileStorage: FakeProfileStorage(),
        postStorage: posts,
      ),
    );
    await tester.pumpAndSettle();
    await share(tester);
    await tester.enterText(
      find.byKey(const Key('post_comment')),
      'На прогулку',
    );
    await tester.tap(find.text('Сохранить запись'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('post_comment')))
          .controller!
          .text,
      'На прогулку',
    );
    expect(find.textContaining('Не удалось сохранить запись'), findsOneWidget);
    posts.failSave = false;
    posts.pendingSave = Completer<void>();
    await tester.tap(find.text('Сохранить запись'));
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Сохранить запись');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tap(find.text('Сохранить запись'));
    expect(posts.saves, 2);
    posts.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Запись сохранена локально'), findsOneWidget);
    expect(posts.value.length, 1);
  });

  testWidgets(
    'Запись в ленте и профиле, свой автор, обновление погоды и восстановление',
    (tester) async {
      final preferences = MemoryPreferences();
      final profile = FakeProfileStorage()
        ..value = const UserProfile(
          name: 'Ирина',
          city: 'Тула',
          about: 'Прогулки',
        );
      final weather = FakeWeatherService();
      await tester.pumpWidget(
        MyApp(
          authService: FakeAuthService.signedIn(),
          weatherService: weather,
          profileStorage: profile,
          postStorage: SharedPreferencesPostStorage(
            uid: 'local-user',
            preferences: preferences,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await share(tester);
      await tester.enterText(
        find.byKey(const Key('post_comment')),
        'Моя прогулка',
      );
      await tester.tap(find.text('Сохранить запись'));
      await tester.pumpAndSettle();
      weather.response = () async => const Weather(
        temperature: 22,
        weatherCode: 0,
        windSpeed: 1,
        time: '2026-11-10T15:00',
      );
      await tester.tap(find.text('Обновить'));
      await tester.pumpAndSettle();
      expect(find.text('22.0 °C'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.feed_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Моя прогулка'), findsOneWidget);
      expect(find.text('Москва • 10.5 °C • Пасмурно'), findsOneWidget);
      expect(find.textContaining('22.0 °C'), findsNothing);
      await tester.tap(find.text('Ирина • вы'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      await tester.scrollUntilVisible(
        find.text('Моя прогулка'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(Scaffold).first,
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(find.text('Моя прогулка'), findsOneWidget);
      expect(find.textContaining('Демонстрационная запись'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MyApp(
          authService: FakeAuthService.signedIn(),
          weatherService: FakeWeatherService(),
          profileStorage: profile,
          postStorage: SharedPreferencesPostStorage(
            uid: 'local-user',
            preferences: preferences,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.feed_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Моя прогулка'), findsOneWidget);
      expect(find.text('Москва • 10.5 °C • Пасмурно'), findsOneWidget);
    },
  );
}
