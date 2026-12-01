import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/services/profile_storage.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import '../helpers/fake_profile_storage.dart';

class PendingProfileStorage implements ProfileStorage {
  final loadResult = Completer<UserProfile?>();
  final saveResult = Completer<void>();
  int saves = 0;

  @override
  Future<UserProfile?> load() => loadResult.future;
  @override
  Future<void> save(UserProfile profile) {
    saves++;
    return saveResult.future;
  }
}

void main() {
  test('Сохранение и восстановление после пересоздания ViewModel', () async {
    final preferences = MemoryPreferences();
    final first = ProfileViewModel(
      SharedPreferencesProfileStorage(
        uid: 'local-user',
        preferences: preferences,
      ),
    );
    await first.loadProfile();
    expect(first.profile.name, isEmpty);
    expect(
      await first.saveProfile(
        name: ' Ирина ',
        city: ' Тула ',
        about: ' Прогулки ',
      ),
      isTrue,
    );
    first.dispose();
    final restarted = ProfileViewModel(
      SharedPreferencesProfileStorage(
        uid: 'local-user',
        preferences: preferences,
      ),
    );
    addTearDown(restarted.dispose);
    await restarted.loadProfile();
    expect(restarted.profile.toJson(), {
      'name': 'Ирина',
      'city': 'Тула',
      'about': 'Прогулки',
    });
  });

  test('Пустые имя и город не записываются', () async {
    final storage = FakeProfileStorage();
    final model = ProfileViewModel(storage);
    addTearDown(model.dispose);
    expect(
      await model.saveProfile(name: ' ', city: 'Тула', about: ''),
      isFalse,
    );
    expect(
      await model.saveProfile(name: 'Ирина', city: ' ', about: ''),
      isFalse,
    );
    expect(storage.saves, 0);
    expect(model.saveError, isNotNull);
  });

  test('Ошибка чтения и повторная загрузка', () async {
    final storage = FakeProfileStorage()..failLoad = true;
    final model = ProfileViewModel(storage);
    addTearDown(model.dispose);
    await model.loadProfile();
    expect(model.isLoading, isFalse);
    expect(model.loadError, isNotNull);
    storage.failLoad = false;
    storage.value = const UserProfile(name: 'Ирина', city: 'Тула', about: '');
    await model.loadProfile();
    expect(model.loadError, isNull);
    expect(model.profile.name, 'Ирина');
  });

  test('Ошибка записи сохраняет прежний профиль; повтор успешен', () async {
    final storage = FakeProfileStorage();
    final model = ProfileViewModel(storage);
    addTearDown(model.dispose);
    await model.saveProfile(name: 'Ирина', city: 'Тула', about: '');
    storage.failSave = true;
    expect(
      await model.saveProfile(name: 'Ольга', city: 'Омск', about: ''),
      isFalse,
    );
    expect(model.profile.name, 'Ирина');
    expect(model.saveError, isNotNull);
    expect(model.isSaving, isFalse);
    storage.failSave = false;
    expect(
      await model.saveProfile(name: 'Ольга', city: 'Омск', about: ''),
      isTrue,
    );
    expect(model.profile.name, 'Ольга');
    expect(model.saveError, isNull);
  });

  test(
    'Состояния загрузки/сохранения и защита от двойного сохранения',
    () async {
      final storage = PendingProfileStorage();
      final model = ProfileViewModel(storage);
      addTearDown(model.dispose);
      final loading = model.loadProfile();
      expect(model.isLoading, isTrue);
      storage.loadResult.complete(null);
      await loading;
      expect(model.isLoading, isFalse);
      final saving = model.saveProfile(name: 'Ирина', city: 'Тула', about: '');
      expect(model.isSaving, isTrue);
      expect(model.profile.name, isEmpty);
      expect(
        await model.saveProfile(name: 'Ольга', city: 'Омск', about: ''),
        isFalse,
      );
      expect(storage.saves, 1);
      storage.saveResult.complete();
      expect(await saving, isTrue);
      expect(model.isSaving, isFalse);
      expect(model.profile.name, 'Ирина');
    },
  );

  test('Поздний ответ после dispose не уведомляет слушателей', () async {
    final storage = PendingProfileStorage();
    final model = ProfileViewModel(storage);
    var notifications = 0;
    model.addListener(() => notifications++);
    final loading = model.loadProfile();
    model.dispose();
    storage.loadResult.complete(null);
    await loading;
    expect(notifications, 1);
  });
}
