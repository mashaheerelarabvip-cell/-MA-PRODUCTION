import 'dart:typed_data';
import 'reel_video_validation.dart';

Future<Uint8List> prepareReelVideo(Uint8List bytes, void Function(double) onProgress, {String effect = 'none', double strength = .7}) async {
  if (effect != 'none') throw StateError('مؤثرات الفيديو متاحة على نسخة الويب المدعومة.');
  validateReelVideoBytes(bytes);
  onProgress(1);
  return bytes;
}
