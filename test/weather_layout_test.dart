import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/screens/weather_screen.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/theme/weather_appearance.dart';
import 'package:weather_app/view_models/weather_view_model.dart';

import 'helpers/fake_weather_service.dart';

void main() {
  testWidgets('Табло прокручивается на узком низком экране без переполнения', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = WeatherViewModel(FakeWeatherService());
    addTearDown(model.dispose);
    await model.loadWeather();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.atmospheric,
        home: Scaffold(
          body: WeatherScreen(viewModel: model, onShare: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(
      find.text('Данные на 2026-11-08 12:00 (Москва)'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    final wind = tester.getRect(find.text('2.1 м/с'));
    final time = tester.getRect(
      find.text('Данные на 2026-11-08 12:00 (Москва)'),
    );
    expect(time.top, greaterThan(wind.bottom));
  });

  test('Символы используют фактические коды, неизвестный код нейтрален', () {
    expect(WeatherAppearance.forCode(0).icon, Icons.wb_sunny_outlined);
    expect(WeatherAppearance.forCode(63).icon, Icons.water_drop_outlined);
    expect(WeatherAppearance.forCode(73).icon, Icons.ac_unit);
    expect(WeatherAppearance.forCode(95).icon, Icons.thunderstorm_outlined);
    expect(WeatherAppearance.forCode(999).icon, Icons.thermostat_outlined);
  });
}
