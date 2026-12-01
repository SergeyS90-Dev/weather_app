import 'dart:convert';
import 'dart:typed_data';

const maxProfilePhotoBytes = 500 * 1024;

class ProfilePhotoException implements Exception {
  const ProfilePhotoException(this.message);
  final String message;
}

void checkPhotoSize(int length) {
  if (length > maxProfilePhotoBytes) {
    throw const ProfilePhotoException(
      'Фото больше 500 КБ. Выберите изображение поменьше.',
    );
  }
  if (length == 0) {
    throw const ProfilePhotoException(
      'Файл пуст. Выберите другое изображение.',
    );
  }
}

Uint8List decodeProfilePhoto(String encoded) {
  if (encoded.length > ((maxProfilePhotoBytes + 2) ~/ 3) * 4) {
    throw const ProfilePhotoException(
      'Фото больше 500 КБ. Выберите изображение поменьше.',
    );
  }
  try {
    final bytes = base64Decode(encoded);
    checkPhotoSize(bytes.length);
    return bytes;
  } on FormatException {
    throw const ProfilePhotoException('Не удалось прочитать сохранённое фото.');
  }
}
