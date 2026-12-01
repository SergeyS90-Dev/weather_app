import 'package:weather_app/models/weather.dart';
import 'package:weather_app/services/weather_service.dart';

const sampleWeather = Weather(
  temperature: 10.5,
  weatherCode: 3,
  windSpeed: 2.1,
  time: '2026-11-08T12:00',
);

class FakeWeatherService extends WeatherService {
  FakeWeatherService({this.response});
  Future<Weather> Function()? response;
  int calls = 0;
  bool disposed = false;

  @override
  Future<Weather> fetchWeather() async {
    calls++;
    return response == null ? sampleWeather : await response!();
  }

  @override
  void dispose() => disposed = true;
}
