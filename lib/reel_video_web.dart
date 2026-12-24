import 'dart:html' as html;
import 'dart:typed_data';
import 'package:video_player/video_player.dart';

class ReelVideoSource {
  final VideoPlayerController controller;
  final String url;
  ReelVideoSource(this.controller,this.url);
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
