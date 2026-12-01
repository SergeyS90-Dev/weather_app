import 'dart:typed_data';

abstract class ProfilePhotoPicker {
  Future<Uint8List?> pickPhoto();
}
