import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'reel_video_io.dart' if (dart.library.html) 'reel_video_web.dart';

const _gold = Color(0xffe5c477);
const _ink = Color(0xff14090e);
const _posts = 'vipReelsV1';
const _reports = 'vipReelReportsV1';
const _follows = 'vipReelFollowsV1';
const _videoEnabled = bool.fromEnvironment('VIP_REELS_VIDEO_ENABLED');
const _videoLimit = 15 * 1024 * 1024;
final _db = FirebaseFirestore.instance;
CollectionReference<Map<String,dynamic>> get _reels => _db.collection(_posts);
DocumentReference<Map<String,dynamic>> _follow(String uid, String target) =>
    _db.collection(_follows).doc(uid).collection('members').doc(target);
Reference _videoRef(String owner, String post) =>
    FirebaseStorage.instance.ref('vipReelsV1/$owner/$post/video.mp4');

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
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _ReelComposer(user: widget.user)));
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
          final docs = s.data!.docs.where((d) => d.data()['status'] != 'removed').toList();
          docs.sort((a,b) => ((b.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0)
            .compareTo((a.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
          if (docs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(20), child: _frame(Column(mainAxisSize: MainAxisSize.min,children: [
            Icon(mode == 'review' ? Icons.fact_check_outlined : Icons.video_library_outlined, color: _gold,size: 56),
            const SizedBox(height: 12),
            Text(mode == 'review' ? 'لا توجد منشورات بانتظار المراجعة' : mode == 'mine' ? 'لم تضف منشورات بعد' : 'لا توجد ريلز معتمدة بعد',textAlign: TextAlign.center),
            if (mode == 'feed' && !widget.muted) TextButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => _ReelComposer(user: widget.user))), icon: const Icon(Icons.add), label: const Text('أضف أول صورة أو ريل'))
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
  const _ReelComposer({required this.user});
  @override State<_ReelComposer> createState() => _ReelComposerState();
}

class _ReelComposerState extends State<_ReelComposer> {
  final caption = TextEditingController();
  Uint8List? data;
  bool video = false, busy = false, consent = false;
  String note = '';
  double? progress;
  @override void dispose() { caption.dispose(); super.dispose(); }
  Future<void> pick(bool isVideo) async {
    if (busy) return;
    setState(() { busy = true; note = ''; });
    try {
      final picker = ImagePicker();
      final file = isVideo ? await picker.pickVideo(source: ImageSource.gallery) :
        await picker.pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 1200, imageQuality: 80);
      if (file == null) return;
      final size = await file.length();
      if (size < 1 || size > (isVideo ? _videoLimit : 8*1024*1024)) throw StateError('الملف كبير جداً. اختر فيديو MP4 أقل من 15 MB أو صورة أصغر.');
      final bytes = await file.readAsBytes();
      if (isVideo) {
        if (!file.name.toLowerCase().endsWith('.mp4') || bytes.length < 12 ||
            String.fromCharCodes(bytes.sublist(4,8)) != 'ftyp') throw StateError('اختر فيديو MP4 صالحاً فقط.');
        if (mounted) setState(() { data = bytes; video = true; consent = false; });
      } else {
        final decoded = img.decodeImage(bytes);
        if (decoded == null) throw StateError('اختر صورة صالحة.');
        if (decoded.width * decoded.height > 16000000) throw StateError('أبعاد الصورة كبيرة جداً.');
        final resized = img.copyResize(decoded, width: decoded.width > decoded.height ? 720 : null,
          height: decoded.width > decoded.height ? null : 720);
        // Re-encode a new image to avoid retaining photo metadata (including location).
        final clean = img.Image(width: resized.width, height: resized.height);
        img.compositeImage(clean, resized);
        Uint8List jpg = Uint8List.fromList(img.encodeJpg(clean, quality: 72));
        if (jpg.length > 155000) jpg = Uint8List.fromList(img.encodeJpg(img.copyResize(clean,width: 480), quality: 62));
        if (base64Encode(jpg).length > 220000) throw StateError('الصورة كبيرة بعد الضغط. اختر صورة أصغر.');
        if (mounted) setState(() { data = jpg; video = false; consent = false; });
      }
    } catch (e) { if (mounted) setState(() => note = _error(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> submit() async {
    final bytes = data;
    if (busy || bytes == null || !consent || (video && !_videoEnabled)) return;
    if (FirebaseAuth.instance.currentUser?.uid != widget.user.uid) return;
    setState(() { busy = true; progress = video ? 0 : null; note = ''; });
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
        final task = _videoRef(widget.user.uid,ref.id).putData(bytes, SettableMetadata(contentType:'video/mp4'));
        final sub = task.snapshotEvents.listen((s) {
          if (mounted && s.totalBytes > 0) setState(() => progress = s.bytesTransferred / s.totalBytes);
        });
        try { await task; } finally { await sub.cancel(); }
        await ref.update({'status':'pending','updatedAt':FieldValue.serverTimestamp()});
      }
      if (mounted) { final messenger=ScaffoldMessenger.of(context); Navigator.pop(context); messenger.showSnackBar(
        const SnackBar(content: Text('وصل المنشور للإدارة • بانتظار الموافقة.'))); }
    } catch (e) {
      if (video && created) {
        try { await _videoRef(widget.user.uid,ref.id).delete(); } catch (_) {}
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
          else if (video) SizedBox(height: 260,child:_ReelVideo(key: ObjectKey(data),bytes:data!))
          else SizedBox(height: 260,child:Image.memory(data!,fit:BoxFit.contain)),
          const SizedBox(height: 12),
          Wrap(alignment:WrapAlignment.center,spacing:8,children:[
            FilledButton.icon(onPressed:busy?null:()=>pick(false),icon:const Icon(Icons.image_outlined),label:const Text('صورة')),
            OutlinedButton.icon(onPressed:busy?null:()=>pick(true),icon:const Icon(Icons.video_library_outlined),label:const Text('فيديو MP4')),
          ]),
          if (!_videoEnabled) const Text('الفيديو: معاينة محلية فقط • التخزين والنشر غير مفعّلين حالياً.',
            style:TextStyle(color:_gold),textAlign:TextAlign.center),
          const SizedBox(height:12),
          TextField(controller:caption,maxLength:300,maxLines:3,enabled:!busy,decoration:const InputDecoration(labelText:'وصف المنشور')),
          CheckboxListTile(value:consent,onChanged:busy?null:(v)=>setState(()=>consent=v??false),
            title:const Text('أملك الحق في مشاركة الصورة أو الفيديو وأي صوت مرفق، وأوافق على عرضه للأعضاء بعد مراجعة الإدارة.')),
          if (busy) LinearProgressIndicator(value:progress),
          if (note.isNotEmpty) Text(note,style:const TextStyle(color:_gold),textAlign:TextAlign.center),
          FilledButton(onPressed:busy||data==null||!consent||(video&&!_videoEnabled)?null:submit,child:const Text('إرسال للمراجعة')),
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
      await next.controller.initialize();
      if (!mounted) { await next.close(); return; }
      setState(()=>source=next);
    } catch (_) { await next?.close(); if(mounted)setState(()=>failed=true); }
  }
  @override void didUpdateWidget(covariant _ReelVideo old){super.didUpdateWidget(old);if(!widget.active)source?.controller.pause();}
  @override void dispose(){source?.close();super.dispose();}
  @override Widget build(BuildContext context){
    final p=source?.controller;
    if(failed)return const Center(child:Text('لا يدعم الجهاز تشغيل هذا الفيديو.'));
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
      final bytes=isVideo ? (_videoEnabled ? await _videoRef(owner,widget.doc.id).getData(_videoLimit) : null)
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
    if(!await confirm(value=='approved'?'اعتماد المنشور؟':value=='rejected'?'رفض المنشور؟':'حذف المنشور من العرض؟'))return;
    await run(()async {
      await widget.doc.reference.update({'status':value,'updatedAt':FieldValue.serverTimestamp(),
        if(value=='removed') 'photo':'',if(value=='removed') 'caption':''});
      if(value=='removed'&&isVideo&&_videoEnabled){try{await _videoRef(owner,widget.doc.id).delete();}catch(_){}}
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
        FilledButton.icon(onPressed:busy||!mediaReady?null:()=>moderate('approved'),icon:const Icon(Icons.check),label:const Text('اعتماد')),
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
                  if(_videoEnabled&&post['kind']=='video'){try{await _videoRef(post['owner'] as String,ref.id).delete();}catch(_){}}
                }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_error(e))));}
              },child:const Text('إزالة المنشور')),
            ]);
          }),
          TextButton(onPressed:()async{try{await d.reference.delete();}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_error(e))));}},child:const Text('إغلاق البلاغ')),
        ])))
      ]);
    });
}
