import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/models/weather.dart';
import 'package:weather_app/models/weather_post.dart';
import 'package:weather_app/services/shared_preferences_post_storage.dart';
import 'package:weather_app/view_models/posts_view_model.dart';

import 'helpers/fake_post_storage.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_weather_service.dart';

const author = UserProfile(
  name: 'Ирина',
  city: 'Тула',
  about: 'Прогулки',
  photoBase64: 'SECRET_PHOTO',
);

void main() {
  test(
    'JSON сохраняет снимок погоды, её время, автора без фотографии и UTC',
    () async {
      final storage = FakePostStorage();
      final model = PostsViewModel(
        storage,
        now: () => DateTime.utc(2026, 11, 10, 12),
        newId: () => 'post-1',
      );
      addTearDown(model.dispose);
      await model.loadPosts();
      expect(
        await model.createPost(
          weather: sampleWeather,
          author: author,
          comment: ' Прогулка ',
        ),
        isTrue,
      );
      final post = model.posts.single;
      expect(post.id, 'post-1');
      expect(post.city, 'Москва');
      expect(post.author.city, 'Тула');
      expect(post.comment, 'Прогулка');
      expect(post.weather.time, sampleWeather.time);
      expect(post.createdAt, DateTime.utc(2026, 11, 10, 12));
      expect(jsonEncode(post.toJson()), isNot(contains('SECRET_PHOTO')));
      expect(WeatherPost.fromJson(post.toJson()).toJson(), post.toJson());
      const refreshed = Weather(
        temperature: 20,
        weatherCode: 0,
        windSpeed: 1,
        time: '2026-11-10T15:00',
      );
      expect(post.weather.temperature, isNot(refreshed.temperature));
      expect(post.weather, isNot(same(sampleWeather)));
      expect(post.weather.toJson(), sampleWeather.toJson());
    },
  );

  test('Некорректный JSON отклоняется', () async {
    final model = PostsViewModel(FakePostStorage());
    addTearDown(model.dispose);
    await model.loadPosts();
    await model.createPost(
      weather: sampleWeather,
      author: author,
      comment: 'Запись',
    );
    final valid = model.posts.single.toJson();
    for (final invalid in <Map<String, dynamic>>[
      {},
      {...valid, 'id': ''},
      {...valid, 'comment': ' '},
      {...valid, 'city': ''},
      {...valid, 'author': {}},
      {...valid, 'weather': {}},
      {...valid, 'createdAt': 'invalid'},
      {...valid, 'createdAt': '2026-11-10T12:00:00'},
    ]) {
      expect(() => WeatherPost.fromJson(invalid), throwsFormatException);
    }
  });

  test('Без погоды и с пустым комментарием запись не создаётся', () async {
    final storage = FakePostStorage();
    final model = PostsViewModel(storage);
    addTearDown(model.dispose);
    await model.loadPosts();
    expect(
      await model.createPost(weather: null, author: author, comment: 'Запись'),
      isFalse,
    );
    expect(
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: ' ',
      ),
      isFalse,
    );
    expect(model.posts, isEmpty);
    expect(storage.saves, 0);
  });

  test(
    'Восстановление JSON новым сервисом, уникальные ID и порядок новых сверху',
    () async {
      final preferences = MemoryPreferences();
      final model = PostsViewModel(
        SharedPreferencesPostStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
        now: () => DateTime.utc(2026),
      );
      await model.loadPosts();
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Первая',
      );
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Вторая',
      );
      expect(model.posts.map((p) => p.id).toSet().length, 2);
      model.dispose();
      final restarted = PostsViewModel(
        SharedPreferencesPostStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
      );
      addTearDown(restarted.dispose);
      await restarted.loadPosts();
      expect(restarted.posts.map((p) => p.comment), ['Вторая', 'Первая']);
      expect(restarted.posts.first.weather.toJson(), sampleWeather.toJson());
      expect(preferences.values, hasLength(2));
    },
  );

  test(
    'Две вкладки сохраняют обе публикации и историю прежней версии',
    () async {
      final preferences = MemoryPreferences();
      PostsViewModel openTab() => PostsViewModel(
        SharedPreferencesPostStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
      );
      final first = openTab();
      final second = openTab();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await first.loadPosts();
      await first.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Архив',
      );
      preferences.values.clear();
      preferences.values[SharedPreferencesPostStorage.keyFor('local-user')] =
          jsonEncode([first.posts.single.toJson()]);
      await Future.wait([first.loadPosts(), second.loadPosts()]);
      await Future.wait([
        first.createPost(
          weather: sampleWeather,
          author: author,
          comment: 'Из первой',
        ),
        second.createPost(
          weather: sampleWeather,
          author: author,
          comment: 'Из второй',
        ),
      ]);
      await first.loadPosts();
      expect(
        first.posts.map((p) => p.comment),
        unorderedEquals(['Архив', 'Из первой', 'Из второй']),
      );
    },
  );

  test('Повторное нажатие во время сохранения игнорируется', () async {
    final storage = FakePostStorage()..pendingSave = Completer<void>();
    final model = PostsViewModel(storage);
    addTearDown(model.dispose);
    await model.loadPosts();
    final saving = model.createPost(
      weather: sampleWeather,
      author: author,
      comment: 'Запись',
    );
    expect(model.isSaving, isTrue);
    expect(
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Дубль',
      ),
      isFalse,
    );
    expect(storage.saves, 1);
    storage.pendingSave!.complete();
    expect(await saving, isTrue);
    expect(model.posts.length, 1);
    expect(model.isSaving, isFalse);
  });

  test('Ошибка записи не меняет список, повторная попытка успешна', () async {
    final storage = FakePostStorage();
    final model = PostsViewModel(storage);
    addTearDown(model.dispose);
    await model.loadPosts();
    await model.createPost(
      weather: sampleWeather,
      author: author,
      comment: 'Старая',
    );
    storage.failSave = true;
    expect(
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Новая',
      ),
      isFalse,
    );
    expect(model.posts.single.comment, 'Старая');
    expect(model.saveError, isNotNull);
    storage.failSave = false;
    expect(
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Новая',
      ),
      isTrue,
    );
    expect(model.posts.length, 2);
    expect(model.saveError, isNull);
  });

  test(
    'Повреждённое хранилище не перезаписывается; повтор загрузки работает',
    () async {
      final preferences = MemoryPreferences();
      preferences.values[SharedPreferencesPostStorage.keyFor('local-user')] =
          'broken json';
      final model = PostsViewModel(
        SharedPreferencesPostStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
      );
      addTearDown(model.dispose);
      await model.loadPosts();
      expect(model.loadError, isNotNull);
      expect(
        await model.createPost(
          weather: sampleWeather,
          author: author,
          comment: 'Запись',
        ),
        isFalse,
      );
      expect(
        preferences.values[SharedPreferencesPostStorage.keyFor('local-user')],
        'broken json',
      );
      preferences.values[SharedPreferencesPostStorage.keyFor('local-user')] =
          '[]';
      await model.loadPosts();
      expect(model.canCreate, isTrue);
      expect(model.loadError, isNull);
    },
  );

  test('Повтор ID не приводит к дублированию; одинаковое время не нарушает порядок', () async {
    var index = 0;
    final model = PostsViewModel(
      FakePostStorage(),
      now: () => DateTime.utc(2026),
      newId: () => 'id-${index++}',
    );
    addTearDown(model.dispose);
    await model.loadPosts();
    await model.createPost(
      weather: sampleWeather,
      author: author,
      comment: 'Первая',
    );
    await model.createPost(
      weather: sampleWeather,
      author: author,
      comment: 'Вторая',
    );
    expect(model.posts.map((p) => p.comment), ['Вторая', 'Первая']);
    index = 0;
    expect(
      await model.createPost(
        weather: sampleWeather,
        author: author,
        comment: 'Повтор ID',
      ),
      isFalse,
    );
    expect(model.posts.length, 2);
  });
}
