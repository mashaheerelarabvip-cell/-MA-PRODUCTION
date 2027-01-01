import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';
import 'vip_member_social.dart';
import 'vip_audience_activity.dart';
import 'vip_audience_directory_tools.dart';
import 'vip_audience_my_posts.dart';
import 'vip_audience_follow_feed.dart';
import 'vip_audience_post_likes.dart';
import 'vip_audience_comments.dart';

typedef _Data = Map<String, dynamic>;
typedef _Doc = DocumentSnapshot<_Data>;
const _gold = VipAuroraLuxury.gold;
FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<_Data> get _members => _db.collection('vipAudienceMembersV1');
CollectionReference<_Data> get _directory => _db.collection('vipAudienceDirectoryV1');
CollectionReference<_Data> get _posts => _db.collection('vipAudiencePostsV1');
CollectionReference<_Data> get _reports => _db.collection('vipAudienceReportsV1');
bool _confirmed(SnapshotMetadata m) => !m.isFromCache && !m.hasPendingWrites;
Widget _notice(String text) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center)));
String _name(_Data? d) { final v=d?['displayName']; return v is String && v.trim().isNotEmpty ? v : 'عضو الجمهور'; }
void _openMember(BuildContext context, String uid) => Navigator.push(context, MaterialPageRoute(builder: (_) => _AudienceMemberPage(uid: uid)));
Future<bool> _confirm(BuildContext context, String title, String message) async => await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: Text(title), content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد'))])) ?? false;

/// Free audience community. Authenticated + email confirmed; no professional application.
class VipAudiencePage extends StatelessWidget {
  final WidgetBuilder? loginBuilder;
  const VipAudiencePage({super.key, this.loginBuilder});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مجتمع الجمهور المجاني')),
    body: StreamBuilder<User?>(stream: FirebaseAuth.instance.userChanges(), builder: (c, s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      final u=s.data;
      if (u == null || !u.emailVerified || (u.email?.isEmpty ?? true)) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.groups_outlined, color: _gold, size: 60), const SizedBox(height: 12),
        const Text('الجمهور مرحّب به! سجّل حسابًا مجانيًا وأكّد بريدك للمشاركة. لا تحتاج إلى مهنة أو عضوية VIP.'),
        if(loginBuilder != null) ...[const SizedBox(height: 12), FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: loginBuilder!)), icon: const Icon(Icons.login), label: const Text('تسجيل الدخول / إنشاء حساب'))],
      ])));
      return _AudienceGate(key: ValueKey(u.uid), user: u);
    }),
  );
}
class _AudienceGate extends StatefulWidget {
  final User user;
  const _AudienceGate({super.key, required this.user});
  @override State<_AudienceGate> createState() => _AudienceGateState();
}
class _AudienceGateState extends State<_AudienceGate> {
  late final _sanctions = _db.collection('chatSanctions').doc(widget.user.uid).snapshots(includeMetadataChanges: true);
  late final _profile = _members.doc(widget.user.uid).snapshots(includeMetadataChanges: true);
  late final _official = _db.collection('chatAccess').doc(widget.user.uid).snapshots(includeMetadataChanges: true);
  late final _application = _db.collection('vipAdmissionRequestsV1').doc(widget.user.uid).snapshots(includeMetadataChanges: true);
  late final _admin = _db.collection('chatAdmins').doc(widget.user.uid).snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) => StreamBuilder<_Doc>(stream: _sanctions,builder: (c, s) {
    if (s.hasError) return _notice('تعذر التحقق من صلاحيتك.');
    if (!s.hasData || !_confirmed(s.data!.metadata)) return const Center(child: CircularProgressIndicator());
    if (s.data!.exists) return _notice('المشاركة موقوفة حالياً. تواصل مع الإدارة.');
    return StreamBuilder<_Doc>(stream: _official, builder: (c, o) {
      if(o.hasError) return _notice('تعذر التحقق من نوع العضوية.');
      if(!o.hasData || !_confirmed(o.data!.metadata)) return const Center(child:CircularProgressIndicator());
      return StreamBuilder<_Doc>(stream: _application, builder: (c, r) {
        if(r.hasError) return _notice('تعذر التحقق من العضوية الرسمية.');
        if(!r.hasData || !_confirmed(r.data!.metadata)) return const Center(child:CircularProgressIndicator());
        return StreamBuilder<_Doc>(stream: _admin, builder: (c, a) {
          if(a.hasError) return _notice('تعذر التحقق من نوع الحساب.');
          if(!a.hasData || !_confirmed(a.data!.metadata)) return const Center(child:CircularProgressIndicator());
          if(o.data!.exists || r.data!.data()?['state']=='approved' || a.data!.exists) {
            final moderator=o.data!.data()?['enabled']==true && a.data!.data()?['enabled']==true;
            return _OfficialAudienceNotice(uid:widget.user.uid,moderator:moderator);
          }
          return StreamBuilder<_Doc>(stream: _profile, builder: (c, p) {
            if (p.hasError) return _notice('مجتمع الجمهور غير متاح حالياً.');
            if (!p.hasData || !_confirmed(p.data!.metadata)) return const Center(child: CircularProgressIndicator());
            if (p.data!.data()?['active']==true) return _AudienceHub(viewer: widget.user.uid, displayName: _name(p.data!.data()));
            return _JoinAudience(key: ValueKey(widget.user.uid), user: widget.user, previous: p.data!.data());
          });
        });
      });
    });
  });
}
/// Official members remain in the official section. Moderators review without joining.
class _OfficialAudienceNotice extends StatelessWidget {
  final String uid;
  final bool moderator;
  const _OfficialAudienceNotice({required this.uid,required this.moderator});
  Future<void> clearOldProfile(BuildContext context) async {
    if(!await _confirm(context,'إغلاق ملف الجمهور السابق؟','سيُزال اسمك من دليل الجمهور دون تغيير عضويتك الرسمية.'))return;
    if(!context.mounted || FirebaseAuth.instance.currentUser?.uid!=uid)return;
    try{await _db.runTransaction<void>((t)async{final p=_members.doc(uid);final current=await t.get(p);if(!current.exists)return;t.update(p,{'active':false,'updatedAt':FieldValue.serverTimestamp()});t.delete(_directory.doc(uid));});}
    catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذّر إغلاق الملف السابق.')));}
  }
  @override Widget build(BuildContext context)=>Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:480),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Icon(Icons.verified_user_outlined,size:56,color:_gold),const SizedBox(height:12),const Text('مسار الأعضاء الرسميين',style:TextStyle(color:_gold,fontSize:22,fontWeight:FontWeight.bold),textAlign:TextAlign.center),
    const SizedBox(height:8),const Text('عضويتك الرسمية محفوظة في قسمها المستقل. مجتمع الجمهور المجاني مخصص للحسابات العادية فقط.',textAlign:TextAlign.center),
    if(moderator) ...[const SizedBox(height:12),FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const _AudienceReports())),icon:const Icon(Icons.admin_panel_settings_outlined),label:const Text('مراجعة بلاغات الجمهور'))],
    StreamBuilder<_Doc>(stream:_members.doc(uid).snapshots(includeMetadataChanges:true),builder:(c,s){if(s.hasError||!s.hasData||!_confirmed(s.data!.metadata)||s.data!.data()?['active']!=true)return const SizedBox.shrink();return TextButton(onPressed:()=>clearOldProfile(context),child:const Text('إغلاق ملف الجمهور السابق'));}),
    OutlinedButton(onPressed:()=>Navigator.pop(context),child:const Text('العودة')),
  ]))));
}
class _JoinAudience extends StatefulWidget {
  final User user;
  final _Data? previous;
  const _JoinAudience({super.key, required this.user, required this.previous});
  @override State<_JoinAudience> createState() => _JoinAudienceState();
}
class _JoinAudienceState extends State<_JoinAudience> {
  late final TextEditingController name;
  bool busy=false;
  String error='';
  @override void initState(){super.initState(); final n=widget.previous?['displayName'] ?? widget.user.displayName ?? ''; name=TextEditingController(text:n is String && n.length<=80 ? n : '');}
  @override void dispose(){name.dispose();super.dispose();}
  Future<void> join() async {
    final v=name.text.trim(); final u=FirebaseAuth.instance.currentUser;
    if(busy || u==null || u.uid!=widget.user.uid || !u.emailVerified || v.isEmpty || v.length>80) return;
    setState((){busy=true;error='';});
    try {
      await u.getIdToken(true);
      await _db.runTransaction<void>((t) async {
        final ref=_members.doc(u.uid); final existing=await t.get(ref);
        final data={'displayName':v,'active':true,'updatedAt':FieldValue.serverTimestamp()};
        if(existing.exists) t.update(ref,data); else t.set(ref,{...data,'createdAt':FieldValue.serverTimestamp()});
        t.set(_directory.doc(u.uid),{'active':true,'updatedAt':FieldValue.serverTimestamp()});
      });
    } catch(_) {if(mounted)setState(()=>error='تعذر تأكيد الانضمام. تحقق من البريد والاتصال.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Center(child: SingleChildScrollView(padding:const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Icon(Icons.groups_rounded,color:_gold,size:58),const SizedBox(height:12),const Text('انضم إلى الجمهور',textAlign:TextAlign.center,style:TextStyle(fontSize:23,color:_gold,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),const Text('مجاني للأعضاء العاديين • بلا انتساب مهني. الاسم والمنشورات وعلاقات الجمهور تظهر للمشاركين العاديين فقط.'),
    const SizedBox(height:16),TextField(controller:name,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'اسم العرض',hintText:'لا تضع بريدًا أو رقم هاتف')),
    FilledButton.icon(onPressed:busy?null:join,icon:const Icon(Icons.group_add),label:const Text('انضمام مجاني')),
    if(busy)const LinearProgressIndicator(),if(error.isNotEmpty)Text(error,textAlign:TextAlign.center),
    const SizedBox(height:8),const Text('الانضمام لا يفعّل عضوية VIP ولا يفتح الغرف المهنية أو الخاصة.',textAlign:TextAlign.center),
  ]))))));
}
class _AudienceHub extends StatelessWidget {
  final String viewer,displayName;
  const _AudienceHub({required this.viewer,required this.displayName});
  @override Widget build(BuildContext context) => DefaultTabController(length:3, child: Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(12,8,12,4),child:Row(children:[const CircleAvatar(child:Icon(Icons.person_outline)),const SizedBox(width:8),Expanded(child:Text(displayName,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_gold,fontWeight:FontWeight.bold))),
      TextButton.icon(onPressed:()=>_openMember(context,viewer),icon:const Icon(Icons.badge_outlined),label:const Text('ملفي'))])),
    const TabBar(tabs:[Tab(text:'المشاركات',icon:Icon(Icons.forum_outlined)),Tab(text:'الأعضاء',icon:Icon(Icons.groups_outlined)),Tab(text:'النشاط',icon:Icon(Icons.notifications_none))]),
    Expanded(child:TabBarView(children:[_AudienceFeed(key:ValueKey('feed:$viewer'),viewer:viewer),_AudienceDirectory(key:ValueKey('directory:$viewer')),VipAudienceActivity(key:ValueKey('activity:$viewer'),viewer:viewer,onOpenMember:_openMember)])),
  ]));
}
class _AudienceDirectory extends StatefulWidget {
  const _AudienceDirectory({super.key});
  @override State<_AudienceDirectory> createState()=>_AudienceDirectoryState();
}
class _AudienceDirectoryState extends State<_AudienceDirectory> {
  final docs=<QueryDocumentSnapshot<_Data>>[];
  final _search=TextEditingController();
  bool loading=false, more=true;
  String error='';
  String search='';
  final String? viewer=FirebaseAuth.instance.currentUser?.uid;
  @override void initState(){super.initState();load();}
  @override void dispose(){_search.dispose();super.dispose();}
  Future<void> load({bool reset=false}) async {
    if(loading||viewer==null||FirebaseAuth.instance.currentUser?.uid!=viewer)return;
    setState((){loading=true;error='';if(reset){docs.clear();more=true;}});
    try{Query<_Data> q=_directory.orderBy(FieldPath.documentId).limit(30);
      if(docs.isNotEmpty)q=q.startAfterDocument(docs.last);
      final v=await q.get(const GetOptions(source:Source.server));
      if(!_confirmed(v.metadata)||FirebaseAuth.instance.currentUser?.uid!=viewer)throw StateError('unconfirmed');
      if(mounted)setState((){docs.addAll(v.docs);more=v.docs.length==30;});
    }catch(_){if(mounted)setState((){docs.clear();more=false;error='تعذر عرض أعضاء الجمهور.';});}finally{if(mounted)setState(()=>loading=false);}
  }
  void _clearSearch(){_search.clear();setState(()=>search='');}
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(12),children:[
    Row(children:[const Expanded(child:Text('أعضاء الجمهور',style:TextStyle(color:_gold,fontWeight:FontWeight.bold))),IconButton(onPressed:loading?null:()=>load(reset:true),icon:const Icon(Icons.refresh),tooltip:'تحديث الأعضاء')]),
    TextField(controller:_search,maxLength:80,onChanged:(v)=>setState(()=>search=v),decoration:InputDecoration(
      labelText:'بحث باسم العرض',prefixIcon:const Icon(Icons.search),counterText:'',
      suffixIcon:search.isEmpty?null:IconButton(onPressed:_clearSearch,tooltip:'مسح البحث',icon:const Icon(Icons.clear)))),
    const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('البحث ضمن الأعضاء المحمّلين فقط؛ اعرض المزيد لتوسيع البحث.',style:TextStyle(fontSize:12))),
    if(docs.isEmpty&&!loading&&error.isEmpty)const Text('لا يوجد أعضاء بعد.'),
    for(final d in docs) _AudienceDirectoryRow(key:ValueKey(d.id),uid:d.id,viewer:viewer,search:search),
    if(loading)const LinearProgressIndicator(),if(error.isNotEmpty)Text(error),
    if(more&&!loading&&docs.isNotEmpty)OutlinedButton(onPressed:()=>load(),child:Text(search.trim().isEmpty?'عرض المزيد':'تحميل أعضاء إضافيين للبحث')),
  ]);
}

/// Resolve each UID-only directory entry using the existing protected profile
/// read. Keep its listener stable while the local search text changes.
class _AudienceDirectoryRow extends StatefulWidget {
  final String uid,search;
  final String? viewer;
  const _AudienceDirectoryRow({super.key,required this.uid,required this.viewer,required this.search});
  @override State<_AudienceDirectoryRow> createState()=>_AudienceDirectoryRowState();
}
class _AudienceDirectoryRowState extends State<_AudienceDirectoryRow> {
  late final _profile=_members.doc(widget.uid).snapshots(includeMetadataChanges:true);
  @override Widget build(BuildContext context)=>StreamBuilder<_Doc>(stream:_profile,builder:(c,s){
    final u=FirebaseAuth.instance.currentUser;
    if(u==null||u.uid!=widget.viewer||!u.emailVerified||s.hasError||!s.hasData||!_confirmed(s.data!.metadata)||s.data!.data()?['active']!=true)return const SizedBox.shrink();
    final name=s.data!.data()?['displayName'];
    if(name is! String||name.trim().isEmpty||!vipAudienceNameMatches(name,widget.search))return const SizedBox.shrink();
    return ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),leading:const CircleAvatar(child:Icon(Icons.person_outline)),
      title:Text(name,maxLines:1,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:()=>_openMember(context,widget.uid));
  });
}
class _AudienceName extends StatelessWidget {
  final String uid;
  final bool open,hideUnavailable;
  const _AudienceName({super.key,required this.uid,this.open=true,this.hideUnavailable=false});
  @override Widget build(BuildContext context)=>StreamBuilder<_Doc>(stream:_members.doc(uid).snapshots(includeMetadataChanges:true),builder:(c,s){
    if(s.hasError||!s.hasData||!_confirmed(s.data!.metadata)||s.data!.data()?['active']!=true)return hideUnavailable?const SizedBox.shrink():const ListTile(leading:CircleAvatar(child:Icon(Icons.person_off_outlined)),title:Text('عضو غير متاح'));
    return ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:Text(_name(s.data!.data()),maxLines:1,overflow:TextOverflow.ellipsis),onTap:open?()=>_openMember(context,uid):null,trailing:open?const Icon(Icons.chevron_right):null);
  });
}
class _AudienceMemberPage extends StatelessWidget {
  final String uid;
  const _AudienceMemberPage({required this.uid});
  Future<void> leave(BuildContext context) async {
    if(!await _confirm(context,'مغادرة مجتمع الجمهور؟','لن يظهر ملف الجمهور كعضو نشط ولن تتمكن من المشاركة. الحساب الأساسي وعضوية VIP لا يتغيران. المشاركات السابقة تبقى إلى أن تُزال.'))return;
    if(!context.mounted||FirebaseAuth.instance.currentUser?.uid!=uid)return;
    try {await _db.runTransaction<void>((t)async{final p=_members.doc(uid);await t.get(p);t.update(p,{'active':false,'updatedAt':FieldValue.serverTimestamp()});t.delete(_directory.doc(uid));});if(context.mounted)Navigator.pop(context);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تأكيد المغادرة.')));}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('ملف عضو الجمهور')),body:StreamBuilder<QuerySnapshot<_Data>>(stream:_directory.limit(1).snapshots(includeMetadataChanges:true),builder:(c,q){
    if(q.hasError)return _notice('ملفات الجمهور مخصصة للأعضاء العاديين.');if(!q.hasData||!_confirmed(q.data!.metadata))return const Center(child:CircularProgressIndicator());
    return StreamBuilder<_Doc>(stream:_members.doc(uid).snapshots(includeMetadataChanges:true),builder:(c,s){
    if(s.hasError)return _notice('عضو غير متاح.');if(!s.hasData||!_confirmed(s.data!.metadata))return const Center(child:CircularProgressIndicator());if(s.data!.data()?['active']!=true)return _notice('عضو غير متاح.');
    final name=_name(s.data!.data());final mine=FirebaseAuth.instance.currentUser?.uid==uid;
    return ListView(padding:const EdgeInsets.all(20),children:[Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(children:[const CircleAvatar(radius:42,child:Icon(Icons.person_outline,size:42)),const SizedBox(height:12),Text(name,style:const TextStyle(color:_gold,fontSize:24,fontWeight:FontWeight.bold)),const Text('عضو جمهور مجاني')]))),
      VipMemberSocialPanel(owner:uid,name:name,audience:true,onOpenMember:_openMember),
      if(mine)...[
        OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>VipAudienceMyPostsPage(viewer:uid))),icon:const Icon(Icons.article_outlined),label:const Text('مشاركاتي')),
        OutlinedButton.icon(onPressed:()=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_AudienceEditNameDialog(uid:uid,initialName:name)),icon:const Icon(Icons.edit_outlined),label:const Text('تعديل اسم العرض')),
        TextButton(onPressed:()=>leave(context),child:const Text('مغادرة مجتمع الجمهور')),
      ]]);
  });}));
}
/// Own display-name edit only. Preserve the original membership, creation
/// timestamp and active state, and update the UID-only directory atomically.
class _AudienceEditNameDialog extends StatefulWidget {
  final String uid,initialName;
  const _AudienceEditNameDialog({required this.uid,required this.initialName});
  @override State<_AudienceEditNameDialog> createState()=>_AudienceEditNameDialogState();
}
class _AudienceEditNameDialogState extends State<_AudienceEditNameDialog> {
  late final TextEditingController name=TextEditingController(text:widget.initialName);
  bool busy=false;
  String error='';
  @override void dispose(){name.dispose();super.dispose();}
  bool get valid {
    final value=vipAudienceDisplayName(name.text);
    return value!=null&&value!=widget.initialName;
  }
  Future<void> save()async{
    final value=vipAudienceDisplayName(name.text);
    final user=FirebaseAuth.instance.currentUser;
    if(busy||value==null||value==widget.initialName||user==null||user.uid!=widget.uid||!user.emailVerified)return;
    setState((){busy=true;error='';});
    try{
      await user.getIdToken(true);
      await _db.runTransaction<void>((t)async{
        final p=_members.doc(widget.uid),d=_directory.doc(widget.uid);
        final current=await t.get(p),stub=await t.get(d);
        final nowUser=FirebaseAuth.instance.currentUser;
        if(nowUser?.uid!=widget.uid||nowUser?.emailVerified!=true||current.data()?['active']!=true||stub.data()?['active']!=true)throw StateError('audience unavailable');
        t.update(p,{'displayName':value,'updatedAt':FieldValue.serverTimestamp()});
        t.update(d,{'updatedAt':FieldValue.serverTimestamp()});
      });
      if(mounted)Navigator.pop(context,true);
    }catch(_){
      if(mounted)setState(()=>error='تعذّر حفظ الاسم. تحقّق من الاتصال وصلاحية عضوية الجمهور.');
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>AlertDialog(
    title:const Text('تعديل اسم العرض'),
    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('بيظهر الاسم الجديد لأعضاء الجمهور. ما بيغيّر حسابك الأساسي أو صفتك.'),
      const SizedBox(height:12),
      TextField(controller:name,maxLength:80,enabled:!busy,onChanged:(_)=>setState(()=>error=''),
        decoration:const InputDecoration(labelText:'اسم العرض',hintText:'لا تضع بريدًا أو رقم هاتف')),
      if(busy)const LinearProgressIndicator(),
      if(error.isNotEmpty)Text(error),
    ]),
    actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(context,false),child:const Text('إلغاء')),
      FilledButton(onPressed:busy||!valid?null:save,child:const Text('حفظ'))],
  );
}
class _AudienceFeed extends StatefulWidget {
  final String viewer;
  const _AudienceFeed({super.key,required this.viewer});
  @override State<_AudienceFeed> createState()=>_AudienceFeedState();
}
class _AudienceFeedState extends State<_AudienceFeed> {
  final text=TextEditingController();bool busy=false;String status='';
  bool followingOnly=false;
  late final posts=_posts.orderBy('createdAt',descending:true).limit(50).snapshots(includeMetadataChanges:true);
  @override void dispose(){text.dispose();super.dispose();}
  Future<void> send() async {
    final v=text.text.trim();final user=FirebaseAuth.instance.currentUser;if(busy||user?.uid!=widget.viewer||user?.emailVerified!=true||v.isEmpty||v.length>500)return;
    setState((){busy=true;status='';});
    try{await user!.getIdToken(true);final p=_posts.doc();final state=_db.collection('vipAudiencePostingV1').doc(widget.viewer);
      await _db.runTransaction<void>((t)async{await t.get(state);t.set(p,{'authorUid':widget.viewer,'text':v,'createdAt':FieldValue.serverTimestamp()});t.set(state,{'lastPostId':p.id,'lastAt':FieldValue.serverTimestamp()});});if(mounted)text.clear();
    }catch(_){if(mounted)setState(()=>status='تعذر تأكيد النشر. انتظر 15 ثانية بين المشاركات وتحقق من صلاحيتك.');}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> remove(_Doc p)async{if(!await _confirm(context,'حذف المشاركة؟','ستُزال من مجتمع الجمهور.'))return;try{await p.reference.delete();}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر الحذف.')));}}
  Future<void> report(_Doc p)async{
    String reason='';final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('إبلاغ الإدارة'),content:TextField(maxLength:200,onChanged:(v)=>reason=v,decoration:const InputDecoration(labelText:'سبب البلاغ')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,reason.trim()),child:const Text('إرسال البلاغ'))]));
    if(result==null||result.isEmpty||result.length>200||!mounted)return;try{await _reports.doc('${p.id}_${widget.viewer}').set({'postId':p.id,'reporterUid':widget.viewer,'reason':result,'createdAt':FieldValue.serverTimestamp()});if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم إرسال البلاغ.')));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر إرسال البلاغ أو سبق تقديمه.')));}
  }
  Widget _postCard(_Doc p,String author,String body,{String? confirmedName})=>Card(
    key:ValueKey('post:${p.id}'),
    child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(confirmedName==null)_AudienceName(uid:author)else
        ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:4),leading:const CircleAvatar(child:Icon(Icons.person_outline)),
          title:Text(confirmedName,maxLines:1,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:()=>_openMember(context,author)),
      Text(body),
      VipAudiencePostLikes(key:ValueKey('likes:${widget.viewer}:${p.id}:$author'),viewer:widget.viewer,author:author,postId:p.id),
      Wrap(alignment:WrapAlignment.end,children:[
        TextButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>VipAudienceCommentsPage(viewer:widget.viewer,postId:p.id))),icon:const Icon(Icons.chat_bubble_outline),label:const Text('تعليقات')),
        TextButton.icon(onPressed:()=>report(p),icon:const Icon(Icons.flag_outlined),label:const Text('بلاغ')),
        if(author==widget.viewer)TextButton.icon(onPressed:()=>remove(p),icon:const Icon(Icons.delete_outline),label:const Text('حذف')),
      ]),
    ])));
  Widget _feedItem(_Doc p){
    final data=p.data();
    final author=data?['authorUid'],body=data?['text'];
    if(author is! String||author.isEmpty||body is! String)return const SizedBox.shrink();
    if(!followingOnly)return _postCard(p,author,body);
    if(author==widget.viewer)return const SizedBox.shrink();
    return VipAudienceFollowedPostGate(
      key:ValueKey('following:${widget.viewer}:$author:${p.id}'),
      viewer:widget.viewer,author:author,
      builder:(context,name)=>_postCard(p,author,body,confirmedName:name));
  }
  @override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      TextField(controller:text,maxLength:500,maxLines:2,enabled:!busy,decoration:const InputDecoration(hintText:'شارك الجمهور فكرة أو رسالة…',labelText:'مشاركة عامة')),FilledButton.icon(onPressed:busy?null:send,icon:const Icon(Icons.send),label:const Text('نشر')),
      if(busy)const LinearProgressIndicator(),if(status.isNotEmpty)Text(status),
      const SizedBox(height:8),
      Wrap(spacing:8,children:[
        ChoiceChip(label:const Text('الجميع'),selected:!followingOnly,onSelected:(_)=>setState(()=>followingOnly=false)),
        ChoiceChip(label:const Text('أتابعهم'),selected:followingOnly,onSelected:(_)=>setState(()=>followingOnly=true)),
      ]),
      if(followingOnly)const Padding(padding:EdgeInsets.only(top:4),child:Text('فلتر ضمن آخر 50 مشاركة عامة. تظهر مشاركات أعضاء الجمهور الذين تتابعهم فقط، ما داموا مؤهلين.',style:TextStyle(fontSize:12))),
    ])),Expanded(child:StreamBuilder<QuerySnapshot<_Data>>(stream:posts,builder:(c,s){
      if(s.hasError)return _notice('تعذر عرض المشاركات.');
      if(!s.hasData||!_confirmed(s.data!.metadata))return const Center(child:CircularProgressIndicator());
      if(s.data!.docs.isEmpty)return _notice('لا توجد مشاركات بعد. كن أول من يشارك!');
      return ListView.builder(
        key:ValueKey('audience-feed:${widget.viewer}:$followingOnly'),
        padding:const EdgeInsets.fromLTRB(12,0,12,12),
        itemCount:s.data!.docs.length+(followingOnly?1:0),
        itemBuilder:(context,index){
          if(followingOnly&&index==s.data!.docs.length)return const Padding(
            padding:EdgeInsets.all(12),child:Text('إذا لم تظهر مشاركات، تابع أعضاء آخرين من دليل الجمهور أو ارجع إلى الجميع.',textAlign:TextAlign.center));
          final post=s.data!.docs[index];
          return KeyedSubtree(key:ValueKey(post.id),child:_feedItem(post));
        });
    }))]);
}
class _AudienceReports extends StatelessWidget {
  const _AudienceReports();
  Future<void> moderate(BuildContext context,_Doc report,{required bool remove})async{
    if(!await _confirm(context,remove?'حذف المشاركة؟':'إغلاق البلاغ؟',remove?'سيتم حذف المشاركة وإغلاق البلاغ.':'سيتم إغلاق البلاغ دون حذف المشاركة.'))return;
    try{await _db.runTransaction<void>((t)async{final r=await t.get(report.reference);if(!r.exists)return;if(remove){final p=_posts.doc(r.data()!['postId'] as String);final x=await t.get(p);if(x.exists)t.delete(p);}t.delete(report.reference);});}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذرت المراجعة.')));}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('بلاغات الجمهور')),body:StreamBuilder<QuerySnapshot<_Data>>(stream:_reports.orderBy('createdAt',descending:true).limit(50).snapshots(includeMetadataChanges:true),builder:(c,s){
    if(s.hasError)return _notice('لا تملك صلاحية المراجعة.');if(!s.hasData||!_confirmed(s.data!.metadata))return const Center(child:CircularProgressIndicator());if(s.data!.docs.isEmpty)return _notice('لا توجد بلاغات.');
    return ListView(padding:const EdgeInsets.all(12),children:[for(final r in s.data!.docs)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('سبب البلاغ: ${r.data()['reason']}'),StreamBuilder<_Doc>(stream:_posts.doc(r.data()['postId'] as String).snapshots(includeMetadataChanges:true),builder:(c,p)=>Text(p.hasData&&_confirmed(p.data!.metadata)?(p.data!.data()?['text'] as String? ?? 'المشاركة غير موجودة'):'جارٍ التحقق من المشاركة…')),
      Wrap(spacing:8,children:[OutlinedButton(onPressed:()=>moderate(context,r,remove:false),child:const Text('إغلاق البلاغ')),FilledButton(onPressed:()=>moderate(context,r,remove:true),child:const Text('حذف المشاركة'))])])))]);
  }));
}
