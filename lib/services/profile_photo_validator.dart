import 'dart:typed_data';
import 'dart:ui' as ui;

import '../models/profile_photo.dart';

class ProfilePhotoValidator {
  Future<void> validate(Uint8List bytes) async {
    checkPhotoSize(bytes.length);
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 256,
        targetHeight: 256,
        allowUpscaling: false,
      );
      image = (await codec.getNextFrame()).image;
    } catch (_) {
      throw const ProfilePhotoException(
        'Файл повреждён или формат изображения не поддерживается. Выберите другое фото.',
      );
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }
}
