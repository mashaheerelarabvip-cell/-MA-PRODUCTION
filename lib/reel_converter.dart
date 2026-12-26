import 'dart:typed_data';
import 'reel_video_validation.dart';

Future<Uint8List> prepareReelVideo(Uint8List bytes, void Function(double) onProgress) async {
  validateReelVideoBytes(bytes);
  onProgress(1);
  return bytes;
}
