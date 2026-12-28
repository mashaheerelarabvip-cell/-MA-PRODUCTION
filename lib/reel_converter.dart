import 'dart:typed_data';
import 'reel_video_validation.dart';

Future<Uint8List> prepareReelVideo(Uint8List bytes, void Function(double) onProgress, {String effect = 'none', double strength = .7}) async {
  if (effect != 'none') throw StateError('مؤثرات الفيديو متاحة على نسخة الويب المدعومة.');
  validateReelVideoBytes(bytes);
  onProgress(1);
  return bytes;
}

Future<Uint8List> prepareReelTimeline(Uint8List first, Uint8List? second,
    void Function(double) onProgress, {required String transition, required double seconds,
    String sound = 'none', Uint8List? music, double musicVolume = .3, bool autoCut = false, String? textStyle, List<Uint8List> extras = const []}) async {
  throw StateError('محرّر الانتقالات متاح على نسخة الويب المدعومة.');
}

Future<Uint8List> prepareReelStill(Uint8List bytes, void Function(double) onProgress) async {
  throw StateError('تحويل الصور إلى فيديو متاح على نسخة الويب المدعومة.');
}
