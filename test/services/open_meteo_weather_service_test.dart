import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/services/open_meteo_weather_service.dart';
import 'package:weather_app/services/weather_service.dart';

void main() {
  test('Запрос Москвы содержит поля и единицы; ответ преобразуется', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      expect(request.url.path, '/v1/forecast');
      expect(request.url.queryParameters, {
        'latitude': '55.7558',
        'longitude': '37.6173',
        'current': 'temperature_2m,weather_code,wind_speed_10m',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'ms',
        'timezone': 'Europe/Moscow',
      });
      return http.Response(
        jsonEncode({
          'current_units': {'temperature_2m': '°C', 'wind_speed_10m': 'm/s'},
          'current': {
            'temperature_2m': 5.2,
            'weather_code': 0,
            'wind_speed_10m': 1.5,
            'time': '2026-11-08T12:00',
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = OpenMeteoWeatherService(client: client);
    addTearDown(service.dispose);
    final weather = await service.fetchWeather();
    expect(weather.temperature, 5.2);
    expect(weather.windSpeed, 1.5);
  });

  for (final body in ['not json', '{}', '{"current":{}}']) {
    test('Некорректный ответ: $body', () async {
      final service = OpenMeteoWeatherService(
        client: MockClient((_) async => http.Response(body, 200)),
      );
      addTearDown(service.dispose);
      await expectLater(
        service.fetchWeather(),
        throwsA(
          isA<WeatherServiceException>().having(
            (e) => e.message,
            'message',
            contains('некорректные данные'),
          ),
        ),
      );
    });
  }

  test('HTTP-ошибка содержит статус', () async {
    final service = OpenMeteoWeatherService(
      client: MockClient((_) async => http.Response('unavailable', 503)),
    );
    addTearDown(service.dispose);
    await expectLater(
      service.fetchWeather(),
      throwsA(
        isA<WeatherServiceException>().having(
          (e) => e.message,
          'message',
          contains('503'),
        ),
      ),
    );
  });

  test('Сетевая ошибка превращается в понятное сообщение', () async {
    final service = OpenMeteoWeatherService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    addTearDown(service.dispose);
    await expectLater(
      service.fetchWeather(),
      throwsA(
        isA<WeatherServiceException>().having(
          (e) => e.message,
          'message',
          contains('Проверьте интернет'),
        ),
      ),
    );
  });

  test('Таймаут превращается в понятное сообщение', () async {
    final service = OpenMeteoWeatherService(
      client: MockClient((_) async => throw TimeoutException('timeout')),
    );
    addTearDown(service.dispose);
    await expectLater(
      service.fetchWeather(),
      throwsA(
        isA<WeatherServiceException>().having(
          (e) => e.message,
          'message',
          contains('15 секунд'),
        ),
      ),
    );
  });
}
