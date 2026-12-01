import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/services/profile_storage.dart';
class FakeProfileStorage implements ProfileStorage {
  UserProfile? value;
  bool failLoad = false;
  bool failSave = false;
  int saves = 0;

  @override
  Future<UserProfile?> load() async {
    if (failLoad) throw StateError('load failed');
    return value;
  }

  @override
  Future<void> save(UserProfile profile) async {
    saves++;
    if (failSave) throw StateError('save failed');
    value = profile;
  }
}

class MemoryPreferences implements SharedPreferencesAsync {
  final Map<String, String> values = {};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<Set<String>> getKeys({Set<String>? allowList}) async => values.keys
      .where((key) => allowList == null || allowList.contains(key))
      .toSet();

  @override
  Future<Map<String, Object>> getAll({Set<String>? allowList}) async => {
    for (final key in await getKeys(allowList: allowList)) key: values[key]!,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
