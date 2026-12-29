import 'dart:html' as html;
import 'dart:typed_data';
import 'package:video_player/video_player.dart';
import 'reel_converter_web.dart';

class ReelVideoSource {
  final VideoPlayerController controller;
  final String url;
  ReelVideoSource(this.controller,this.url);
  Future<bool> applyPreviewSpeed(double rate) async {
    // Apply the controller setting while playing, then verify the actual DOM rate.
    try{await controller.setPlaybackSpeed(rate);}catch(_){}
    return applyNativePreviewSpeed(url,rate);
  }
  Future<bool> applyPreviewVolume(double volume) async {
    try{await controller.setVolume(volume);}catch(_){}
    return applyNativePreviewVolume(url,volume);
  }
  Future<void> close() async {
    try { await controller.dispose(); } finally { html.Url.revokeObjectUrl(url); }
  }
}
Future<ReelVideoSource> createReelVideoSource(Uint8List bytes) async {
  final url=html.Url.createObjectUrlFromBlob(html.Blob([bytes],'video/mp4'));
  try {
    return ReelVideoSource(VideoPlayerController.networkUrl(Uri.parse(url)),url);
  } catch (_) { html.Url.revokeObjectUrl(url); rethrow; }
}
