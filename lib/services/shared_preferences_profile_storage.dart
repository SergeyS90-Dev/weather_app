import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import 'profile_storage.dart';

class SharedPreferencesProfileStorage implements ProfileStorage {
  SharedPreferencesProfileStorage({
    required this.uid,
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  final String uid;
  static String keyFor(String uid) =>
      'weather_app.users.${Uri.encodeComponent(uid)}.profile.v1';
  static const storageKey = 'weather_app.user_profile.v1';

  @override
  Future<UserProfile?> load() async {
    final raw = await _preferences.getString(keyFor(uid));
    if (raw == null) return null;
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Некорректный формат профиля');
    }
    return UserProfile.fromJson(json);
  }

  @override
  Future<void> save(UserProfile profile) async {
    await _preferences.setString(keyFor(uid), jsonEncode(profile.toJson()));
  }
}
