import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/profile_photo.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/profile_screen.dart';
import 'package:weather_app/services/profile_photo_validator.dart';
import 'package:weather_app/services/shared_preferences_profile_storage.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_photo_picker.dart';
import 'helpers/fake_profile_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List firstPhoto;
  late Uint8List secondPhoto;
  const original = UserProfile(name: 'Ирина', city: 'Тула', about: 'Прогулки');

  setUpAll(() async {
    firstPhoto = await makeTestPhoto(const ui.Color(0xFFFF0000));
    secondPhoto = await makeTestPhoto(const ui.Color(0xFF0000FF));
  });

  test('Старый JSON без фотографии продолжает читаться', () {
    expect(UserProfile.fromJson(original.toJson()).photoBase64, isNull);
    expect(
      () => UserProfile.fromJson({...original.toJson(), 'photoBase64': 42}),
      throwsFormatException,
    );
    final withPhoto = original.withPhoto(base64Encode(firstPhoto));
    expect(
      UserProfile.fromJson(withPhoto.toJson()).toJson(),
      withPhoto.toJson(),
    );
  });

  test('Лимит 500 КБ включает границу; пустой и больший файл отклоняются', () {
    expect(() => checkPhotoSize(maxProfilePhotoBytes), returnsNormally);
    expect(
      () => checkPhotoSize(maxProfilePhotoBytes + 1),
      throwsA(isA<ProfilePhotoException>()),
    );
    expect(() => checkPhotoSize(0), throwsA(isA<ProfilePhotoException>()));
  });

  test('Проверяется настоящее декодирование изображения', () async {
    final validator = ProfilePhotoValidator();
    await validator.validate(firstPhoto);
    await expectLater(
      validator.validate(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<ProfilePhotoException>()),
    );
  });

  test('Выбор, отмена, замена, редактирование текста и удаление', () async {
    final storage = FakeProfileStorage()..value = original;
    final picker = FakePhotoPicker()..selection = firstPhoto;
    final model = ProfileViewModel(storage, photoPicker: picker);
    addTearDown(model.dispose);
    await model.loadProfile();
    await model.choosePhoto();
    expect(model.photoBytes, orderedEquals(firstPhoto));
    expect(storage.value!.photoBase64, base64Encode(firstPhoto));

    picker.selection = null;
    final beforeCancel = model.profile;
    final saves = storage.saves;
    await model.choosePhoto();
    expect(model.profile, same(beforeCancel));
    expect(storage.saves, saves);

    picker.selection = secondPhoto;
    await model.choosePhoto();
    expect(model.photoBytes, orderedEquals(secondPhoto));
    await model.saveProfile(
      name: 'Ольга',
      city: 'Омск',
      about: 'Новое описание',
    );
    expect(model.profile.photoBase64, base64Encode(secondPhoto));
    await model.removePhoto();
    expect(model.photoBytes, isNull);
    expect(storage.value!.photoBase64, isNull);
    expect(storage.value!.name, 'Ольга');
  });

  test(
    'Фото восстанавливается через JSON новым сервисом и ViewModel',
    () async {
      final preferences = MemoryPreferences();
      final storage = SharedPreferencesProfileStorage(
        uid: 'local-user',
        preferences: preferences,
      );
      await storage.save(original);
      final picker = FakePhotoPicker()..selection = firstPhoto;
      final first = ProfileViewModel(storage, photoPicker: picker);
      await first.loadProfile();
      await first.choosePhoto();
      first.dispose();
      final raw = preferences
          .values[SharedPreferencesProfileStorage.keyFor('local-user')]!;
      expect(raw, isNot(contains('blob:')));
      expect(jsonDecode(raw)['photoBase64'], base64Encode(firstPhoto));

      final restarted = ProfileViewModel(
        SharedPreferencesProfileStorage(
          uid: 'local-user',
          preferences: preferences,
        ),
        photoPicker: FakePhotoPicker(),
      );
      addTearDown(restarted.dispose);
      await restarted.loadProfile();
      expect(restarted.photoBytes, orderedEquals(firstPhoto));
      expect(restarted.profile.name, original.name);
      await restarted.removePhoto();
      final afterRemoval = await storage.load();
      expect(afterRemoval!.photoBase64, isNull);
      expect(afterRemoval.name, original.name);
    },
  );

  test(
    'Повреждённое, пустое и большое фото не меняют прежний профиль',
    () async {
      final storage = FakeProfileStorage()
        ..value = original.withPhoto(base64Encode(firstPhoto));
      final picker = FakePhotoPicker();
      final model = ProfileViewModel(storage, photoPicker: picker);
      addTearDown(model.dispose);
      await model.loadProfile();
      final previous = model.profile;
      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([1, 2, 3]),
        Uint8List(maxProfilePhotoBytes + 1),
      ]) {
        picker.selection = bytes;
        await model.choosePhoto();
        expect(model.profile, same(previous));
        expect(model.photoBytes, orderedEquals(firstPhoto));
        expect(model.photoError, isNotNull);
        expect(model.isBusy, isFalse);
      }
      expect(model.photoError, contains('500 КБ'));
      expect(storage.saves, 0);
    },
  );

  test(
    'Ошибки выбора, записи и удаления сохраняют прежнее фото и текст',
    () async {
      final storage = FakeProfileStorage()
        ..value = original.withPhoto(base64Encode(firstPhoto));
      final picker = FakePhotoPicker()..error = StateError('picker failed');
      final model = ProfileViewModel(storage, photoPicker: picker);
      addTearDown(model.dispose);
      await model.loadProfile();
      final previous = model.profile;
      await model.choosePhoto();
      expect(model.photoError, isNotNull);
      picker.error = null;
      picker.selection = secondPhoto;
      storage.failSave = true;
      await model.choosePhoto();
      expect(model.profile, same(previous));
      expect(storage.value!.toJson(), previous.toJson());
      expect(model.photoError, isNotNull);
      await model.removePhoto();
      expect(model.profile, same(previous));
      expect(model.photoBytes, orderedEquals(firstPhoto));
      expect(model.photoError, contains('удалить'));
      storage.failSave = false;
      await model.choosePhoto();
      expect(model.photoError, isNull);
      expect(model.photoBytes, orderedEquals(secondPhoto));
    },
  );

  test(
    'Повреждённое сохранённое фото не теряет имя, город и описание',
    () async {
      for (final photo in [
        'not base64!',
        base64Encode([1, 2, 3]),
        base64Encode(Uint8List(maxProfilePhotoBytes + 1)),
      ]) {
        final storage = FakeProfileStorage()..value = original.withPhoto(photo);
        final model = ProfileViewModel(storage, photoPicker: FakePhotoPicker());
        await model.loadProfile();
        expect(model.profile.toJson(), original.toJson());
        expect(model.photoBytes, isNull);
        expect(model.loadError, isNull);
        expect(model.photoError, isNotNull);
        expect(storage.saves, 0);
        model.dispose();
      }
    },
  );

  testWidgets('Фото отображается; отмена оставляет его; удаление убирает', (
    tester,
  ) async {
    final storage = FakeProfileStorage()
      ..value = original.withPhoto(base64Encode(firstPhoto));
    final model = ProfileViewModel(storage, photoPicker: FakePhotoPicker());
    addTearDown(model.dispose);
    await tester.runAsync(model.loadProfile);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileScreen(viewModel: model)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Заменить фото'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(storage.saves, 0);
    await tester.tap(find.text('Изменить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить фото'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(find.text('Добавить фото'), findsOneWidget);
    expect(find.text('Ирина'), findsOneWidget);
  });
}
