import 'dart:io';
import 'dart:typed_data';
import 'package:video_player/video_player.dart';

class ReelVideoSource {
  final VideoPlayerController controller;
  final Directory dir;
  ReelVideoSource(this.controller,this.dir);
  Future<bool> applyPreviewSpeed(double rate) async {
    try{await controller.setPlaybackSpeed(rate);return true;}catch(_){return false;}
  }
  Future<bool> applyPreviewVolume(double volume) async {
    try{await controller.setVolume(volume);return true;}catch(_){return false;}
  }
  Future<void> close() async {
    try { await controller.dispose(); } finally { try { await dir.delete(recursive:true); }catch(_){} }
  }
}
Future<ReelVideoSource> createReelVideoSource(Uint8List bytes) async {
  final dir=await Directory.systemTemp.createTemp('vip-reel-');
  try {
    final file=await File('${dir.path}/media.mp4').writeAsBytes(bytes);
    return ReelVideoSource(VideoPlayerController.file(file),dir);
  } catch (_) { try { await dir.delete(recursive:true); }catch(_){} rethrow; }
}
