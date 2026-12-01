import '../models/weather.dart';

abstract class WeatherService {
  Future<Weather> fetchWeather();

  void dispose() {}
}

class WeatherServiceException implements Exception {
  const WeatherServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
