import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/weather_service.dart';
import 'package:weather_app/view_models/weather_view_model.dart';

import '../helpers/fake_weather_service.dart';

void main() {
  test('Начальное состояние, загрузка и успешный ответ', () async {
    final pending = Completer<Weather>();
    final service = FakeWeatherService(response: () => pending.future);
    final model = WeatherViewModel(service);
    addTearDown(model.dispose);
    expect(model.isLoading, isFalse);
    expect(model.weather, isNull);
    expect(model.error, isNull);
    final states = <bool>[];
    model.addListener(() => states.add(model.isLoading));

    final load = model.loadWeather();
    expect(model.isLoading, isTrue);
    expect(model.weather, isNull);
    await model
        .loadWeather();
    expect(service.calls, 1);
    pending.complete(sampleWeather);
    await load;

    expect(model.isLoading, isFalse);
    expect(model.weather, same(sampleWeather));
    expect(model.error, isNull);
    expect(states, [true, false]);
  });

  test('Ошибка и успешная повторная попытка', () async {
    final service = FakeWeatherService(
      response: () async {
        throw const WeatherServiceException('Нет соединения');
      },
    );
    final model = WeatherViewModel(service);
    addTearDown(model.dispose);
    await model.loadWeather();
    expect(model.error, 'Нет соединения');
    expect(model.weather, isNull);
    expect(model.isLoading, isFalse);

    final pending = Completer<Weather>();
    service.response = () => pending.future;
    final retry = model.loadWeather();
    expect(model.error, isNull);
    expect(model.isLoading, isTrue);
    pending.complete(sampleWeather);
    await retry;
    expect(model.weather, same(sampleWeather));
    expect(model.error, isNull);
    expect(service.calls, 2);
  });

  test('Ошибка обновления не оставляет старую погоду как текущую', () async {
    final service = FakeWeatherService();
    final model = WeatherViewModel(service);
    addTearDown(model.dispose);
    await model.loadWeather();
    service.response = () async => throw StateError('unexpected');
    await model.loadWeather();
    expect(model.weather, isNull);
    expect(model.error, 'Не удалось загрузить погоду. Попробуйте ещё раз.');
    expect(model.isLoading, isFalse);
  });

  test('Ответ после закрытия экрана не уведомляет слушателей', () async {
    final pending = Completer<Weather>();
    final service = FakeWeatherService(response: () => pending.future);
    final model = WeatherViewModel(service);
    var notifications = 0;
    model.addListener(() => notifications++);
    final load = model.loadWeather();
    model.dispose();
    pending.complete(sampleWeather);
    await load;
    await model.loadWeather();
    expect(notifications, 1);
    expect(service.disposed, isTrue);
    expect(service.calls, 1);
  });
}
