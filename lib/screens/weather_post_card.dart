import 'package:flutter/material.dart';

import '../models/weather_post.dart';
import '../theme/app_theme.dart';

class WeatherPostCard extends StatelessWidget {
  const WeatherPostCard({
    super.key,
    required this.post,
    required this.isOwn,
    required this.onAuthorTap,
    this.demoTitle = 'Демонстрационная запись',
  });
  final WeatherPost post;
  final bool isOwn;
  final VoidCallback onAuthorTap;
  final String demoTitle;
  @override
  Widget build(BuildContext context) {
    final weather = post.weather;
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      key: ValueKey('post_${post.id}'),
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onAuthorTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isOwn ? 'Ваша локальная запись' : demoTitle,
                style: secondary,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: ValueKey('author_${post.id}'),
                  onPressed: onAuthorTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                  ),
                  child: Text(
                    isOwn ? '${post.author.name} • вы' : post.author.name,
                    softWrap: true,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppTheme.amber,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                post.comment,
                softWrap: true,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${post.city} • ${weather.temperature.toStringAsFixed(1)} °C • ${weather.description}',
                      softWrap: true,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Text('Ветер: ${weather.windSpeed.toStringAsFixed(1)} м/с'),
                    const SizedBox(height: 8),
                    Text(
                      'Погода на ${weather.time.replaceFirst('T', ' ')} (Москва)',
                      style: secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Создано: ${post.createdAt.toUtc().toIso8601String()} (UTC)',
                style: secondary,
              ),
              if (!isOwn) ...[
                const SizedBox(height: 4),
                Text(
                  'Вымышленные данные для учебного примера.',
                  style: secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
