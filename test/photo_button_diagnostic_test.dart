import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/profile_screen.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_photo_picker.dart';
import 'helpers/fake_profile_storage.dart';

void main() {
  testWidgets(
    'Пустой профиль разрешает выбор и сохраняет подсказку заполнения',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final picker = FakePhotoPicker();
      final model = ProfileViewModel(FakeProfileStorage(), photoPicker: picker);
      addTearDown(model.dispose);
      await model.loadProfile();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.atmospheric,
          home: Scaffold(body: ProfileScreen(viewModel: model)),
        ),
      );
      await tester.tap(find.text('Добавить фото'));
      await tester.pumpAndSettle();
      expect(find.text('Имя и город пока не указаны'), findsOneWidget);
      expect(find.text('Заполнить профиль'), findsOneWidget);
      expect(picker.calls, 1);
      expect(model.isBusy, isFalse);
    },
  );

  test('Заполненный профиль вызывает сервис синхронно; исключение снимает блокировку', () async {
    final picker = FakePhotoPicker()..error = StateError('picker failed');
    final storage = FakeProfileStorage()
      ..value = const UserProfile(name: 'Имя', city: 'Москва', about: '');
    final model = ProfileViewModel(storage, photoPicker: picker);
    addTearDown(model.dispose);
    await model.loadProfile();
    final action = model.choosePhoto();
    expect(picker.calls, 1);
    expect(model.isChangingPhoto, isTrue);
    await model.choosePhoto();
    expect(picker.calls, 1);
    await action;
    expect(model.isBusy, isFalse);
    expect(model.photoError, contains('Не удалось выбрать или сохранить фото'));
    expect(storage.saves, 0);
  });
}
