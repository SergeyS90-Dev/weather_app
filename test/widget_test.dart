import 'helpers/fake_auth_service.dart';

import 'helpers/fake_post_storage.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/weather_service.dart';

import 'helpers/fake_weather_service.dart';
import 'helpers/fake_profile_storage.dart';

void main() {
  testWidgets('Вкладки переключают заголовок и содержимое', (tester) async {
    final service = FakeWeatherService();
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        postStorage: FakePostStorage(),
        weatherService: service,
        profileStorage: FakeProfileStorage(),
      ),
    );
    await tester.pumpAndSettle();

    void expectPage(int index, String title, String content) {
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(title)),
        findsOneWidget,
      );
      expect(find.text(content), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        index,
      );
    }

    expectPage(0, 'Погода', '10.5 °C');
    expect(find.text('Пасмурно'), findsOneWidget);
    expect(find.text('2.1 м/с'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.feed_outlined));
    await tester.pumpAndSettle();
    expectPage(1, 'Лента', 'Демонстрационная запись');
    expect(find.text('10.5 °C'), findsNothing);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expectPage(2, 'Профиль', 'Заполнить профиль');
    await tester.tap(find.byIcon(Icons.cloud_outlined));
    await tester.pumpAndSettle();
    expectPage(0, 'Погода', '10.5 °C');
    expect(service.calls, 1);

    await tester.tap(find.text('Обновить'));
    await tester.pumpAndSettle();
    expect(service.calls, 2);
  });

  testWidgets('Загрузка, ошибка и кнопка повторной попытки', (tester) async {
    final pending = Completer<Weather>();
    final service = FakeWeatherService(response: () => pending.future);
    await tester.pumpWidget(
      MyApp(
        authService: FakeAuthService.signedIn(),
        postStorage: FakePostStorage(),
        weatherService: service,
        profileStorage: FakeProfileStorage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    pending.completeError(const WeatherServiceException('Нет соединения'));
    await tester.pumpAndSettle();
    expect(find.text('Нет соединения'), findsOneWidget);
    expect(find.text('10.5 °C'), findsNothing);
    service.response = () async => sampleWeather;
    await tester.tap(find.text('Повторить попытку'));
    await tester.pumpAndSettle();
    expect(find.text('10.5 °C'), findsOneWidget);
    expect(find.text('Нет соединения'), findsNothing);
  });
}
