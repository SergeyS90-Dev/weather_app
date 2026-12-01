import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/weather.dart';

void main() {
  const json = <String, dynamic>{
    'temperature_2m': -3.5,
    'weather_code': 73,
    'wind_speed_10m': 4,
    'time': '2026-11-08T12:00',
  };

  test('Чтение JSON и обратное преобразование сохраняют данные', () {
    final weather = Weather.fromJson(json);
    expect(weather.city, 'Москва');
    expect(weather.temperature, -3.5);
    expect(weather.windSpeed, 4.0);
    expect(weather.weatherCode, 73);
    expect(weather.description, 'Умеренный снег');
    expect(weather.toJson(), json);
    expect(Weather.fromJson(weather.toJson()).toJson(), json);
  });

  test('Целая температура и нулевой ветер допустимы', () {
    final weather = Weather.fromJson({
      ...json,
      'temperature_2m': 0,
      'wind_speed_10m': 0,
    });
    expect(weather.temperature, 0.0);
    expect(weather.windSpeed, 0.0);
  });

  test('Повреждённые и неполные данные вызывают FormatException', () {
    for (final invalid in <Map<String, dynamic>>[
      {},
      {...json, 'temperature_2m': null},
      {...json, 'temperature_2m': 'тепло'},
      {...json, 'temperature_2m': double.nan},
      {...json, 'weather_code': 3.5},
      {...json, 'wind_speed_10m': -1},
      {...json, 'time': 'не дата'},
    ]) {
      expect(() => Weather.fromJson(invalid), throwsFormatException);
    }
  });

  test('Неизвестный код не подменяется ясной погодой', () {
    expect(
      Weather.fromJson({...json, 'weather_code': 999}).description,
      'Неизвестное состояние (код 999)',
    );
  });
}
