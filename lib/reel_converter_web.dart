import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:typed_data';

@JS('vipConvertReelVideo')
external JSPromise<_ConversionResult> _convert(JSUint8Array bytes, JSFunction onProgress, JSString effect, JSNumber strength);

@JS('vipStillToReelVideo')
external JSPromise<_ConversionResult> _stillToVideo(JSUint8Array bytes, JSFunction onProgress);

@JS('vipEditReelTimeline')
external JSPromise<_ConversionResult> _editTimeline(JSUint8Array first, JSUint8Array? second,
    JSFunction onProgress, JSString transition, JSNumber seconds, JSString sound,
    JSUint8Array? music, JSNumber musicVolume, JSBoolean autoCut, JSString? textStyle, JSArray<JSUint8Array> extras, JSNumber musicStart);

extension type _ConversionResult(JSObject _) implements JSObject {
  external JSUint8Array? get bytes;
  external JSString? get error;
}

Future<void>? _loading;

Future<void> _load() async {
  final script = html.ScriptElement()
    ..src = Uri.parse(html.document.baseUri!).resolve('vip-reel-converter-v11.js').toString()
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

Future<Uint8List> prepareReelTimeline(Uint8List first, Uint8List? second,
    void Function(double) onProgress, {required String transition, required double seconds,
    String sound = 'none', Uint8List? music, double musicVolume = .3, bool autoCut = false, String? textStyle, List<Uint8List> extras = const [], double musicStart = 0}) async {
  try { await (_loading ??= _load()); }
  catch (_) { _loading = null; throw StateError('تعذر تحميل محرّر الفيديو. حدّث الصفحة وحاول مجدداً.'); }
  final result = await _editTimeline(first.toJS, second?.toJS, ((JSNumber p) {
    onProgress(p.toDartDouble);
  }).toJS, transition.toJS, seconds.toJS, sound.toJS, music?.toJS, musicVolume.toJS, autoCut.toJS, textStyle?.toJS, extras.map((e)=>e.toJS).toList().toJS, musicStart.toJS)
    .toDart.timeout(const Duration(seconds:190));
  if (result.error != null) throw StateError(result.error!.toDart);
  final data = result.bytes;
  if (data == null) throw StateError('تعذر تجهيز الفيديو.');
  return data.toDart;
}

Future<Uint8List> prepareReelStill(Uint8List bytes, void Function(double) onProgress) async {
  try { await (_loading ??= _load()); }
  catch (_) { _loading=null; throw StateError('تعذر تحميل محرّر الفيديو. حدّث الصفحة وحاول مجدداً.'); }
  final result=await _stillToVideo(bytes.toJS,((JSNumber p){
    onProgress(p.toDartDouble);
  }).toJS).toDart.timeout(const Duration(seconds:130));
  if(result.error!=null)throw StateError(result.error!.toDart);
  final data=result.bytes;
  if(data==null)throw StateError('تعذر تجهيز الصورة.');
  return data.toDart;
}

@JS('vipArtistLibraryList')
external JSPromise<JSString> _artistList(JSString owner);
@JS('vipArtistLibrarySave')
external JSPromise<JSString> _artistSave(JSString owner, JSString artist, JSString title, JSString source, JSString mime, JSUint8Array bytes);
@JS('vipArtistLibraryRead')
external JSPromise<JSUint8Array> _artistRead(JSString owner, JSString id);
@JS('vipArtistLibraryRemove')
external JSPromise<JSBoolean> _artistRemove(JSString owner, JSString id);

Future<void> _loadArtistLibrary() async {
  try { await (_loading ??= _load()); }
  catch (_) { _loading=null; throw StateError('تعذر تحميل مكتبة الأغاني. حدّث الصفحة.'); }
}
Future<List<Map<String,dynamic>>> listArtistTracks(String owner) async {
  await _loadArtistLibrary();
  final data=jsonDecode((await _artistList(owner.toJS).toDart.timeout(const Duration(seconds:20))).toDart) as List;
  return data.map((e)=>Map<String,dynamic>.from(e as Map)).toList();
}
Future<void> saveArtistTrack(String owner,String artist,String title,String source,String mime,Uint8List bytes) async {
  await _loadArtistLibrary();
  await _artistSave(owner.toJS,artist.toJS,title.toJS,source.toJS,mime.toJS,bytes.toJS).toDart.timeout(const Duration(seconds:35));
}
Future<Uint8List> readArtistTrack(String owner,String id) async {
  await _loadArtistLibrary();
  return (await _artistRead(owner.toJS,id.toJS).toDart.timeout(const Duration(seconds:30))).toDart;
}
Future<void> removeArtistTrack(String owner,String id) async {
  await _loadArtistLibrary();
  await _artistRemove(owner.toJS,id.toJS).toDart.timeout(const Duration(seconds:20));
}

@JS('vipManualEditVideo')
external JSPromise<_ConversionResult> _manualEdit(JSUint8Array bytes, JSFunction onProgress, JSString options);
Future<Uint8List> prepareManualReel(Uint8List bytes,Map<String,dynamic> options,void Function(double) onProgress) async {
  try { await (_loading ??= _load()); }
  catch (_) { _loading=null; throw StateError('تعذر تحميل محرّر الفيديو. حدّث الصفحة.'); }
  final result=await _manualEdit(bytes.toJS,((JSNumber p){onProgress(p.toDartDouble);}).toJS,jsonEncode(options).toJS)
    .toDart.timeout(const Duration(seconds:190));
  if(result.error!=null)throw StateError(result.error!.toDart);
  final data=result.bytes;
  if(data==null)throw StateError('تعذر حفظ تعديل الفيديو.');
  return data.toDart;
}

@JS('vipSetPreviewPlaybackRate')
external JSNumber _setNativePreviewRate(JSString url,JSNumber rate);
Future<bool> applyNativePreviewSpeed(String url,double rate) async {
  try{
    await (_loading ??= _load());
  }catch(_){_loading=null;return false;}
  try{return (_setNativePreviewRate(url.toJS,rate.toJS).toDartDouble-rate).abs()<.01;}catch(_){return false;}
}

@JS('vipSetPreviewVolume')
external JSBoolean _setNativePreviewVolume(JSString url,JSNumber volume);
Future<bool> applyNativePreviewVolume(String url,double volume) async {
  try{await (_loading ??= _load());}catch(_){_loading=null;return false;}
  try{return _setNativePreviewVolume(url.toJS,volume.toJS).toDart;}catch(_){return false;}
}
