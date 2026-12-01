import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/weather_post.dart';
import 'post_storage.dart';

class SharedPreferencesPostStorage implements PostStorage {
  SharedPreferencesPostStorage({
    required this.uid,
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  final String uid;

  static String keyFor(String uid) =>
      'weather_app.users.${Uri.encodeComponent(uid)}.post.v1';

  String get _postPrefix => '${keyFor(uid)}.item.';

  @override
  Future<List<WeatherPost>> load() async {
    final posts = <WeatherPost>[];
    final ids = <String>{};

    void add(Object? data, {String? key}) {
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Некорректная запись');
      }
      final post = WeatherPost.fromJson(data);
      if (!post.isOwn(uid) ||
          !ids.add(post.id) ||
          (key != null && key != '$_postPrefix${post.id}')) {
        throw const FormatException('Некорректный автор или ID записи');
      }
      posts.add(post);
    }

    // Earlier releases stored the entire account history in a single list.
    final legacy = await _preferences.getString(keyFor(uid));
    if (legacy != null) {
      final items = jsonDecode(legacy);
      if (items is! List) {
        throw const FormatException('Некорректный список записей');
      }
      for (final item in items) {
        add(item);
      }
    }

    final keys = (await _preferences.getKeys())
        .where((key) => key.startsWith(_postPrefix))
        .toSet();
    if (keys.isNotEmpty) {
      final entries = await _preferences.getAll(allowList: keys);
      for (final entry in entries.entries) {
        final value = entry.value;
        if (value is! String) {
          throw const FormatException('Некорректный формат записи');
        }
        add(jsonDecode(value), key: entry.key);
      }
    }
    return posts;
  }

  @override
  Future<void> addPost(WeatherPost post) async {
    if (!post.isOwn(uid)) throw const FormatException('Чужой автор записи');
    await _preferences.setString(
      '$_postPrefix${post.id}',
      jsonEncode(post.toJson()),
    );
  }
}
