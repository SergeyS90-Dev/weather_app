import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../models/profile_photo.dart';
import 'profile_photo_picker.dart';

class ImagePickerPhotoPicker implements ProfilePhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<Uint8List?> pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    checkPhotoSize(await file.length());
    final bytes = await file.readAsBytes();
    checkPhotoSize(bytes.length);
    return bytes;
  }
}
