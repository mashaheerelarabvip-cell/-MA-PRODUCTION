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
    String sound = 'none', Uint8List? music, double musicVolume = .3, bool autoCut = false, String? textStyle, List<Uint8List> extras = const [], double musicStart = 0}) async {
  throw StateError('محرّر الانتقالات متاح على نسخة الويب المدعومة.');
}

Future<Uint8List> prepareReelStill(Uint8List bytes, void Function(double) onProgress) async {
  throw StateError('تحويل الصور إلى فيديو متاح على نسخة الويب المدعومة.');
}

Future<List<Map<String,dynamic>>> listArtistTracks(String owner) async => throw UnsupportedError('مكتبة الأغاني المحلية متاحة على الويب.');
Future<void> saveArtistTrack(String owner,String artist,String title,String source,String mime,Uint8List bytes) async => throw UnsupportedError('مكتبة الأغاني المحلية متاحة على الويب.');
Future<Uint8List> readArtistTrack(String owner,String id) async => throw UnsupportedError('مكتبة الأغاني المحلية متاحة على الويب.');
Future<void> removeArtistTrack(String owner,String id) async => throw UnsupportedError('مكتبة الأغاني المحلية متاحة على الويب.');

Future<Uint8List> prepareManualReel(Uint8List bytes,Map<String,dynamic> options,void Function(double) onProgress) async {
  throw UnsupportedError('محرّر الفيديو اليدوي متاح على الويب المدعوم.');
}
