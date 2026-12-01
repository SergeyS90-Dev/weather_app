import 'dart:typed_data';

import 'package:flutter/material.dart';

class ProfilePhotoView extends StatelessWidget {
  const ProfilePhotoView({super.key, required this.bytes});
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    const placeholder = Icon(Icons.camera_alt_outlined, size: 48);
    return Center(
      child: ClipOval(
        child: SizedBox(
          width: 88,
          height: 88,
          child: bytes == null
              ? placeholder
              : Image.memory(
                  bytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  semanticLabel: 'Фотография профиля',
                  errorBuilder: (_, error, stackTrace) => const Tooltip(
                    message: 'Не удалось показать фото',
                    child: placeholder,
                  ),
                ),
        ),
      ),
    );
  }
}
