class Weather {
  const Weather({
    required this.temperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.time,
  });

  final double temperature;
  final int weatherCode;
  final double windSpeed;
  // The API returns Moscow local time without a UTC offset.
  final String time;
  String get city => 'Москва';

  factory Weather.fromJson(Map<String, dynamic> json) {
    final temperature = json['temperature_2m'];
    final code = json['weather_code'];
    final wind = json['wind_speed_10m'];
    final time = json['time'];
    if (temperature is! num ||
        !temperature.isFinite ||
        code is! int ||
        wind is! num ||
        !wind.isFinite ||
        wind < 0 ||
        time is! String ||
        DateTime.tryParse(time) == null) {
      throw const FormatException('Неполные или некорректные данные погоды');
    }
    return Weather(
      temperature: temperature.toDouble(),
      weatherCode: code,
      windSpeed: wind.toDouble(),
      time: time,
    );
  }

  Map<String, dynamic> toJson() => {
    'temperature_2m': temperature,
    'weather_code': weatherCode,
    'wind_speed_10m': windSpeed,
    'time': time,
  };

  String get description => switch (weatherCode) {
    0 => 'Ясно',
    1 => 'Преимущественно ясно',
    2 => 'Переменная облачность',
    3 => 'Пасмурно',
    45 => 'Туман',
    48 => 'Туман с изморозью',
    51 => 'Слабая морось',
    53 => 'Умеренная морось',
    55 => 'Сильная морось',
    56 => 'Слабая переохлаждённая морось',
    57 => 'Сильная переохлаждённая морось',
    61 => 'Слабый дождь',
    63 => 'Умеренный дождь',
    65 => 'Сильный дождь',
    66 => 'Слабый переохлаждённый дождь',
    67 => 'Сильный переохлаждённый дождь',
    71 => 'Слабый снег',
    73 => 'Умеренный снег',
    75 => 'Сильный снег',
    77 => 'Снежные зёрна',
    80 => 'Слабый ливень',
    81 => 'Умеренный ливень',
    82 => 'Сильный ливень',
    85 => 'Слабый снежный ливень',
    86 => 'Сильный снежный ливень',
    95 => 'Гроза',
    96 => 'Гроза со слабым градом',
    97 => 'Сильная гроза',
    99 => 'Гроза с сильным градом',
    _ => 'Неизвестное состояние (код $weatherCode)',
  };
}
