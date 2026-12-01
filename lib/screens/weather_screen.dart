import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/weather_appearance.dart';
import '../view_models/weather_view_model.dart';

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key, required this.viewModel, this.onShare});
  final WeatherViewModel viewModel;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, child) {
      final weather = viewModel.weather;
      final appearance = WeatherAppearance.forCode(weather?.weatherCode);
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [appearance.top, AppTheme.background],
          ),
        ),
        child: SizedBox.expand(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'АТМОСФЕРНОЕ ТАБЛО',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: AppTheme.amber, letterSpacing: 2),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Москва',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 20),
                    if (viewModel.isLoading)
                      const _Panel(
                        child: Column(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Загружаем погоду…'),
                          ],
                        ),
                      )
                    else if (viewModel.error != null)
                      _Panel(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.cloud_off_outlined,
                              size: 40,
                              color: AppTheme.amber,
                            ),
                            const SizedBox(height: 12),
                            Text(viewModel.error!, textAlign: TextAlign.center),
                          ],
                        ),
                      )
                    else if (weather != null) ...[
                      _Panel(
                        child: Column(
                          children: [
                            Icon(
                              appearance.icon,
                              size: 56,
                              color: AppTheme.amber,
                              semanticLabel: weather.description,
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${weather.temperature.toStringAsFixed(1)} °C',
                                style: Theme.of(context).textTheme.displayLarge
                                    ?.copyWith(
                                      fontSize: 80,
                                      fontWeight: FontWeight.w300,
                                      color: const Color(0xFFF2F5F8),
                                    ),
                              ),
                            ),
                            Text(
                              weather.description,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: viewModel.isLoading
                              ? null
                              : viewModel.loadWeather,
                          icon: const Icon(Icons.refresh),
                          label: Text(
                            viewModel.error == null
                                ? 'Обновить'
                                : 'Повторить попытку',
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const Key('share_weather'),
                          onPressed: weather == null || viewModel.isLoading
                              ? null
                              : onShare,
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Поделиться погодой'),
                        ),
                      ],
                    ),
                    if (weather != null) ...[
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wind = _Detail(
                            icon: Icons.air,
                            title: 'ВЕТЕР',
                            value:
                                '${weather.windSpeed.toStringAsFixed(1)} м/с',
                          );
                          final time = _Detail(
                            icon: Icons.schedule,
                            title: 'ВРЕМЯ ДАННЫХ',
                            value:
                                'Данные на ${weather.time.replaceFirst('T', ' ')} (Москва)',
                          );
                          return constraints.maxWidth < 520
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    wind,
                                    const SizedBox(height: 12),
                                    time,
                                  ],
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: wind),
                                    const SizedBox(width: 12),
                                    Expanded(child: time),
                                  ],
                                );
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Источник: Open-Meteo • данные погодной модели',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: const Color(0xFFBCCAD7)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppTheme.surface.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF506070)),
    ),
    child: child,
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.amber),
        const SizedBox(height: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppTheme.amber),
        ),
        const SizedBox(height: 8),
        Text(value),
      ],
    ),
  );
}
