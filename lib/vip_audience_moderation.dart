import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';
import 'vip_audience_ui.dart';

typedef _Data = Map<String, dynamic>;
typedef _Doc = DocumentSnapshot<_Data>;
FirebaseFirestore get _db => FirebaseFirestore.instance;
const _gold = VipAuroraLuxury.gold;
bool _server(SnapshotMetadata m) => !m.isFromCache && !m.hasPendingWrites;
Widget _notice(String text) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center)));

/// Parse only known audience paths; never turn a report into an arbitrary deletion.
class VipAudienceReportTarget {
  final String kind, reportId, postId, commentId;
  const VipAudienceReportTarget._(this.kind, this.reportId, this.postId, this.commentId);
  static bool _validId(dynamic value) => value is String && RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(value);
  static VipAudienceReportTarget? parse(String kind, String reportId, Map<String, dynamic>? data) {
    if (data == null || (kind != 'post' && kind != 'comment')) return null;
    final post = data['postId'], comment = data['commentId'], reporter = data['reporterUid'];
    if (!_validId(post) || reporter is! String || reporter.isEmpty || reporter.contains('/') || reportId.length > 200) return null;
    if (kind == 'post' && reportId == '${post}_$reporter') return VipAudienceReportTarget._(kind, reportId, post as String, '');
    if (kind == 'comment' && _validId(comment) && reportId == '${post}_${comment}_$reporter') {
      return VipAudienceReportTarget._(kind, reportId, post as String, comment as String);
    }
    return null;
  }
  String get collection => kind == 'post' ? 'vipAudienceReportsV1' : 'vipAudienceCommentReportsV1';
  DocumentReference<_Data> get post => _db.collection('vipAudiencePostsV1').doc(postId);
  DocumentReference<_Data> get content => kind == 'post' ? post : post.collection('comments').doc(commentId);
  bool matches(VipAudienceReportTarget other) => kind == other.kind && reportId == other.reportId && postId == other.postId && commentId == other.commentId;
  Map<String, dynamic> receipt(String reviewer, bool remove) => {
    'kind': kind, 'reportId': reportId, 'postId': postId, 'commentId': commentId,
    'action': remove ? 'removed' : 'dismissed', 'reviewerUid': reviewer, 'createdAt': FieldValue.serverTimestamp(),
  };
}

/// This route is also suitable for the central admin area. Server rules remain authoritative.
class VipAudienceModerationPage extends StatelessWidget {
  const VipAudienceModerationPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إدارة بلاغات الجمهور')),
    body: StreamBuilder<User?>(stream: FirebaseAuth.instance.userChanges(), builder: (c, s) {
      final user = s.data;
      if (s.hasError) return _notice('تعذر التحقق من الحساب.');
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (user == null || !user.emailVerified || (user.email?.isEmpty ?? true)) return _notice('هذه الصفحة للمشرفين المعتمدين فقط.');
      return _ReviewerGate(key: ValueKey(user.uid), uid: user.uid);
    }),
  );
}
class _ReviewerGate extends StatefulWidget {
  final String uid;
  const _ReviewerGate({super.key, required this.uid});
  @override State<_ReviewerGate> createState() => _ReviewerGateState();
}
class _ReviewerGateState extends State<_ReviewerGate> {
  late final _access = _db.collection('chatAccess').doc(widget.uid).snapshots(includeMetadataChanges: true);
  late final _admin = _db.collection('chatAdmins').doc(widget.uid).snapshots(includeMetadataChanges: true);
  late final _sanctions = _db.collection('chatSanctions').doc(widget.uid).snapshots(includeMetadataChanges: true);
  Widget _gate(Stream<_Doc> stream, bool Function(_Doc) allowed, Widget Function() next) => StreamBuilder<_Doc>(stream: stream, builder: (c, s) {
    if (s.hasError) return _notice('تعذر التحقق من صلاحيات المراجعة.');
    if (!s.hasData || !_server(s.data!.metadata)) return const Center(child: CircularProgressIndicator());
    if (!allowed(s.data!)) return _notice('لا تملك صلاحية مراجعة البلاغات.');
    return next();
  });
  @override Widget build(BuildContext context) => _gate(_access, (d) => d.data()?['enabled'] == true,
    () => _gate(_admin, (d) => d.data()?['enabled'] == true,
    () => _gate(_sanctions, (d) => !d.exists, () => _ModerationTabs(uid: widget.uid))));
}
class _ModerationTabs extends StatelessWidget {
  final String uid;
  const _ModerationTabs({required this.uid});
  @override Widget build(BuildContext context) => DefaultTabController(length: 3, child: Column(children: [
    const TabBar(tabs: [Tab(text:'المنشورات',icon:Icon(Icons.article_outlined)),Tab(text:'التعليقات',icon:Icon(Icons.chat_bubble_outline)),Tab(text:'السجل',icon:Icon(Icons.history))]),
    Expanded(child: TabBarView(children: [_ReportQueue(uid:uid,kind:'post'),_ReportQueue(uid:uid,kind:'comment'),const _DecisionLog()])),
  ]));
}
class _ReportQueue extends StatefulWidget {
  final String uid, kind;
  const _ReportQueue({required this.uid,required this.kind});
  @override State<_ReportQueue> createState() => _ReportQueueState();
}
class _ReportQueueState extends State<_ReportQueue> {
  late final _stream = _db.collection(widget.kind == 'post' ? 'vipAudienceReportsV1' : 'vipAudienceCommentReportsV1')
    .orderBy('createdAt').limit(50).snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<_Data>>(stream:_stream,builder:(c,s) {
    if (s.hasError) return _notice('تعذر عرض البلاغات. تحقق من الصلاحية والاتصال.');
    if (!s.hasData || !_server(s.data!.metadata)) return const Center(child:CircularProgressIndicator());
    final docs=s.data!.docs;
    if (docs.isEmpty) return _notice('لا توجد بلاغات مفتوحة.');
    return VipAudienceLazyList<QueryDocumentSnapshot<_Data>>(
      items:docs,idOf:(d)=>d.id,
      header:const Padding(padding:EdgeInsets.all(8),child:Text('الأقدم أولاً • افتح معاينة البلاغ قبل اتخاذ قرار الحذف. تُعرض حتى 50 حالة.')),
      itemBuilder:(c,report)=>_ReportCard(key:ValueKey(report.id),report:report,kind:widget.kind,uid:widget.uid),
    );
  });
}
class _ReportCard extends StatefulWidget {
  final _Doc report;
  final String kind,uid;
  const _ReportCard({super.key,required this.report,required this.kind,required this.uid});
  @override State<_ReportCard> createState()=>_ReportCardState();
}
class _ReportCardState extends State<_ReportCard> {
  bool busy=false;
  String? status;
  VipAudienceReportTarget? get target => VipAudienceReportTarget.parse(widget.kind,widget.report.id,widget.report.data());
  Future<void> decide(VipAudienceReportTarget shown, bool remove, { _Data? reviewedContent }) async {
    if (busy || FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    final reportedAt=widget.report.data()?['createdAt'];
    final confirmed=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:Text(remove?'حذف المحتوى المُبلّغ عنه؟':'إغلاق البلاغ؟'),
      content:Text(remove?'سيُحذف المحتوى المحدد نهائياً ويُسجّل القرار. لن تتغير عضوية صاحب الحساب.':'سيُغلق البلاغ دون حذف المحتوى، ويُسجّل القرار.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد'))]));
    if (confirmed!=true || !mounted || FirebaseAuth.instance.currentUser?.uid!=widget.uid || busy) return;
    setState((){busy=true;status=null;});
    try {
      final ref=_db.collection(shown.collection).doc(shown.reportId);
      final log=_db.collection('vipAudienceModerationLogV1').doc();
      await _db.runTransaction<void>((t) async {
        final fresh=await t.get(ref);
        final current=VipAudienceReportTarget.parse(shown.kind,shown.reportId,fresh.data());
        if (!fresh.exists || current==null || !shown.matches(current) || fresh.data()?['createdAt']!=reportedAt) throw StateError('Report changed');
        if (remove) {
          final content=await t.get(shown.content);
          if (!content.exists || reviewedContent==null || content.data()?['createdAt']!=reviewedContent['createdAt'] || content.data()?['text']!=reviewedContent['text'] || content.data()?['authorUid']!=reviewedContent['authorUid']) throw StateError('Content changed');
          t.delete(shown.content);
        }
        t.delete(ref);
        t.set(log,shown.receipt(widget.uid,remove));
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم تسجيل قرار المراجعة.')));
    } catch (_) {
      if (mounted) setState(()=>status='تعذر تنفيذ القرار. ربما سبقت معالجته أو تغيّر المحتوى أو الصلاحية.');
    } finally {if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context) {
    final item=target, data=widget.report.data();
    if(item==null) return const Card(child:Padding(padding:EdgeInsets.all(12),child:Text('بلاغ غير صالح للمراجعة الآلية.')));
    final reason=data?['reason'];
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(item.kind=='post'?'بلاغ منشور':'بلاغ تعليق',style:const TextStyle(fontWeight:FontWeight.bold,color:_gold)),
      const SizedBox(height:8),Text('السبب: ${reason is String ? reason : "غير متاح"}'),
      Text(_date(data?['createdAt']),style:Theme.of(context).textTheme.bodySmall),
      const Divider(),
      VipDeferredModerationPreview(key:ValueKey('${item.kind}:${item.postId}:${item.commentId}'),busy:busy,
        previewBuilder:(_)=>_ContentPreview(target:item,busy:busy,onRemove:(content)=>decide(item,true,reviewedContent:content))),
      if(status!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(status!)),
      if(busy)const LinearProgressIndicator(),
      OutlinedButton(onPressed:busy?null:()=>decide(item,false),child:const Text('إغلاق البلاغ دون حذف')),
    ])));
  }
}
class _ContentPreview extends StatefulWidget {
  final VipAudienceReportTarget target;
  final bool busy;
  final ValueChanged<_Data> onRemove;
  const _ContentPreview({super.key,required this.target,required this.busy,required this.onRemove});
  @override State<_ContentPreview> createState()=>_ContentPreviewState();
}
class _ContentPreviewState extends State<_ContentPreview> {
  late final _stream=widget.target.content.snapshots(includeMetadataChanges:true);
  @override Widget build(BuildContext context)=>StreamBuilder<_Doc>(stream:_stream,builder:(c,s){
    if(s.hasError)return const Text('المحتوى غير متاح للمعاينة؛ يمكن إغلاق البلاغ دون حذف.');
    if(!s.hasData||!_server(s.data!.metadata))return const LinearProgressIndicator();
    if(!s.data!.exists)return const Text('المحتوى غير موجود أو حُذف سابقاً.');
    final text=s.data!.data()?['text'];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SelectableText(text is String?text:'محتوى غير معروف'),
      FilledButton.icon(onPressed:widget.busy?null:()=>widget.onRemove(s.data!.data()!),icon:const Icon(Icons.delete_outline),label:Text(widget.target.kind=='post'?'حذف المنشور':'حذف التعليق')),
    ]);
  });
}
String _date(dynamic value) => value is Timestamp ? value.toDate().toLocal().toString().split('.').first : 'تاريخ غير متاح';
class _DecisionLog extends StatefulWidget {
  const _DecisionLog();
  @override State<_DecisionLog> createState()=>_DecisionLogState();
}
class _DecisionLogState extends State<_DecisionLog> {
  late final _stream=_db.collection('vipAudienceModerationLogV1').orderBy('createdAt',descending:true).limit(50).snapshots(includeMetadataChanges:true);
  @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<_Data>>(stream:_stream,builder:(c,s){
    if(s.hasError)return _notice('تعذر عرض سجل القرارات.');
    if(!s.hasData||!_server(s.data!.metadata))return const Center(child:CircularProgressIndicator());
    if(s.data!.docs.isEmpty)return _notice('لا توجد قرارات مسجلة بعد.');
    return ListView(padding:const EdgeInsets.all(12),children:[const Padding(padding:EdgeInsets.all(8),child:Text('آخر 50 قراراً مسجلاً عبر هذه اللوحة.')),for(final doc in s.data!.docs) Card(child:ListTile(
      leading:Icon(doc.data()['action']=='removed'?Icons.delete_outline:Icons.check_circle_outline,color:_gold),
      title:Text('${doc.data()['kind']=='comment'?'تعليق':'منشور'} • ${doc.data()['action']=='removed'?'تم الحذف':'إغلاق دون حذف'}'),
      subtitle:Text('${_date(doc.data()['createdAt'])}\nالمشرف: ${doc.data()['reviewerUid']}'),isThreeLine:true,
    ))]);
  });
}
