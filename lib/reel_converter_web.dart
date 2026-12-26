import 'dart:async';
import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:typed_data';

@JS('vipConvertReelVideo')
external JSPromise<_ConversionResult> _convert(JSUint8Array bytes, JSFunction onProgress, JSString effect, JSNumber strength);

extension type _ConversionResult(JSObject _) implements JSObject {
  external JSUint8Array? get bytes;
  external JSString? get error;
}

Future<void>? _loading;

Future<void> _load() async {
  final script = html.ScriptElement()
    ..src = Uri.parse(html.document.baseUri!).resolve('vip-reel-converter-v2.js').toString()
    ..async = true;
  final ready = Future.any<void>([
    script.onLoad.first.then<void>((_) {}),
    script.onError.first.then<void>((_) {
      throw StateError('تعذر تحميل محوّل الفيديو. حدّث الصفحة وحاول مجدداً.');
    }),
  ]);
  html.document.head!.append(script);
  try {
    await ready.timeout(const Duration(seconds: 20));
  } catch (_) {
    script.remove();
    rethrow;
  }
}

Future<Uint8List> prepareReelVideo(Uint8List bytes, void Function(double) onProgress, {String effect = 'none', double strength = .7}) async {
  try {
    await (_loading ??= _load());
  } catch (_) {
    _loading = null;
    throw StateError('تعذر تحميل محوّل الفيديو. حدّث الصفحة وحاول مجدداً.');
  }
  final result = await _convert(bytes.toJS, ((JSNumber p) {
    onProgress(p.toDartDouble);
  }).toJS, effect.toJS, strength.toJS).toDart.timeout(const Duration(seconds: 130));
  if (result.error != null) throw StateError(result.error!.toDart);
  final data = result.bytes;
  if (data == null) throw StateError('تعذر تجهيز ملف الفيديو.');
  return data.toDart;
}
