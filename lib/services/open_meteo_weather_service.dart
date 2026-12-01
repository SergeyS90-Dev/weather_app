import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';
import 'weather_service.dart';

class OpenMeteoWeatherService extends WeatherService {
  OpenMeteoWeatherService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static final Uri endpoint = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '55.7558',
    'longitude': '37.6173',
    'current': 'temperature_2m,weather_code,wind_speed_10m',
    'temperature_unit': 'celsius',
    'wind_speed_unit': 'ms',
    'timezone': 'Europe/Moscow',
  });

  @override
  Future<Weather> fetchWeather() async {
    try {
      final response = await _client
          .get(endpoint)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw WeatherServiceException(
          'Сервис погоды недоступен (HTTP ${response.statusCode}).',
        );
      }
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic> ||
          json['current'] is! Map<String, dynamic>) {
        throw const FormatException('Нет блока current');
      }
      final units = json['current_units'];
      if (units is! Map<String, dynamic> ||
          units['temperature_2m'] != '°C' ||
          units['wind_speed_10m'] != 'm/s') {
        throw const FormatException('Неожиданные единицы измерения');
      }
      return Weather.fromJson(json['current'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const WeatherServiceException(
        'Сервис не ответил за 15 секунд. Попробуйте ещё раз.',
      );
    } on http.ClientException {
      throw const WeatherServiceException(
        'Не удалось подключиться к сервису погоды. Проверьте интернет.',
      );
    } on FormatException {
      throw const WeatherServiceException(
        'Сервис вернул некорректные данные погоды.',
      );
    }
  }

  @override
  void dispose() => _client.close();
}
