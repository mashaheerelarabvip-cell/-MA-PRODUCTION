// WebRTC 0.12.12 renders remote audio in a separate HTML audio element.
// Call play() during a real viewer gesture, including on Safari/iOS.
// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;

Future<bool> playLiveRendererAudio(int? textureId) async {
  if (textureId == null) return false;
  final element = html.document.getElementById('audio_RTCVideoRenderer-$textureId');
  if (element is! html.AudioElement || element.srcObject == null) return false;
  try {
    // Touch only this viewer's renderer, never the host preview or other calls.
    element.muted = false;
    try { element.volume = 1.0; } catch (_) {}
    // Invoked synchronously before the first await to preserve user activation.
    final playback = element.play();
    await playback.timeout(const Duration(seconds: 5));
    return !element.paused && !element.muted;
  } catch (_) {
    return false;
  }
}
