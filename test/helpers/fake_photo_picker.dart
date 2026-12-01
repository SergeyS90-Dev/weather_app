import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:weather_app/services/profile_photo_picker.dart';

class FakePhotoPicker implements ProfilePhotoPicker {
  Uint8List? selection;
  Object? error;
  int calls = 0;

  @override
  Future<Uint8List?> pickPhoto() async {
    calls++;
    if (error != null) throw error!;
    return selection;
  }
}
Future<Uint8List> makeTestPhoto(ui.Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(color, ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(2, 2);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}
