import 'dart:async';

import 'package:weather_app/models/weather_post.dart';
import 'package:weather_app/services/post_storage.dart';

class FakePostStorage implements PostStorage {
  List<WeatherPost> value = [];
  bool failLoad = false;
  bool failSave = false;
  int saves = 0;
  Completer<void>? pendingSave;

  @override
  Future<List<WeatherPost>> load() async {
    if (failLoad) throw StateError('load failed');
    return List.of(value);
  }

  @override
  Future<void> addPost(WeatherPost post) async {
    saves++;
    if (pendingSave != null) await pendingSave!.future;
    if (failSave) throw StateError('save failed');
    value = [post, ...value];
  }
}
