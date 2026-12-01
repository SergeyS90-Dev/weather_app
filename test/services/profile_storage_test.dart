import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';

import '../helpers/fake_profile_storage.dart';

void main() {
  test('При отсутствии записи профиль не придумывается', () async {
    final storage = SharedPreferencesProfileStorage(
      uid: 'local-user',
      preferences: MemoryPreferences(),
    );
    expect(await storage.load(), isNull);
  });

  test('Сохранение JSON и восстановление новым экземпляром сервиса', () async {
    final preferences = MemoryPreferences();
    final first = SharedPreferencesProfileStorage(
      uid: 'local-user',
      preferences: preferences,
    );
    const profile = UserProfile(name: 'Ирина', city: 'Тула', about: 'Прогулки');
    await first.save(profile);
    expect(
      jsonDecode(
        preferences.values[SharedPreferencesProfileStorage.keyFor(
          'local-user',
        )]!,
      ),
      profile.toJson(),
    );
    final restarted = SharedPreferencesProfileStorage(
      uid: 'local-user',
      preferences: preferences,
    );
    expect((await restarted.load())!.toJson(), profile.toJson());
  });

  test('Повреждённое хранилище не перезаписывается при чтении', () async {
    final preferences = MemoryPreferences();
    final storage = SharedPreferencesProfileStorage(
      uid: 'local-user',
      preferences: preferences,
    );
    for (final raw in ['broken json', '[]', '{}']) {
      preferences.values[SharedPreferencesProfileStorage.keyFor('local-user')] =
          raw;
      await expectLater(storage.load(), throwsFormatException);
      expect(
        preferences.values[SharedPreferencesProfileStorage.keyFor(
          'local-user',
        )],
        raw,
      );
    }
  });
}
