import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart' as files;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'reel_video_io.dart' if (dart.library.html) 'reel_video_web.dart';
import 'reel_video_validation.dart';
import 'reel_photo_filters.dart';
import 'reel_photo_editor.dart';
import 'vip_artist_library.dart';
import 'vip_manual_video_editor.dart';
import 'reel_converter.dart' if (dart.library.html) 'reel_converter_web.dart';

const _gold = Color(0xffe5c477);
const _ink = Color(0xff14090e);
const _posts = 'vipReelsV1';
const _reports = 'vipReelReportsV1';
const _follows = 'vipReelFollowsV1';
const _videoOptIn = bool.fromEnvironment('VIP_REELS_VIDEO_ENABLED');
const _videoEndpoint = String.fromEnvironment('VIP_REELS_VIDEO_ENDPOINT');
const _videoPublicKey = String.fromEnvironment('VIP_REELS_VIDEO_PUBLIC_KEY');
const _videoLimit = maxReelVideoBytes;
final _videoUri = Uri.tryParse(_videoEndpoint);
final _videoEnabled = _videoOptIn && _videoUri != null && _videoUri!.scheme == 'https'
    && _videoUri!.host == 'musjzqdgsoiwvfixeekx.supabase.co' && _videoUri!.userInfo.isEmpty
    && !_videoUri!.hasPort && !_videoUri!.hasQuery && !_videoUri!.hasFragment
    && _videoUri!.path == '/functions/v1/vip-reels-video'
    && _videoPublicKey.startsWith('sb_publishable_');
final _db = FirebaseFirestore.instance;
CollectionReference<Map<String,dynamic>> get _reels => _db.collection(_posts);
DocumentReference<Map<String,dynamic>> _follow(String uid, String target) =>
    _db.collection(_follows).doc(uid).collection('members').doc(target);
// Only the dedicated private gateway receives Firebase ID tokens. No storage credentials or
// download links are embedded in the app. The server rechecks Firestore membership each time.
Future<Uint8List> _videoRequest(String method, String post, [Uint8List? data]) async {
  if (!_videoEnabled || !RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(post)) {
    throw StateError('خدمة الفيديو غير مفعّلة.');
  }
  final user = FirebaseAuth.instance.currentUser;
  final token = await user?.getIdToken();
  if (token == null || token.isEmpty) throw StateError('سجّل الدخول مجدداً.');
  final client = http.Client();
  try {
    final request = http.Request(method, _videoUri!.replace(queryParameters: {'post': post}))
      ..followRedirects = false
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['apikey'] = _videoPublicKey;
    if(data != null) {
      request.headers['Content-Type'] = 'video/mp4';
      request.bodyBytes = data;
    }
    final response = await client.send(request).timeout(const Duration(seconds: 75));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.stream.take(1).drain<void>().timeout(const Duration(seconds: 10));
      if (response.statusCode == 429) throw StateError('تم بلوغ حدّ الفيديو المجاني. حاول لاحقاً.');
      if (response.statusCode == 413) throw StateError('اختر فيديو MP4 بحجم لا يتجاوز 6 MB.');
      if (response.statusCode == 415) throw StateError('صيغة الفيديو غير مدعومة. اختر MP4.');
      if (response.statusCode == 401 || response.statusCode == 403) throw StateError('الصلاحيات لا تسمح بهذه العملية.');
      throw StateError('خدمة الفيديو غير متاحة حالياً.');
    }
    if (method != 'GET') {
      await response.stream.drain<void>().timeout(const Duration(seconds: 10));
      return Uint8List(0);
    }
    if (response.contentLength != null && response.contentLength! > _videoLimit) {
      throw StateError('حجم الفيديو غير مدعوم.');
    }
    final out = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
      if (out.length + chunk.length > _videoLimit) throw StateError('حجم الفيديو غير مدعوم.');
      out.add(chunk);
    }
    return out.takeBytes();
  } finally { client.close(); }
}

String _error(Object e) {
  if (e is FirebaseException) {
    if (e.code == 'permission-denied' || e.code == 'unauthorized') {
      return 'الصلاحيات غير مفعّلة أو الحساب غير مخوّل.';
    }
    if (e.code == 'bucket-not-found' || e.code == 'object-not-found') {
      return 'تخزين الفيديو غير متاح أو الملف غير موجود.';
    }
  }
  if (e is StateError) return e.message.toString();
  return 'تعذّر إتمام العملية. تحقق من الاتصال وحاول مجدداً.';
}

Widget _frame(Widget child) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    gradient: const LinearGradient(colors: [Color(0xff410b13),Color(0xff18070b),Color(0xff090305)]),
    border: Border.all(color: _gold.withOpacity(.8)), borderRadius: BorderRadius.circular(20),
    boxShadow: const [BoxShadow(color: Color(0x55d51c40), blurRadius: 12)]),
  child: child);

class VipReelsPage extends StatelessWidget {
  const VipReelsPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    appBar: AppBar(title: const Text('VIP Reels', style: TextStyle(color: _gold))),
    body: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.idTokenChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final user = snapshot.data;
        if (user == null || !user.emailVerified) return const Center(child: Padding(
          padding: EdgeInsets.all(20), child: Text('سجّل الدخول بحساب موثّق بالبريد الإلكتروني أولاً.',textAlign: TextAlign.center)));
        return _ReelsMember(key: ValueKey(user.uid), user: user);
      }
    )
  );
}

class _ReelsMember extends StatelessWidget {
  final User user;
  const _ReelsMember({super.key, required this.user});
  @override Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream: _db.collection('chatAccess').doc(user.uid).snapshots(includeMetadataChanges: true),
    builder: (c, access) {
      if (access.hasError) return const Center(child: Text('تعذّر التحقّق من صلاحية الأعضاء.'));
      if (!access.hasData || access.data!.metadata.isFromCache) return const Center(child: CircularProgressIndicator());
      if (access.data!.data()?['enabled'] != true) return const Center(child: Text('القسم خاص بالأعضاء المعتمدين من الإدارة.'));
      return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: _db.collection('chatSanctions').doc(user.uid).snapshots(includeMetadataChanges: true),
        builder: (c,s) {
          if (s.hasError) return const Center(child: Text('تعذّر التحقّق من صلاحيات الحساب.'));
          if (!s.hasData || s.data!.metadata.isFromCache) return const Center(child: CircularProgressIndicator());
          if (s.data!.data()?['mode'] == 'ban') return const Center(child: Text('هذا الحساب غير مخوّل بالمشاركة.'));
          final muted = s.data!.data()?['mode'] == 'mute';
          return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
            stream: _db.collection('chatAdmins').doc(user.uid).snapshots(includeMetadataChanges: true),
            builder: (c,a) => _ReelsFeed(key: ValueKey(user.uid), user: user,
              admin: !a.hasError && a.hasData && !a.data!.metadata.isFromCache && a.data!.data()?['enabled'] == true,
              muted: muted));
        });
    });

}

class _ReelsFeed extends StatefulWidget {
  final User user;
  final bool admin, muted;
  const _ReelsFeed({super.key, required this.user, required this.admin, required this.muted});
  @override State<_ReelsFeed> createState() => _ReelsFeedState();
}

class _ReelsFeedState extends State<_ReelsFeed> {
  String mode = 'feed';
  int selected = 0;
  @override void didUpdateWidget(covariant _ReelsFeed old) {
    super.didUpdateWidget(old);
    if (!widget.admin && (mode == 'review' || mode == 'reports')) { mode = 'feed'; selected = 0; }
  }
  void change(String value) => setState(() { mode = value; selected = 0; });
  Query<Map<String,dynamic>> get query {
    if (mode == 'mine') return _reels.where('owner', isEqualTo: widget.user.uid).limit(20);
    return _reels.where('status', isEqualTo: mode == 'review' ? 'pending' : 'approved').limit(20);
  }
  Widget chip(String value, String text) => ChoiceChip(label: Text(text), selected: mode == value,
    onSelected: (_) => change(value), selectedColor: const Color(0xff77152a));
  @override Widget build(BuildContext context) => SafeArea(child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 620),
    child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(10,8,10,4), child: Row(children: [
        Expanded(child: Wrap(spacing: 5, runSpacing: 2, children: [
          chip('feed','الريلز'), chip('mine','منشوراتي'),
          if (widget.admin) chip('review','المراجعة'),
          if (widget.admin) chip('reports','البلاغات'),
        ])),
        IconButton.filled(onPressed: widget.muted ? null : () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _ReelComposer(user: widget.user, admin: widget.admin)));
        }, icon: const Icon(Icons.add), tooltip: 'إضافة ريل'),
      ])),
      if (mode == 'review') const Padding(padding: EdgeInsets.all(6),
        child: Text('المحتوى لا يظهر للأعضاء قبل اعتماد الإدارة.', style: TextStyle(color: _gold))),
      if (mode == 'reports') Expanded(child: _ReportList(user: widget.user))
      else Expanded(child: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream: query.snapshots(includeMetadataChanges: true),
        builder: (c,s) {
          if (s.hasError) return const Center(child: Padding(padding: EdgeInsets.all(18),
            child: Text('لم يتم تفعيل قواعد VIP Reels في Firebase بعد، أو تعذّر الاتصال. لا يوجد نشر تجريبي وهمي.', textAlign: TextAlign.center)));
          if (!s.hasData || s.data!.metadata.isFromCache) return const Center(child: CircularProgressIndicator());
          final docs = s.data!.docs.where((d) => d.data()['status'] != 'removed' && (widget.admin || d.data()['kind'] != 'video')).toList();
          docs.sort((a,b) => ((b.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0)
            .compareTo((a.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
          if (docs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(20), child: _frame(Column(mainAxisSize: MainAxisSize.min,children: [
            Icon(mode == 'review' ? Icons.fact_check_outlined : Icons.video_library_outlined, color: _gold,size: 56),
            const SizedBox(height: 12),
            Text(mode == 'review' ? 'لا توجد منشورات بانتظار المراجعة' : mode == 'mine' ? 'لم تضف منشورات بعد' : 'لا توجد ريلز معتمدة بعد',textAlign: TextAlign.center),
            if (mode == 'feed' && !widget.muted) TextButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => _ReelComposer(user: widget.user, admin: widget.admin))), icon: const Icon(Icons.add), label: const Text('أضف أول صورة أو ريل'))
          ]))));
          return PageView.builder(key: ValueKey(mode), scrollDirection: Axis.vertical,
            onPageChanged: (i) => setState(() => selected = i), itemCount: docs.length,
            itemBuilder: (c,i) => _ReelCard(key: ValueKey(docs[i].id), doc: docs[i], user: widget.user,
              admin: widget.admin, muted: widget.muted, active: i == selected, reviewing: mode == 'review'));
        })),
    ]),
  )));
}

class _ReelComposer extends StatefulWidget {
  final User user;
  final bool admin;
  const _ReelComposer({required this.user, required this.admin});
  @override State<_ReelComposer> createState() => _ReelComposerState();
}

class _AutoCutClip {
  final Uint8List bytes;
  final String name;
  const _AutoCutClip(this.bytes,this.name);
}

class _ReelComposerState extends State<_ReelComposer> {
  final caption = TextEditingController();
  final videoText = TextEditingController();
  String textPreset='classic', textFont='sans', textPosition='center', textAnimation='none', textColor='#ffffff';
  double textSize=.085;
  static const textPresets=<String,String>{'classic':'Classic','gold':'Gold','outline':'Outline','neon':'Neon','box':'Box','shadow':'Shadow'};
  static const textFonts=<String,String>{'sans':'Sans','serif':'Serif','mono':'Mono'};
  static const textPositions=<String,String>{'top':'أعلى','center':'وسط','bottom':'أسفل'};
  static const textAnimations=<String,String>{'none':'ثابت','fade':'Fade','slide':'Slide','pop':'Pop'};
  static const textColors=<String,Color>{'#ffffff':Colors.white,'#e5c477':_gold,'#ff638f':Color(0xffff638f),'#6ef2ff':Color(0xff6ef2ff),'#101010':Color(0xff101010)};
  String? get videoTextOptions => videoText.text.trim().isEmpty ? null : jsonEncode({
    'text':videoText.text, 'style':textPreset,'font':textFont,'position':textPosition,
    'animation':textAnimation,'color':textColor,'size':textSize,
  });

  Uint8List? data;
  bool video = false, busy = false, consent = false;
  String note = '';
  String? videoFileName;
  Uint8List? originalVideo,manualUndo;
  String selectedEffect = 'gold', appliedEffect = 'none';
  double effectStrength = .7, appliedStrength = .7;
  static const videoEffects = <String,String>{'gold':'✨ نجوم ذهبية','diamond':'💎 ألماس 3D','crown':'👑 تاج ملكي','neon':'💫 هالات نيون'};
  static const musicCatalog = <String,String>{
    'dabke':'VIP Dabke • دبكة','oriental':'Royal Oud • شرقي',
    'electro':'Neon Pulse • بوب إلكتروني','lofi':'Midnight Lounge • Lo-fi',
  };
  AudioPlayer? musicPreview;
  StreamSubscription<void>? musicFinished;
  String? previewTrack;
  Future<void> stopMusicPreview() async {
    try { await musicPreview?.stop(); } catch (_) {}
    if (mounted && previewTrack != null) setState(() => previewTrack = null);
  }
  Future<void> previewMusic(String id) async {
    if (busy || !musicCatalog.containsKey(id)) return;
    if (previewTrack == id) { await stopMusicPreview(); return; }
    setState(() { busy = true; previewTrack = id; note = ''; });
    try {
      if (musicPreview == null) {
        musicPreview = AudioPlayer();
        musicFinished = musicPreview!.onPlayerComplete.listen((_) {
          if (mounted) setState(() => previewTrack = null);
        });
      }
      await musicPreview!.stop();
      final bytes = await rootBundle.load('assets/vip_music/$id.mp3');
      if (!mounted) return;
      await musicPreview!.play(BytesSource(bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes),mimeType:'audio/mpeg'));
    } catch(e) {
      if(mounted)setState(() { previewTrack=null; note='تعذرت معاينة الصوت. جرّب مجدداً.'; });
    } finally { if(mounted)setState(() => busy=false); }
  }
  Future<void> chooseMusic(String id) async {
    if (busy || !musicCatalog.containsKey(id)) return;
    setState(() { busy=true; note=''; });
    try {
      await stopMusicPreview();
      final bytes = await rootBundle.load('assets/vip_music/$id.mp3');
      if (mounted) changeTimeline(() {
        audioFile = bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes);
        audioName = musicCatalog[id]!; musicStart=0;
      });
    } catch(e) { if(mounted)setState(()=>note='تعذر تحميل الموسيقى. حدّث التطبيق وحاول مجدداً.'); }
    finally { if(mounted)setState(()=>busy=false); }
  }
  double musicStart=0;
  Future<void> openArtistLibrary() async {
    if(busy || !canVideo || !kIsWeb)return;
    await stopMusicPreview();
    if(!mounted)return;
    final picked=await Navigator.of(context).push<VipArtistSelection>(MaterialPageRoute(builder:(_)=>VipArtistLibrary(owner:widget.user.uid,canSelect:video&&data!=null)));
    if(mounted&&picked!=null)changeTimeline((){
      audioFile=picked.bytes; audioName='${picked.artist} • ${picked.title}'; musicStart=picked.start;
    });
  }
  Uint8List? timelineBase, secondClip, audioFile;
  String? secondName, audioName;
  final List<_AutoCutClip> extraClips = [];
  List<_AutoCutClip> get autoCutItems => [
    if(video && (timelineBase ?? data)!=null) _AutoCutClip((timelineBase ?? data)!,videoFileName ?? 'MP4'),
    if(secondClip!=null) _AutoCutClip(secondClip!,secondName ?? 'MP4'),
    ...extraClips,
  ];
  String transition = 'none', transitionSound = 'none';
  double transitionSeconds = .6, musicVolume = .3;
  bool timelineDirty = false;
  static const transitions = <String,String>{'none':'بدون انتقال','fade':'Fade','zoom':'Zoom','flash':'Flash','spin':'Spin 3D','glitch':'Glitch','slide':'Slide','blur':'Blur'};
  static const transitionSounds = <String,String>{'none':'بدون صوت إضافي','whoosh':'Whoosh','pop':'Pop','spark':'Spark'};
  void changeTimeline(VoidCallback edit) {
    setState(() { edit(); timelineDirty = true; consent = false; note = ''; });
  }
  void changeTextStyle(VoidCallback edit) {
    if(videoText.text.trim().isEmpty){setState(edit);}
    else{changeTimeline(edit);}
  }
  void resetTimelineFields() {
    timelineBase = null; secondClip = null; audioFile = null; extraClips.clear();
    secondName = null; audioName = null; musicStart=0; transition = 'none'; transitionSound = 'none';
    videoText.clear(); textPreset='classic'; textFont='sans'; textPosition='center'; textAnimation='none'; textColor='#ffffff'; textSize=.085;
    transitionSeconds = .6; musicVolume = .3; timelineDirty = false;
  }
  void restoreTimeline() {
    if (busy) return;
    unawaited(stopMusicPreview());
    setState(() {
      if (timelineBase != null) data = timelineBase;
      resetTimelineFields(); consent = false; note = 'تم إلغاء تعديل الانتقالات والصوت.';
    });
  }
  Future<void> pickTimelineFile(bool audio) async {
    if (busy || !canVideo || !kIsWeb || !video || data == null) return;
    setState(() { busy = true; progress = null; note = ''; });
    try {
      final chosen = await files.openFile(acceptedTypeGroups: audio ? const [
        files.XTypeGroup(label:'Audio', extensions:['mp3','m4a','wav','aac','ogg','flac'], mimeTypes:['audio/mpeg','audio/mp4','audio/wav','audio/aac','audio/ogg','audio/flac']),
      ] : const [
        files.XTypeGroup(label:'MOV / MP4',extensions:['mp4','mov'],mimeTypes:['video/mp4','video/quicktime']),
      ]);
      if (chosen == null || !mounted) return;
      await stopMusicPreview();
      final size = await chosen.length().timeout(const Duration(seconds:30));
      if (size < 1 || size > (audio?20:50)*1024*1024) throw StateError(audio?'اختر صوتاً حتى 20 MB.':'اختر فيديو حتى 50 MB.');
      final bytes = await chosen.readAsBytes().timeout(const Duration(seconds:30));
      if (bytes.length < 1 || bytes.length > (audio?20:50)*1024*1024) throw StateError('حجم الملف غير صالح.');
      if (!mounted) return;
      if (audio) {
        changeTimeline(() { audioFile = bytes; audioName = chosen.name; musicStart=0; });
      } else {
        setState(() { note = 'جارٍ تجهيز المقطع الثاني…'; progress = 0; });
        final prepared = await prepareReelVideo(bytes,(p) { if (mounted) setState(() => progress = p.clamp(0,1).toDouble()); });
        validateReelVideoBytes(prepared);
        if (mounted) changeTimeline(() { secondClip = prepared; secondName = chosen.name; if(transition=='none')transition='fade'; });
      }
    } catch(e) { if (mounted) setState(() => note = _error(e)); }
    finally { if (mounted) setState(() { busy = false; progress = null; }); }
  }
  // Preserve selection order and the previous draft if any conversion fails.
  void setAutoCutItems(List<_AutoCutClip> items) {
    if(items.isEmpty) return;
    if(!video) resetTimelineFields();
    timelineBase=null; data=items.first.bytes; originalVideo=items.first.bytes; manualUndo=null;
    video=true; videoFileName=items.first.name; photoSource=null;
    photoEdits=const VipPhotoEdits(); appliedEffect='none';
    secondClip=items.length>1?items[1].bytes:null;
    secondName=items.length>1?items[1].name:null;
    extraClips..clear()..addAll(items.skip(2));
    if(items.length>1 && transition=='none') transition='fade';
    timelineDirty=true; consent=false;
    note='تم اختيار ${items.length} مقاطع. اختر الموسيقى ثم أنشئ المونتاج.';
  }
  Future<void> pickAutoCutClips({bool append=false}) async {
    if(busy || !canVideo || !kIsWeb) return;
    final previous=append?autoCutItems:<_AutoCutClip>[];
    if(previous.length>=5) return;
    setState(() { busy=true; progress=null; note=''; });
    try {
      // Open the picker without a preceding asynchronous operation on iOS.
      final chosen=await files.openFiles(acceptedTypeGroups:const [
        files.XTypeGroup(label:'Photos / Videos',extensions:['mp4','mov','jpg','jpeg','png','webp'],mimeTypes:['video/mp4','video/quicktime','image/jpeg','image/png','image/webp']),
      ]);
      if(!mounted || chosen.isEmpty) return;
      if(chosen.length+previous.length>5) throw StateError('اختر حتى 5 مقاطع فقط.');
      await stopMusicPreview();
      final prepared=<_AutoCutClip>[...previous];
      for(var i=0;i<chosen.length;i++){
        final file=chosen[i];
        if(!mounted) return;
        setState(() { note='جارٍ تجهيز المقطع ${i+1} من ${chosen.length}…'; progress=i/chosen.length; });
        final isPhoto=RegExp(r'\.(jpg|jpeg|png|webp)$',caseSensitive:false).hasMatch(file.name);
        final limit=(isPhoto?8:50)*1024*1024;
        final size=await file.length().timeout(const Duration(seconds:30));
        if(size<1 || size>limit) throw StateError(isPhoto?'الصورة حتى 8 MB.':'كل فيديو حتى 50 MB.');
        final bytes=await file.readAsBytes().timeout(const Duration(seconds:30));
        if(bytes.isEmpty || bytes.length>limit) throw StateError('حجم الفيديو غير صالح.');
        void report(double p){if(mounted)setState(()=>progress=(i+p.clamp(0,1))/chosen.length);}
        final clip=isPhoto
            ? await prepareReelStill(img.encodeJpg(prepareVipPhoto(bytes),quality:90),report)
            : await prepareReelVideo(bytes,report);
        validateReelVideoBytes(clip);
        prepared.add(_AutoCutClip(clip,file.name));
      }
      if(mounted)setState(()=>setAutoCutItems(prepared));
    } catch(e) { if(mounted)setState(()=>note='${_error(e)} • المقاطع السابقة محفوظة.'); }
    finally { if(mounted)setState((){busy=false;progress=null;}); }
  }
  final videoEditorKey=GlobalKey();
  Future<void> openManualEditor() async {
    if(busy||!canVideo||!kIsWeb)return;
    FocusManager.instance.primaryFocus?.unfocus();
    if(!video||data==null)await pick(true);
    if(!mounted||!video||data==null)return;
    if(timelineDirty){
      final message='احفظ تعديل المونتاج الحالي أو ألغِه قبل التعديل اليدوي.';
      setState(()=>note=message);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
      return;
    }
    final source=data!;
    setState(()=>busy=true);
    try{
      await stopMusicPreview();
      if(!mounted)return;
      final edited=await Navigator.of(context).push<Uint8List>(MaterialPageRoute(builder:(_)=>VipManualVideoEditor(bytes:source)));
      if(edited==null||!mounted)return;
      validateReelVideoBytes(edited);
      setState((){
        manualUndo=source;resetTimelineFields();data=edited;originalVideo=edited;consent=false;
        appliedEffect='none';selectedEffect='gold';effectStrength=.7;appliedStrength=.7;
        note='تم حفظ القص والتعديل. يمكنك إضافة النص أو الموسيقى أو المؤثرات.';
      });
    }catch(e){if(mounted)setState(()=>note=_error(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> undoManualEditor() async {
    final previous=manualUndo;
    if(previous==null||busy||timelineDirty)return;
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('العودة للفيديو قبل التعديل اليدوي؟'),
      content:const Text('سيتم استرجاع النسخة السابقة وإلغاء التعديلات اللاحقة على هذه النسخة.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('استرجاع'))]));
    if(accepted!=true||!mounted)return;
    await stopMusicPreview();if(!mounted)return;
    setState((){resetTimelineFields();data=previous;originalVideo=previous;manualUndo=null;appliedEffect='none';consent=false;
      note='تم استرجاع النسخة السابقة.';});
  }
  Future<void> openVideoEditor() async {
    if(busy || !canVideo || !kIsWeb)return;
    FocusManager.instance.primaryFocus?.unfocus();
    if(!video || data==null)await pick(true);
    if(!mounted || !video || data==null)return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      final target=videoEditorKey.currentContext;
      if(mounted && target!=null)Scrollable.ensureVisible(target,duration:const Duration(milliseconds:300),alignment:.04);
    });
  }
  Future<void> openAutoCut() async {
    if(busy || !canVideo || !kIsWeb) return;
    FocusManager.instance.primaryFocus?.unfocus();
    while(mounted && !busy){
      final items=autoCutItems;
      final action=await showDialog<String>(context:context,builder:(dialogContext){
        void choose(String value)=>Navigator.pop(dialogContext,value);
        return AlertDialog(
          title:const Text('AutoCut • مونتاج تلقائي'),
          scrollable:true,
          content:SizedBox(width:420,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            const Text('اختر 2–5 صور أو فيديوهات لتركيب مونتاج واحد حتى 8 ثوانٍ.'),
            const SizedBox(height:10),
            FilledButton.icon(onPressed:()=>choose('batch'),icon:const Icon(Icons.video_library_outlined),label:const Text('اختيار صور وفيديوهات')),
            if(items.isNotEmpty && items.length<5) OutlinedButton.icon(onPressed:()=>choose('append'),icon:const Icon(Icons.add),label:const Text('إضافة صور أو فيديوهات للقائمة')),
            Text('المقاطع: ${items.length} / 5',style:const TextStyle(color:_gold)),
            for(var i=0;i<items.length;i++) ListTile(
              contentPadding:EdgeInsets.zero,dense:true,
              leading:Text('${i+1}'),title:Text(items[i].name,maxLines:2,overflow:TextOverflow.ellipsis),
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                IconButton(visualDensity:VisualDensity.compact,iconSize:20,tooltip:'تحريك لأعلى',onPressed:i==0?null:()=>choose('up:$i'),icon:const Icon(Icons.keyboard_arrow_up)),
                IconButton(visualDensity:VisualDensity.compact,iconSize:20,tooltip:'تحريك لأسفل',onPressed:i==items.length-1?null:()=>choose('down:$i'),icon:const Icon(Icons.keyboard_arrow_down)),
                IconButton(visualDensity:VisualDensity.compact,iconSize:20,tooltip:'إزالة المقطع',onPressed:items.length<2?null:()=>choose('remove:$i'),icon:const Icon(Icons.close)),
              ]),
            ),
            const Divider(),
            const Text('اختر الموسيقى',style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),
            if(audioName!=null) Text('✓ $audioName'),
            for(final track in musicCatalog.entries) OutlinedButton(onPressed:()=>choose('music:${track.key}'),child:Text(track.value)),
            OutlinedButton.icon(onPressed:items.isEmpty?null:()=>choose('audio'),icon:const Icon(Icons.library_music_outlined),label:const Text('اختيار ملف صوت من جهازك')),
            OutlinedButton.icon(onPressed:items.isEmpty?null:()=>choose('artist-library'),icon:const Icon(Icons.music_note),label:const Text('VIP Music Library • أغاني الفنانين')),
            if(items.length<2 || audioFile==null) const Text('يلزم مقطعان على الأقل وموسيقى لتفعيل الإنشاء.',style:TextStyle(color:_gold)),
            if(note.isNotEmpty) Padding(padding:const EdgeInsets.only(top:8),child:Text(note)),
          ])),
          actions:[
            TextButton(onPressed:()=>choose('close'),child:const Text('إغلاق')),
            FilledButton.icon(onPressed:items.length>=2 && audioFile!=null?()=>choose('start'):null,
              icon:const Icon(Icons.auto_awesome),label:const Text('إنشاء المونتاج')),
          ],
        );
      });
      if(!mounted || action==null || action=='close')return;
      if(action=='start'){await applyTimeline(autoCut:true);return;}
      if(action=='batch' || action=='append') {await pickAutoCutClips(append:action=='append');}
      else if(action=='audio'){await pickTimelineFile(true);}
      else if(action=='artist-library'){await openArtistLibrary();}
      else if(action.startsWith('music:')){await chooseMusic(action.substring(6));}
      else {
        final parts=action.split(':');
        final i=int.tryParse(parts.last);
        if(i!=null && i>=0 && i<items.length){
          if(parts.first=='remove' && items.length>1) {items.removeAt(i);}
          else {
            final j=parts.first=='up'?i-1:i+1;
            if(j>=0 && j<items.length){final clip=items[i];items[i]=items[j];items[j]=clip;}
          }
          setState(()=>setAutoCutItems(items));
        }
      }
    }
  }
  Future<void> applyTimeline({bool autoCut = false}) async {
    if(!autoCut && extraClips.isNotEmpty){await openAutoCut();return;}
    final source = timelineBase ?? data;
    if (busy || source == null || !canVideo || !kIsWeb || !video || (autoCut && (secondClip==null || audioFile==null))) return;
    setState(() { busy = true; consent = false; progress = 0; note = autoCut?'AutoCut • جارٍ تحليل إيقاع الموسيقى…':'جارٍ حفظ الانتقالات والصوت داخل الفيديو…'; });
    try {
      await stopMusicPreview();
      final rendered = await prepareReelTimeline(source,secondClip,(p) {
        if (mounted) setState(() => progress = p.clamp(0,1).toDouble());
      },transition:transition,seconds:transitionSeconds,sound:transitionSound,music:audioFile,musicVolume:musicVolume,autoCut:autoCut,textStyle:videoTextOptions,extras:extraClips.map((c)=>c.bytes).toList(),musicStart:musicStart);
      validateReelVideoBytes(rendered);
      if (mounted) setState(() {
        timelineBase = source; data = rendered; timelineDirty = false;
        note = autoCut?'تم إنشاء مونتاج AutoCut. شاهد المعاينة.':'تم حفظ تعديلات الفيديو. شاهد المعاينة.';
      });
    } catch(e) { if (mounted) setState(() => note = '${_error(e)} • الفيديو السابق محفوظ.'); }
    finally { if (mounted) setState(() { busy = false; progress = null; }); }
  }
  img.Image? photoSource;
  VipPhotoEdits photoEdits = const VipPhotoEdits();
  double? progress;
  @override void dispose() { musicFinished?.cancel(); musicPreview?.dispose(); caption.dispose(); videoText.dispose(); super.dispose(); }
  bool get canVideo => _videoEnabled && widget.admin;
  Future<void> applyVideoEffect() async {
    final source = originalVideo;
    if (source == null || busy || !canVideo || !kIsWeb || !video || timelineBase != null || timelineDirty) return;
    final effect = selectedEffect, strength = effectStrength;
    setState(() { busy = true; progress = 0; note = 'VIP Video Effects • جارٍ تطبيق التأثير…'; consent = false; });
    try {
      final rendered = await prepareReelVideo(source, (p) {
        if (mounted) setState(() => progress = p.clamp(0,1).toDouble());
      }, effect:effect, strength:strength);
      validateReelVideoBytes(rendered);
      if (mounted) setState(() {
        data = rendered; appliedEffect = effect; appliedStrength = strength;
        note = 'تم حفظ التأثير داخل الفيديو مع الصوت. شاهد المعاينة.';
      });
    } catch (e) {
      if (mounted) setState(() => note = '${_error(e)} • الفيديو السابق محفوظ، يمكنك العودة للأصل.');
    } finally {
      if (mounted) setState(() { busy = false; progress = null; });
    }
  }
  void restoreVideo() {
    if (busy || originalVideo == null || timelineBase != null || timelineDirty) return;
    setState(() { data = originalVideo; appliedEffect = 'none'; consent = false; note = 'تم استرجاع الفيديو الأصلي.'; });
  }
  Future<void> editPhoto() async {
    final source = photoSource;
    if (source == null || busy || video) return;
    setState(() { busy = true; note = ''; });
    try {
      final edited = await Navigator.of(context).push<VipPhotoEditResult>(MaterialPageRoute(
        builder: (_) => VipPhotoEditor(source:source, initial:photoEdits)));
      if (mounted && edited != null) setState(() {
        data = edited.bytes; photoEdits = edited.edits; consent = false; note = '';
      });
    } catch (e) { if (mounted) setState(() => note = _error(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> pick(bool isVideo, {bool fromGallery = false}) async {
    if (busy || (isVideo && !canVideo)) return;
    setState(() { busy = true; note = ''; progress = null; });
    try {
      await stopMusicPreview();
      final picker = ImagePicker();
      // Both iPhone gallery MOV and MP4 are accepted for local preparation.
      final file = isVideo
        ? (kIsWeb && !fromGallery
          ? await files.openFile(acceptedTypeGroups: const [
              files.XTypeGroup(label: 'MOV / MP4', extensions: ['mp4','mov'], mimeTypes: ['video/mp4','video/quicktime']),
            ])
          : await picker.pickVideo(source: ImageSource.gallery))
        : await picker.pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 1200, imageQuality: 80);
      if (!mounted) return;
      if (file == null) {
        setState(() => note = 'لم يتم اختيار ملف.');
        return;
      }
      // Once a new file is chosen, never accidentally submit a previous attachment.
      setState(() { resetTimelineFields(); data = null; video = false; consent = false; videoFileName = null; originalVideo = null; manualUndo=null; selectedEffect = 'gold'; appliedEffect = 'none'; effectStrength = .7; appliedStrength = .7; photoSource = null; photoEdits = const VipPhotoEdits(); note = 'جارٍ قراءة الملف…'; });
      final size = await file.length().timeout(const Duration(seconds: 30));
      if (isVideo) {
        if (kIsWeb) {
          if (size < 1 || size > 50 * 1024 * 1024) {
            throw StateError('اختر فيديو MOV أو MP4 لا يتجاوز 50 MB.');
          }
        } else {
          validateReelVideoSize(size);
        }
      } else if (size < 1 || size > 8*1024*1024) {
        throw StateError('اختر صورة أصغر.');
      }
      final bytes = await file.readAsBytes().timeout(const Duration(seconds: 30));
      if (isVideo) {
        if (!mounted) return;
        setState(() { note = 'VIP Video Converter • جارٍ تجهيز الفيديو…'; progress = 0; });
        final prepared = await prepareReelVideo(bytes, (p) {
          if (mounted) setState(() => progress = p.clamp(0, 1).toDouble());
        });
        validateReelVideoBytes(prepared);
        if (mounted) setState(() {
          data = prepared; originalVideo = prepared; video = true; consent = false;
          videoFileName = file.name.replaceFirst(RegExp(r'\.[^.]+$'), '') + '.mp4';
          note = 'تم تجهيز الفيديو. شاهد المعاينة ثم وافق على الإرسال للمراجعة.';
        });
      } else {
        final source = prepareVipPhoto(bytes);
        if (!mounted) return;
        final edited = await Navigator.of(context).push<VipPhotoEditResult>(MaterialPageRoute(
          builder: (_) => VipPhotoEditor(source:source)));
        if (!mounted) return;
        if (edited == null) {
          setState(() => note = 'تم إلغاء اختيار الصورة.');
        } else {
          setState(() {
            photoSource = source; photoEdits = edited.edits;
            data = edited.bytes; video = false; consent = false; note = '';
          });
        }
      }
    } on TimeoutException {
      if (mounted) setState(() => note = 'انتهت مهلة قراءة أو تحويل الفيديو. اختر مقطعاً أقصر وحاول مجدداً.');
    } catch (e) { if (mounted) setState(() => note = _error(e)); }
    finally { if (mounted) setState(() { busy = false; progress = null; }); }
  }
  Future<void> submit() async {
    final bytes = data;
    if (busy || bytes == null || !consent || (video && (!canVideo || timelineDirty))) return;
    if (FirebaseAuth.instance.currentUser?.uid != widget.user.uid) return;
    setState(() { busy = true; progress = null; note = ''; });
    await stopMusicPreview();
    final ref = _reels.doc();
    bool created = false;
    try {
      await ref.set({
        'owner':widget.user.uid, 'kind':video ? 'video' : 'photo', 'caption':caption.text.trim(),
        'photo': video ? '' : base64Encode(bytes), 'status':video ? 'uploading' : 'pending',
        'createdAt':FieldValue.serverTimestamp(), 'updatedAt':FieldValue.serverTimestamp(),
      });
      created = true;
      if (video) {
        await _videoRequest('PUT',ref.id,bytes);
        await ref.update({'status':'pending','updatedAt':FieldValue.serverTimestamp()});
      }
      if (mounted) { final messenger=ScaffoldMessenger.of(context); Navigator.pop(context); messenger.showSnackBar(
        const SnackBar(content: Text('وصل المنشور للإدارة • بانتظار الموافقة.'))); }
    } catch (e) {
      if (video && created) {
        try { await _videoRequest('DELETE',ref.id); } catch (_) {}
        try { await ref.update({'status':'removed','photo':'','caption':'','updatedAt':FieldValue.serverTimestamp()}); } catch (_) {}
      }
      if (mounted) setState(() => note = _error(e));
    } finally { if (mounted) setState(() { busy = false; progress = null; }); }
  }
  @override Widget build(BuildContext context) => PopScope(canPop: !busy, child: Scaffold(
    appBar: AppBar(title: const Text('إضافة منشور')),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: ListView(
      padding: const EdgeInsets.all(14), children: [
        _frame(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (data == null) const SizedBox(height: 160, child: Center(child: Icon(Icons.add_photo_alternate_outlined,size:64,color:_gold)))
          else if (video) SizedBox(height: 260,child:_ReelVideo(key: ObjectKey(data),bytes:data!,active:!busy && previewTrack==null))
          else SizedBox(height: 260,child:Image.memory(data!,fit:BoxFit.contain)),
          if (!video && data != null && photoSource != null)
            OutlinedButton.icon(onPressed:busy?null:editPhoto, icon:const Icon(Icons.auto_fix_high),
              label:const Text('تعديل الفلاتر')),
          const SizedBox(height: 12),
          Wrap(alignment:WrapAlignment.center,spacing:8,children:[
            FilledButton.icon(onPressed:busy?null:()=>pick(false),icon:const Icon(Icons.image_outlined),label:const Text('صورة')),
            if (widget.admin) OutlinedButton.icon(onPressed:busy||!canVideo?null:()=>pick(true),icon:const Icon(Icons.video_library_outlined),label:const Text(kIsWeb ? 'فيديو MOV / MP4' : 'فيديو MP4')),
          ]),
          if (canVideo && kIsWeb) TextButton.icon(
            onPressed:busy?null:()=>pick(true, fromGallery:true),
            icon:const Icon(Icons.video_collection_outlined),label:const Text('اختيار من معرض الفيديو')),
          if(canVideo && kIsWeb) ...[
            const SizedBox(height:8),
            OutlinedButton.icon(onPressed:busy?null:openVideoEditor,icon:const Icon(Icons.movie_filter),
              label:const Text('Video Editor • محرّر الفيديو')),
            OutlinedButton.icon(onPressed:busy?null:openManualEditor,icon:const Icon(Icons.content_cut),
              label:const Text('قصّ وتدوير مباشر • سرعة وستيكرات')),
            if(manualUndo!=null) TextButton.icon(onPressed:busy||timelineDirty?null:undoManualEditor,icon:const Icon(Icons.undo),label:const Text('استرجاع الفيديو قبل التعديل اليدوي')),
            FilledButton.icon(onPressed:busy?null:openAutoCut,icon:const Icon(Icons.auto_awesome),
              label:const Text('AutoCut • اختيار صور وفيديوهات')),
            OutlinedButton.icon(onPressed:busy?null:openArtistLibrary,icon:const Icon(Icons.library_music_outlined),
              label:const Text('VIP Music Library • أغاني الفنانين')),
            if(autoCutItems.length>1) Text('${autoCutItems.length} مقاطع في القائمة',textAlign:TextAlign.center,style:const TextStyle(color:_gold)),
          ],
          if (video && data != null) ...[
            const SizedBox(height:8),
            Text('تم اختيار: ${videoFileName ?? 'MP4'} • ${(data!.length / 1024).toStringAsFixed(0)} KB',
              textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_gold)),
            const Text('أكد ملكية الملف أدناه لإرساله للمراجعة.',textAlign:TextAlign.center),
          ],
          if (canVideo && kIsWeb && video && data != null && originalVideo != null && timelineBase == null && !timelineDirty) ...[
            const SizedBox(height: 10),
            const Text('VIP Video 3D Effects', textAlign:TextAlign.center,
              style:TextStyle(color:_gold,fontSize:17,fontWeight:FontWeight.bold)),
            const SizedBox(height:6),
            Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
              for(final effect in videoEffects.entries)
                ChoiceChip(label:Text(effect.value),selected:selectedEffect==effect.key,
                  onSelected:busy?null:(_) => setState(()=>selectedEffect=effect.key)),
            ]),
            Row(children:[
              const Text('قوة التأثير'),
              Expanded(child:Slider(value:effectStrength,min:.1,max:1,
                onChanged:busy?null:(v)=>setState(()=>effectStrength=v))),
              Text('${(effectStrength*100).round()}%'),
            ]),
            if (appliedEffect != 'none') Text('التأثير المحفوظ: ${videoEffects[appliedEffect]}',
              textAlign:TextAlign.center,style:const TextStyle(color:_gold)),
            Wrap(alignment:WrapAlignment.center,spacing:8,children:[
              FilledButton.icon(onPressed:busy||(appliedEffect==selectedEffect && appliedStrength==effectStrength)?null:applyVideoEffect,
                icon:const Icon(Icons.auto_awesome),label:const Text('تطبيق التأثير')),
              OutlinedButton.icon(onPressed:busy||appliedEffect=='none'?null:restoreVideo,
                icon:const Icon(Icons.restore),label:const Text('إزالة التأثير')),
            ]),
            const Text('مؤثرات متحركة داخل الفيديو حتى دقيقة • لا تتبع الوجه • تعتمد على دعم ترميز المتصفح.',
              textAlign:TextAlign.center,style:TextStyle(color:_gold,fontSize:12)),
          ],
          if (canVideo && kIsWeb && video && data != null) ...[
            const Divider(color:_gold),
            Text('VIP Video Editor',key:videoEditorKey,textAlign:TextAlign.center,
              style:const TextStyle(color:_gold,fontSize:19,fontWeight:FontWeight.bold)),
            const SizedBox(height:6),
            OutlinedButton.icon(onPressed:busy?null:openManualEditor,icon:const Icon(Icons.content_cut),label:const Text('فتح محرّر القص والتدوير والسرعة')),
            const Text('Text Style • أنواع الخطوط',textAlign:TextAlign.center,
              style:TextStyle(color:_gold,fontSize:17,fontWeight:FontWeight.bold)),
              Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
                for(final item in textPresets.entries) ChoiceChip(label:Text(item.value),selected:textPreset==item.key,
                  onSelected:busy?null:(_)=>changeTextStyle(()=>textPreset=item.key)),
              ]),
            TextField(controller:videoText,maxLength:120,maxLines:2,enabled:!busy,
              onChanged:(_)=>changeTimeline((){}),decoration:const InputDecoration(labelText:'نص على الفيديو',hintText:'اكتب بالعربية أو بالإنجليزية')),
            ...[
              Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:16),
                color:const Color(0xff22141d),
                child:Text(videoText.text.trim().isEmpty?'VIP • مرحباً':videoText.text,maxLines:4,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,
                  style:TextStyle(fontSize:18+textSize*100,fontWeight:FontWeight.bold,
                    color:textPreset=='gold'?_gold:textColors[textColor],fontFamily:textFont=='mono'?'monospace':textFont=='serif'?'serif':null,
                    backgroundColor:textPreset=='box'?Colors.black87:null,
                    shadows:[Shadow(color:textPreset=='neon'?textColors[textColor]!:Colors.black,
                      blurRadius:textPreset=='neon'?16:5,offset:const Offset(0,2))]))),
              const SizedBox(height:4),
              Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
                for(final item in textFonts.entries) ChoiceChip(label:Text(item.value),selected:textFont==item.key,
                  onSelected:busy?null:(_)=>changeTextStyle(()=>textFont=item.key)),
              ]),
              Wrap(alignment:WrapAlignment.center,spacing:4,children:[
                for(final item in textColors.entries) IconButton(
                  tooltip:'لون النص',onPressed:busy?null:()=>changeTextStyle(()=>textColor=item.key),
                  icon:Container(width:26,height:26,decoration:BoxDecoration(color:item.value,shape:BoxShape.circle,
                    border:Border.all(color:textColor==item.key?_gold:Colors.white54,width:textColor==item.key?3:1)),
                    child:textColor==item.key?Icon(Icons.check,size:18,color:item.key=='#101010'?Colors.white:Colors.black):null)),
              ]),
              Row(children:[
                const Text('حجم النص'),
                Expanded(child:Slider(value:textSize,min:.045,max:.12,onChanged:busy?null:(v)=>changeTextStyle(()=>textSize=v))),
              ]),
              Wrap(alignment:WrapAlignment.center,spacing:6,children:[
                for(final item in textPositions.entries) ChoiceChip(label:Text(item.value),selected:textPosition==item.key,
                  onSelected:busy?null:(_)=>changeTextStyle(()=>textPosition=item.key)),
              ]),
              Wrap(alignment:WrapAlignment.center,spacing:6,children:[
                for(final item in textAnimations.entries) ChoiceChip(label:Text(item.value),selected:textAnimation==item.key,
                  onSelected:busy?null:(_)=>changeTextStyle(()=>textAnimation=item.key)),
              ]),
              const Text('النص يُحفظ داخل الفيديو عند تطبيق التعديل. شكل الخط النهائي يعتمد على المتصفح.',
                textAlign:TextAlign.center,style:TextStyle(color:_gold,fontSize:12)),
            ],
            const Divider(color:_gold),
            const Text('VIP Video Editor • Transitions',textAlign:TextAlign.center,
              style:TextStyle(color:_gold,fontSize:17,fontWeight:FontWeight.bold)),
            const SizedBox(height:6),
            Text(secondClip == null ? 'انتقال في بداية المقطع' : 'انتقال بين ${autoCutItems.length} مقاطع',textAlign:TextAlign.center),
            if(extraClips.isEmpty) Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:4,children:[
              OutlinedButton.icon(onPressed:busy?null:()=>pickTimelineFile(false),
                icon:const Icon(Icons.add_to_photos_outlined),label:Text(secondClip==null?'إضافة مقطع ثانٍ':'تغيير المقطع الثاني')),
              if (secondClip!=null) IconButton(onPressed:busy?null:()=>changeTimeline(() { secondClip=null; secondName=null; }),
                tooltip:'إزالة المقطع الثاني',icon:const Icon(Icons.close)),
            ]),
            if(secondName!=null && extraClips.isEmpty) Text(secondName!,maxLines:1,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center),
            Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
              for(final item in transitions.entries) ChoiceChip(label:Text(item.value),selected:transition==item.key,
                onSelected:busy?null:(_)=>changeTimeline(()=>transition=item.key)),
            ]),
            if(transition!='none') Row(children:[
              const Text('مدة الانتقال'),
              Expanded(child:Slider(value:transitionSeconds,min:.3,max:1.5,divisions:12,
                onChanged:busy?null:(v)=>changeTimeline(()=>transitionSeconds=v))),
              Text('${transitionSeconds.toStringAsFixed(1)} ث'),
            ]),
            const Divider(color:_gold),
            const Text('Audio Sounds',textAlign:TextAlign.center,
              style:TextStyle(color:_gold,fontSize:17,fontWeight:FontWeight.bold)),
            Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
              for(final item in transitionSounds.entries) ChoiceChip(label:Text(item.value),selected:transitionSound==item.key,
                onSelected:busy?null:(_)=>changeTimeline(()=>transitionSound=item.key)),
            ]),
            Wrap(alignment:WrapAlignment.center,spacing:8,children:[
              OutlinedButton.icon(onPressed:busy?null:()=>pickTimelineFile(true),
                icon:const Icon(Icons.library_music_outlined),label:Text(audioFile==null?'إضافة ملف صوت':'تغيير الملف الصوتي')),
              if(audioFile!=null) IconButton(onPressed:busy?null:()=>changeTimeline(() { audioFile=null; audioName=null; musicStart=0; }),
                tooltip:'إزالة الملف الصوتي',icon:const Icon(Icons.close)),
            ]),
            const SizedBox(height:8),
            OutlinedButton.icon(onPressed:busy?null:openArtistLibrary,icon:const Icon(Icons.music_note),
              label:const Text('VIP Music Library • أغاني الفنانين')),
            const Text('مكتبة موسيقى VIP',textAlign:TextAlign.center,style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),
            for(final track in musicCatalog.entries) ListTile(
              contentPadding:EdgeInsets.zero,
              dense:true,
              leading:IconButton(tooltip:previewTrack==track.key?'إيقاف المعاينة':'معاينة الموسيقى',
                onPressed:busy?null:()=>previewMusic(track.key),
                icon:Icon(previewTrack==track.key?Icons.stop_circle_outlined:Icons.play_circle_outline,color:_gold)),
              title:Text(track.value,maxLines:1,overflow:TextOverflow.ellipsis),
              subtitle:const Text('موسيقى أصلية • 8 ثوانٍ'),
              trailing:OutlinedButton(onPressed:busy?null:()=>chooseMusic(track.key),
                child:Text(audioName==track.value?'مختار':'اختيار')),
            ),
            if(audioName!=null) ...[
              Text(audioName!,textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis),
              if(musicStart>0) Text('بداية الصوت: ${musicStart.toStringAsFixed(1)} ث',textAlign:TextAlign.center),
              Row(children:[
                const Text('مستوى الصوت'),
                Expanded(child:Slider(value:musicVolume,min:0,max:1,
                  onChanged:busy?null:(v)=>changeTimeline(()=>musicVolume=v))),
                Text('${(musicVolume*100).round()}%'),
              ]),
            ],
            Wrap(alignment:WrapAlignment.center,spacing:8,children:[
              FilledButton.icon(onPressed:busy||(!timelineDirty && timelineBase!=null)?null:()=>applyTimeline(),
                icon:const Icon(Icons.movie_filter),label:Text(extraClips.isNotEmpty?'حفظ مونتاج AutoCut':'حفظ تعديل الفيديو')),
              OutlinedButton.icon(onPressed:busy||(!timelineDirty&&timelineBase==null)?null:restoreTimeline,
                icon:const Icon(Icons.restore),label:const Text('إلغاء التعديل')),
            ]),
            const SizedBox(height:6),
            FilledButton.icon(onPressed:busy?null:openAutoCut,
              icon:const Icon(Icons.auto_awesome),label:const Text('AutoCut • مونتاج تلقائي')),
            const Text('AutoCut: اختر 2–5 صور أو فيديوهات وموسيقى لإنشاء مونتاج حتى 8 ثوانٍ مع انتقالات قريبة من الإيقاع.',
              textAlign:TextAlign.center,style:TextStyle(color:_gold,fontSize:12)),
            if(timelineDirty) const Text('طبّق التعديلات أو ألغها قبل الإرسال.',textAlign:TextAlign.center,style:TextStyle(color:_gold)),
            const Text('المونتاج العادي: مقطع أو مقطعان حتى دقيقة • AutoCut: 2–5 مقاطع حتى 8 ثوانٍ.',
              textAlign:TextAlign.center,style:TextStyle(color:_gold,fontSize:12)),
          ],
          if (canVideo && kIsWeb) const Text('VIP Video Converter • تحويل تلقائي إلى MP4 على جهازك. اختر MOV أو MP4 حتى 50 MB؛ الناتج حتى 6 MB.',
            style:TextStyle(color:_gold),textAlign:TextAlign.center),
          if (canVideo) const Text('تجربة خاصة للإدارة • MP4 مع الصوت حتى 6 MB • لا يظهر للأعضاء.',
            style:TextStyle(color:_gold),textAlign:TextAlign.center),
          if (!canVideo) const Text('الفيديو قيد التجربة الخاصة بالإدارة حالياً؛ يمكنك نشر الصور.',
            style:TextStyle(color:_gold),textAlign:TextAlign.center),
          const SizedBox(height:12),
          TextField(controller:caption,maxLength:300,maxLines:3,enabled:!busy,decoration:const InputDecoration(labelText:'وصف المنشور')),
          CheckboxListTile(value:consent,onChanged:busy?null:(v)=>setState(()=>consent=v??false),
            title:const Text('أملك الحق في مشاركة الصورة أو الفيديو وأي صوت مرفق، وأوافق على عرضه للأعضاء بعد مراجعة الإدارة.')),
          if (busy) LinearProgressIndicator(value:progress),
          if (busy && progress != null) Text('${(progress! * 100).round()}%', textAlign:TextAlign.center),
          if (note.isNotEmpty) Text(note,style:const TextStyle(color:_gold),textAlign:TextAlign.center),
          FilledButton(onPressed:busy||data==null||!consent||(video&&(!canVideo||timelineDirty))?null:submit,child:const Text('إرسال للمراجعة')),
        ]))
      ])))))
  );
}

class _ReelVideo extends StatefulWidget {
  final Uint8List bytes;
  final bool active;
  const _ReelVideo({super.key, required this.bytes, this.active=true});
  @override State<_ReelVideo> createState()=>_ReelVideoState();
}
class _ReelVideoState extends State<_ReelVideo> {
  ReelVideoSource? source;
  bool failed=false, busy=false;
  @override void initState(){super.initState();open();}
  Future<void> open() async {
    ReelVideoSource? next;
    try {
      next=await createReelVideoSource(widget.bytes);
      await next.controller.initialize().timeout(const Duration(seconds: 15));
      if (!mounted) { await next.close(); return; }
      setState(()=>source=next);
    } catch (_) {
      if(mounted)setState(()=>failed=true);
      try { await next?.close(); } catch (_) {}
    }
  }
  @override void didUpdateWidget(covariant _ReelVideo old){super.didUpdateWidget(old);if(!widget.active)source?.controller.pause();}
  @override void dispose(){source?.close();super.dispose();}
  @override Widget build(BuildContext context){
    final p=source?.controller;
    if(failed)return const Center(child:Text('تعذرت معاينة هذا الفيديو. جرّب MP4 بترميز H.264.',textAlign:TextAlign.center));
    if(p==null)return const Center(child:CircularProgressIndicator());
    return Stack(alignment:Alignment.center,children:[
      Center(child:AspectRatio(aspectRatio:p.value.aspectRatio,child:VideoPlayer(p))),
      Positioned(bottom:4,child:IconButton.filled(tooltip:p.value.isPlaying?'إيقاف':'تشغيل',
        onPressed:!widget.active||busy?null:()async {
          setState(()=>busy=true);
          try { if(p.value.isPlaying){await p.pause();}else{if(p.value.position>=p.value.duration)await p.seekTo(Duration.zero); await p.play();} }
          catch(_){if(mounted)setState(()=>failed=true);}
          finally{if(mounted)setState(()=>busy=false);}
        },icon:Icon(p.value.isPlaying?Icons.pause:Icons.play_arrow))),
    ]);
  }
}

class _ReelCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String,dynamic>> doc;
  final User user;
  final bool admin,muted,active,reviewing;
  const _ReelCard({super.key,required this.doc,required this.user,required this.admin,required this.muted,required this.active,required this.reviewing});
  @override State<_ReelCard> createState()=>_ReelCardState();
}
class _ReelCardState extends State<_ReelCard> {
  bool busy=false, mediaReady=false;
  late final Future<DocumentSnapshot<Map<String,dynamic>>> authorProfile;
  Uint8List? media;
  Object? mediaError;
  int? likes;
  String get owner=>widget.doc.data()['owner'] as String;
  String get status=>widget.doc.data()['status'] as String;
  bool get mine=>owner==widget.user.uid;
  bool get approved=>status=='approved';
  bool get isVideo=>widget.doc.data()['kind']=='video';
  DocumentReference<Map<String,dynamic>> get likeRef=>widget.doc.reference.collection('likes').doc(widget.user.uid);
  @override void initState(){super.initState();authorProfile=_db.collection('chatProfiles').doc(owner).get();loadMedia();countLikes();}
  @override void didUpdateWidget(covariant _ReelCard old){super.didUpdateWidget(old);
    if(widget.active&&!old.active){if(media==null)loadMedia();countLikes();}
  }
  Future<void> loadMedia() async {
    if(!widget.active&&isVideo)return;
    try{
      final bytes=isVideo ? (_videoEnabled && widget.admin ? await _videoRequest('GET',widget.doc.id) : null)
        : base64Decode(widget.doc.data()['photo'] as String);
      if(bytes==null || bytes.isEmpty)throw StateError('الملف غير متاح.');
      if(!isVideo && img.decodeImage(bytes)==null)throw StateError('الصورة غير صالحة.');
      if(mounted)setState((){media=bytes;mediaReady=true;mediaError=null;});
    }catch(e){if(mounted)setState(()=>mediaError=e);}
  }
  Future<void> countLikes() async {
    if(!approved||!widget.active)return;
    try { final count=await widget.doc.reference.collection('likes').count().get(); if(mounted)setState(()=>likes=count.count); }catch(_){}
  }
  Future<void> run(Future<void> Function() action) async {
    if(busy)return;
    setState(()=>busy=true);
    try{await action();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_error(e))));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<bool> confirm(String title)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),
    actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),
      FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد'))]))??false;
  Future<void> moderate(String value)async {
    if (isVideo && value=='approved') return; // Keep real test videos pending throughout the admin-only pilot.
    if(!await confirm(value=='approved'?'اعتماد المنشور؟':value=='rejected'?'رفض المنشور؟':'حذف المنشور من العرض؟'))return;
    await run(()async {
      await widget.doc.reference.update({'status':value,'updatedAt':FieldValue.serverTimestamp(),
        if(value=='removed') 'photo':'',if(value=='removed') 'caption':''});
      if(value=='removed'&&isVideo&&_videoEnabled){try{await _videoRequest('DELETE',widget.doc.id);}catch(_){}}
    });
  }
  Future<void> edit()async{
    var value=widget.doc.data()['caption'] as String;
    final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('تعديل الوصف • يعود للمراجعة'),
      content:TextFormField(initialValue:value,maxLength:300,maxLines:3,onChanged:(v)=>value=v),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(c,value.trim()),child:const Text('إرسال'))]));
    if(result!=null)await run(()=>widget.doc.reference.update({'caption':result,'status':'pending','updatedAt':FieldValue.serverTimestamp()}));
  }
  Future<void> report()async{
    var reason='محتوى مخالف';
    final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('إبلاغ الإدارة'),
      content:TextFormField(initialValue:reason,maxLength:200,onChanged:(v)=>reason=v),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(c,reason.trim()),child:const Text('إرسال'))]));
    if(result==null||result.isEmpty)return;
    await run(()async{
      await _db.collection(_reports).doc(widget.doc.id+'_'+widget.user.uid).set({
        'postId':widget.doc.id,'reporter':widget.user.uid,'reason':result,'createdAt':FieldValue.serverTimestamp()});
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم إرسال البلاغ للإدارة.')));
    });
  }
  @override Widget build(BuildContext context){
    final data=widget.doc.data();
    return Padding(padding:const EdgeInsets.fromLTRB(10,5,10,10),child:_frame(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        Expanded(child:FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(
          future:authorProfile,builder:(c,s)=>Text(s.data?.data()?['name'] as String? ?? 'عضو مشاهير العرب',
            maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_gold,fontWeight:FontWeight.bold)))),
        if(approved&&!mine) StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
          stream:_follow(widget.user.uid,owner).snapshots(),builder:(c,s){
            final follows=s.data?.exists==true;
            return TextButton(onPressed:busy||widget.muted||!s.hasData?null:()=>run(()async{
              final ref=_follow(widget.user.uid,owner);
              if(follows){await ref.delete();}else{await ref.set({'target':owner,'createdAt':FieldValue.serverTimestamp()});}
            }),child:Text(follows?'متابَع':'متابعة +'));
          }),
        if(mine||widget.admin) PopupMenuButton<String>(onSelected:(v){if(v=='edit'){edit();}else{moderate('removed');}},
          itemBuilder:(_)=>[if(mine&&status!='uploading'&&!widget.muted)const PopupMenuItem(value:'edit',child:Text('تعديل الوصف')),
            const PopupMenuItem(value:'remove',child:Text('حذف المنشور'))]),
      ]),
      if(!approved) Text({'pending':'بانتظار الموافقة','rejected':'مرفوض','uploading':'رفع غير مكتمل'}[status]??status,
        style:const TextStyle(color:_gold),textAlign:TextAlign.center),
      Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(12),child:ColoredBox(color:Colors.black,child:
        mediaError!=null?Center(child:Text(_error(mediaError!),textAlign:TextAlign.center)):
        media==null?const Center(child:CircularProgressIndicator()):
        isVideo?_ReelVideo(key:ObjectKey(media),bytes:media!,active:widget.active):
        Image.memory(media!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Center(child:Text('صورة غير صالحة')))))),
      if((data['caption'] as String).isNotEmpty) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(data['caption'] as String,maxLines:3,overflow:TextOverflow.ellipsis)),
      if(approved) Wrap(alignment:WrapAlignment.spaceAround,children:[
        StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:likeRef.snapshots(),builder:(c,s){
          final liked=s.data?.exists==true;
          return TextButton.icon(onPressed:busy||widget.muted||!s.hasData?null:()=>run(()async{
            if(liked){await likeRef.delete();}else{await likeRef.set({'createdAt':FieldValue.serverTimestamp()});}
            await countLikes();
          }),icon:Icon(liked?Icons.favorite:Icons.favorite_border,color:liked?Colors.pinkAccent:_gold),
            label:Text(likes?.toString()??'إعجاب'));
        }),
        TextButton.icon(onPressed:()=>showModalBottomSheet(context:context,isScrollControlled:true,builder:(_)=>_Comments(doc:widget.doc,user:widget.user,admin:widget.admin,muted:widget.muted)),
          icon:const Icon(Icons.chat_bubble_outline),label:const Text('تعليقات')),
        if(!mine)IconButton(tooltip:'إبلاغ',onPressed:busy?null:report,icon:const Icon(Icons.flag_outlined)),
      ]),
      if(widget.admin&&widget.reviewing) Wrap(alignment:WrapAlignment.spaceAround,children:[
        if (!isVideo) FilledButton.icon(onPressed:busy||!mediaReady?null:()=>moderate('approved'),icon:const Icon(Icons.check),label:const Text('اعتماد')),
        if (isVideo) const Text('فيديو تجريبي خاص • لا يُنشر للأعضاء',style:TextStyle(color:_gold)),
        OutlinedButton.icon(onPressed:busy?null:()=>moderate('rejected'),icon:const Icon(Icons.close),label:const Text('رفض')),
      ]),
      const Center(child:Icon(Icons.keyboard_arrow_up,color:Colors.white54,size:20)),
    ])));
  }
}

class _Comments extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String,dynamic>> doc;
  final User user;
  final bool admin,muted;
  const _Comments({required this.doc,required this.user,required this.admin,required this.muted});
  @override State<_Comments> createState()=>_CommentsState();
}
class _CommentsState extends State<_Comments> {
  final text=TextEditingController();
  bool busy=false;
  String note='';
  CollectionReference<Map<String,dynamic>> get comments=>widget.doc.reference.collection('comments');
  @override void dispose(){text.dispose();super.dispose();}
  Future<void> run(Future<void> Function() action)async{
    if(busy)return;
    setState((){busy=true;note='';});
    try{await action();}catch(e){if(mounted)setState(()=>note=_error(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>SafeArea(child:Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(context).bottom),
    child:SizedBox(height:MediaQuery.sizeOf(context).height*.55,child:Column(children:[
      const Padding(padding:EdgeInsets.all(10),child:Text('التعليقات',style:TextStyle(fontSize:20,color:_gold))),
      Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:comments.orderBy('createdAt',descending:true).limit(50).snapshots(),builder:(c,s){
        if(s.hasError)return const Center(child:Text('التعليقات غير متاحة.'));
        if(!s.hasData)return const Center(child:CircularProgressIndicator());
        if(s.data!.docs.isEmpty)return const Center(child:Text('لا توجد تعليقات بعد.'));
        return ListView(children:[for(final d in s.data!.docs)ListTile(
          title:Text(d.data()['text'] as String),
          subtitle:FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future:_db.collection('chatProfiles').doc(d.data()['owner'] as String).get(),
            builder:(c,p)=>Text(p.data?.data()?['name'] as String? ?? 'عضو')),
          trailing:d.data()['owner']==widget.user.uid||widget.admin?IconButton(tooltip:'حذف التعليق',onPressed:busy?null:()=>run(()=>d.reference.delete()),icon:const Icon(Icons.delete_outline)):null)
        ]);
      })),
      if(note.isNotEmpty)Text(note,style:const TextStyle(color:_gold)),
      if(!widget.muted)Padding(padding:const EdgeInsets.all(8),child:Row(children:[
        Expanded(child:TextField(controller:text,maxLength:300,decoration:const InputDecoration(hintText:'اكتب تعليقاً'))),
        IconButton(onPressed:busy?null:()=>run(()async{
          final value=text.text.trim();if(value.isEmpty||value.length>300)return;
          await comments.add({'owner':widget.user.uid,'text':value,'createdAt':FieldValue.serverTimestamp()});text.clear();
        }),icon:const Icon(Icons.send),tooltip:'إرسال'),
      ])),
    ]))));
}

class _ReportList extends StatelessWidget {
  final User user;
  const _ReportList({required this.user});
  @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream:_db.collection(_reports).limit(50).snapshots(),builder:(c,s){
      if(s.hasError)return const Center(child:Text('البلاغات غير متاحة.'));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.docs.isEmpty)return const Center(child:Text('لا توجد بلاغات.'));
      return ListView(padding:const EdgeInsets.all(10),children:[for(final d in s.data!.docs)
        Padding(padding:const EdgeInsets.only(bottom:8),child:_frame(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(d.data()['reason'] as String,style:const TextStyle(color:_gold)),
          FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future:_reels.doc(d.data()['postId'] as String).get(),builder:(c,p){
            final post=p.data?.data();
            return Column(children:[
              if(post!=null&&post['kind']=='photo'&&(post['photo'] as String).isNotEmpty) SizedBox(height:120,child:Image.memory(base64Decode(post['photo'] as String),fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('صورة غير صالحة'))),
              Text(post?['caption'] as String? ?? 'المنشور غير متاح'),
              if(post!=null&&post['status']!='removed') TextButton(onPressed:()async{
                final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('حذف المنشور المبلّغ عنه؟'),actions:[
                  TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد'))]));
                if(ok!=true)return;
                try{
                  final ref=_reels.doc(d.data()['postId'] as String);
                  final batch=_db.batch();batch.update(ref,{'status':'removed','caption':'','photo':'','updatedAt':FieldValue.serverTimestamp()});batch.delete(d.reference);await batch.commit();
                  if(_videoEnabled&&post['kind']=='video'){try{await _videoRequest('DELETE',ref.id);}catch(_){}}
                }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_error(e))));}
              },child:const Text('إزالة المنشور')),
            ]);
          }),
          TextButton(onPressed:()async{try{await d.reference.delete();}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_error(e))));}},child:const Text('إغلاق البلاغ')),
        ])))
      ]);
    });
}
