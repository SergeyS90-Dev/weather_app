import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/profile_screen.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_photo_picker.dart';
import 'helpers/fake_profile_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Фото первым действием, восстановление по UID, текст и удаление без потерь',
    () async {
      final bytes = await makeTestPhoto(const ui.Color(0xFF336699));
      final preferences = MemoryPreferences();
      final storage = SharedPreferencesProfileStorage(
        uid: 'photo-first',
        preferences: preferences,
      );
      final picker = FakePhotoPicker()..selection = bytes;
      final first = ProfileViewModel(storage, photoPicker: picker);
      await first.loadProfile();
      await first.choosePhoto();
      expect(first.photoError, isNull);
      expect(first.profile.isComplete, isFalse);
      expect(first.profile.name, isEmpty);
      expect(first.profile.city, isEmpty);
      expect(first.profile.photoBase64, base64Encode(bytes));
      first.dispose();
      final restored = ProfileViewModel(
        SharedPreferencesProfileStorage(
          uid: 'photo-first',
          preferences: preferences,
        ),
        photoPicker: picker,
      );
      addTearDown(restored.dispose);
      await restored.loadProfile();
      expect(restored.loadError, isNull);
      expect(restored.photoBytes, orderedEquals(bytes));
      expect(restored.profile.isComplete, isFalse);
      expect(
        await SharedPreferencesProfileStorage(
          uid: 'another-user',
          preferences: preferences,
        ).load(),
        isNull,
      );
      expect(
        await restored.saveProfile(name: '', city: 'Москва', about: ''),
        isFalse,
      );
      expect(
        await restored.saveProfile(name: 'Имя', city: '', about: ''),
        isFalse,
      );
      expect(restored.profile.photoBase64, base64Encode(bytes));
      expect(
        await restored.saveProfile(name: 'Имя', city: 'Москва', about: ''),
        isTrue,
      );
      expect(restored.profile.isComplete, isTrue);
      expect(restored.profile.photoBase64, base64Encode(bytes));
      await restored.removePhoto();
      expect(restored.profile.name, 'Имя');
      expect(restored.profile.city, 'Москва');
      expect(restored.profile.photoBase64, isNull);
    },
  );

  test(
    'Отмена и ошибка сохранения фото не меняют незаполненный профиль',
    () async {
      final bytes = await makeTestPhoto(const ui.Color(0xFF336699));
      final storage = FakeProfileStorage();
      final picker = FakePhotoPicker();
      final model = ProfileViewModel(storage, photoPicker: picker);
      addTearDown(model.dispose);
      await model.loadProfile();
      await model.choosePhoto();
      expect(storage.saves, 0);
      picker.selection = bytes;
      storage.failSave = true;
      await model.choosePhoto();
      expect(model.photoError, isNotNull);
      expect(model.profile.photoBase64, isNull);
      expect(storage.value, isNull);
      expect(model.isBusy, isFalse);
      storage.failSave = false;
      await model.choosePhoto();
      final previous = model.profile;
      storage.failSave = true;
      await model.removePhoto();
      expect(model.profile, same(previous));
      expect(storage.value!.photoBase64, base64Encode(bytes));
    },
  );

  test('Незаполненный JSON читается; повреждённые типы не принимаются', () {
    for (final profile in [
      const UserProfile.empty(),
      const UserProfile(name: 'Имя', city: '', about: ''),
      const UserProfile(name: '', city: 'Москва', about: ''),
    ]) {
      expect(UserProfile.fromJson(profile.toJson()).toJson(), profile.toJson());
      expect(profile.isComplete, isFalse);
    }
    for (final invalid in <Map<String, dynamic>>[
      {},
      {'name': '', 'city': '', 'about': 1},
      {'name': '', 'city': '', 'about': '', 'photoBase64': 42},
    ]) {
      expect(() => UserProfile.fromJson(invalid), throwsFormatException);
    }
  });

  testWidgets(
    'Подписи и заголовок: пустой и частичный профиль, обязательные поля, заполненный профиль',
    (tester) async {
      final storage = FakeProfileStorage();
      final model = ProfileViewModel(storage, photoPicker: FakePhotoPicker());
      addTearDown(model.dispose);
      await model.loadProfile();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProfileScreen(viewModel: model)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Имя и город пока не указаны'), findsOneWidget);
      await tester.ensureVisible(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Заполнить профиль'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Введите имя'), findsOneWidget);
      expect(find.text('Введите город'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('profile_name')), 'Имя');
      await tester.enterText(find.byKey(const Key('profile_city')), 'Москва');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(storage.saves, 0);
      await tester.ensureVisible(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Заполнить профиль'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile_name')), 'Имя');
      await tester.enterText(find.byKey(const Key('profile_city')), 'Москва');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Имя и город пока не указаны'), findsNothing);
      await tester.ensureVisible(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Редактировать профиль'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Редактировать профиль'),
        ),
        findsOneWidget,
      );
    },
  );
}
