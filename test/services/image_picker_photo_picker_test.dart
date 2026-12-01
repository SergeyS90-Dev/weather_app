import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weather_app/models/profile_photo.dart';
import 'package:weather_app/services/image_picker_photo_picker.dart';

class FakeImagePicker implements ImagePicker {
  XFile? file;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #pickImage) return Future<XFile?>.value(file);
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test('Адаптер возвращает байты файла и null при отмене', () async {
    final picker = FakeImagePicker();
    final service = ImagePickerPhotoPicker(picker: picker);
    expect(await service.pickPhoto(), isNull);
    picker.file = XFile.fromData(Uint8List.fromList([1, 2, 3]));
    expect(await service.pickPhoto(), orderedEquals([1, 2, 3]));
  });

  test('Адаптер отклоняет файл больше 500 КБ', () async {
    final picker = FakeImagePicker()
      ..file = XFile.fromData(Uint8List(maxProfilePhotoBytes + 1));
    await expectLater(
      ImagePickerPhotoPicker(picker: picker).pickPhoto(),
      throwsA(isA<ProfilePhotoException>()),
    );
  });
}
