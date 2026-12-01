import 'package:weather_app/screens/profile_screen.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/models/user_profile.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_post_storage.dart';
import 'helpers/fake_weather_service.dart';

void main() {
  testWidgets(
    'Выход из профиля: отмена, ожидание, ошибка, повтор и сохранение данных на 320x400',
    (tester) async {
      tester.view.physicalSize = const Size(320, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = FakeAuthService.signedIn();
      final storage = FakeProfileStorage()
        ..value = const UserProfile(
          name: 'Анна',
          city: 'Москва',
          about: 'Мои сведения',
        );
      final posts = FakePostStorage();
      final original = storage.value;
      await tester.pumpWidget(
        MyApp(
          authService: service,
          weatherService: FakeWeatherService(),
          profileStorage: storage,
          postStorage: posts,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      Future<void> open() async {
        await tester.scrollUntilVisible(
          find.text('Выйти из аккаунта'),
          180,
          scrollable: find
              .descendant(
                of: find.byType(ProfileScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Выйти из аккаунта'));
        await tester.pumpAndSettle();
        expect(find.text('Локальные данные сохранятся'), findsOneWidget);
      }

      await open();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(service.exits, 0);
      expect(storage.value, original);
      await open();
      service.pendingAction = Completer<void>();
      service.failCode = 'network-request-failed';
      await tester.tap(find.text('Выйти'));
      await tester.pump();
      expect(service.exits, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      final button = find.widgetWithText(TextButton, 'Выйти');
      expect(tester.widget<TextButton>(button).onPressed, isNull);
      await tester.tap(find.text('Выйти'));
      await tester.pump();
      expect(service.exits, 1);
      service.pendingAction!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Проверьте интернет'), findsOneWidget);
      expect(tester.widget<TextButton>(button).onPressed, isNotNull);
      expect(storage.value, original);
      service.pendingAction = null;
      service.failCode = null;
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      expect(service.exits, 2);
      expect(find.text('Вход'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(storage.value, original);
      expect(storage.saves, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
