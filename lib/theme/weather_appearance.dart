import 'package:flutter/material.dart';

class WeatherAppearance {
  const WeatherAppearance(this.icon, this.top);
  final IconData icon;
  final Color top;

  factory WeatherAppearance.forCode(int? code) => switch (code) {
    0 ||
    1 => const WeatherAppearance(Icons.wb_sunny_outlined, Color(0xFF594331)),
    2 => const WeatherAppearance(Icons.wb_cloudy_outlined, Color(0xFF354958)),
    3 => const WeatherAppearance(Icons.cloud_outlined, Color(0xFF344152)),
    45 || 48 => const WeatherAppearance(Icons.foggy, Color(0xFF3C4C53)),
    51 ||
    53 ||
    55 ||
    56 ||
    57 ||
    61 ||
    63 ||
    65 ||
    66 ||
    67 ||
    80 ||
    81 ||
    82 => const WeatherAppearance(Icons.water_drop_outlined, Color(0xFF254559)),
    71 ||
    73 ||
    75 ||
    77 ||
    85 ||
    86 => const WeatherAppearance(Icons.ac_unit, Color(0xFF365262)),
    95 || 96 || 97 || 99 => const WeatherAppearance(
      Icons.thunderstorm_outlined,
      Color(0xFF44394F),
    ),
    _ => const WeatherAppearance(Icons.thermostat_outlined, Color(0xFF253443)),
  };
}
