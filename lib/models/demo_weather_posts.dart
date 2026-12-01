import 'weather.dart';
import 'weather_post.dart';

final demoWeatherPosts = <WeatherPost>[
  WeatherPost(
    id: 'demo-1',
    author: const PostAuthor(
      id: 'demo-anna',
      name: 'Анна (пример)',
      city: 'Москва',
      about: 'Демонстрационный профиль для учебной ленты.',
    ),
    weather: const Weather(
      temperature: 8,
      weatherCode: 3,
      windSpeed: 2,
      time: '2020-01-02T12:00',
    ),
    city: 'Москва',
    comment: 'Учебный пример: прогулка в пасмурную погоду.',
    createdAt: DateTime.utc(2020, 1, 2, 9),
  ),
  WeatherPost(
    id: 'demo-2',
    author: const PostAuthor(
      id: 'demo-ivan',
      name: 'Иван (пример)',
      city: 'Тула',
      about: 'Вымышленный автор демонстрационной записи.',
    ),
    weather: const Weather(
      temperature: 5,
      weatherCode: 61,
      windSpeed: 3,
      time: '2020-01-01T12:00',
    ),
    city: 'Москва',
    comment: 'Учебный пример: взял зонт на прогулку по Москве.',
    createdAt: DateTime.utc(2020, 1, 1, 9),
  ),
];
