import '../models/weather_post.dart';

abstract class PostStorage {
  Future<List<WeatherPost>> load();
  Future<void> addPost(WeatherPost post);
}
