import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';

void main() {
  test('Профиль преобразуется в JSON и обратно', () {
    const profile = UserProfile(
      name: 'Ирина',
      city: 'Тула',
      about: 'Люблю прогулки',
    );
    expect(UserProfile.fromJson(profile.toJson()).toJson(), profile.toJson());
  });

  test('Пробелы удаляются, описание может быть пустым', () {
    final profile = UserProfile.fromJson({
      'name': ' Ирина ',
      'city': ' Тула ',
      'about': ' ',
    });
    expect(profile.toJson(), {'name': 'Ирина', 'city': 'Тула', 'about': ''});
  });

  test('Неверные типы и отсутствующие поля отклоняются', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'name': 1, 'city': 'Тула', 'about': ''},
      {'name': null, 'city': 'Тула', 'about': ''},
      {'name': 'Ирина', 'city': 1, 'about': ''},
    ]) {
      expect(() => UserProfile.fromJson(json), throwsFormatException);
    }
  });
}
