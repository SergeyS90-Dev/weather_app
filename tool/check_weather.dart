import 'dart:convert';
import 'dart:io';

import 'package:weather_app/services/open_meteo_weather_service.dart';

Future<void> main() async {
  final service = OpenMeteoWeatherService();
  try {
    final weather = await service.fetchWeather();
    stdout.writeln('Open-Meteo: ${OpenMeteoWeatherService.endpoint}');
    stdout.writeln(jsonEncode(weather.toJson()));
  } catch (error) {
    stderr.writeln('Ошибка реального запроса: $error');
    exitCode = 1;
  } finally {
    service.dispose();
  }
}
