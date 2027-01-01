import 'vip_aurora_luxury.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_admission_policy.dart';
import 'vip_professions.dart';
import 'vip_professional_rooms.dart';

const _gold=VipAuroraLuxury.gold;
final _db=FirebaseFirestore.instance;
DocumentReference<Map<String,dynamic>> _request(String uid)=>_db.collection('vipAdmissionRequestsV1').doc(uid);
DocumentReference<Map<String,dynamic>> _access(String uid)=>_db.collection('chatAccess').doc(uid);
bool _authoritative(DocumentSnapshot<Map<String,dynamic>>? doc)=>doc!=null&&!doc.metadata.isFromCache&&!doc.metadata.hasPendingWrites;


Stream<QuerySnapshot<Map<String,dynamic>>> _pendingRequests() => _db
    .collection('vipAdmissionRequestsV1').where('state',isEqualTo:'pending')
    .limit(50).snapshots(includeMetadataChanges:true);

/// Visible only when the server confirms this user's admin document and
/// authorizes the pending requests query. No new Firestore permissions.
class VipAdmissionAdminEntry extends StatefulWidget {
  final String uid;
  const VipAdmissionAdminEntry({super.key,required this.uid});
  @override State<VipAdmissionAdminEntry> createState()=>_VipAdmissionAdminEntryState();
}
class _VipAdmissionAdminEntryState extends State<VipAdmissionAdminEntry> {
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _admin;
  late Stream<QuerySnapshot<Map<String,dynamic>>> _pending;
  void _bind() {
    _admin = _db.collection('chatAdmins').doc(widget.uid).snapshots(includeMetadataChanges:true);
    _pending = _pendingRequests();
  }
  @override void initState(){super.initState();_bind();}
  @override void didUpdateWidget(covariant VipAdmissionAdminEntry oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.uid!=widget.uid)_bind();
  }
  @override Widget build(BuildContext context) {
    final user=FirebaseAuth.instance.currentUser;
    if(user?.uid!=widget.uid || user?.emailVerified!=true)return const SizedBox.shrink();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      VipProfessionalRoomsEntry(uid:widget.uid),
      StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(key:ValueKey('admin:${widget.uid}'),stream:_admin,builder:(c,a){
      if(a.hasError||!_authoritative(a.data)||a.data!.data()?['enabled']!=true)return const SizedBox.shrink();
      return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(key:ValueKey('pending:${widget.uid}'),stream:_pending,builder:(c,p){
        if(p.hasError||!p.hasData||p.data!.metadata.isFromCache||p.data!.metadata.hasPendingWrites)return const SizedBox.shrink();
        return VipAdmissionAdminTile(pendingCount:p.data!.docs.length,
          onOpen:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const VipAdmissionReviewPage())));
      });
    }),
    ]);
  }
}

class VipAdmissionAdminTile extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onOpen;
  const VipAdmissionAdminTile({super.key,required this.pendingCount,required this.onOpen});
  @override Widget build(BuildContext context)=>Card(child:Padding(
    padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        const Icon(Icons.admin_panel_settings_outlined,color:_gold,size:25),
        const SizedBox(width:8),
        const Expanded(child:Text('إدارة العضوية',style:TextStyle(color:_gold,fontSize:17,fontWeight:FontWeight.bold))),
        if(pendingCount>0)Container(
          padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
          decoration:BoxDecoration(color:VipAuroraLuxury.red,borderRadius:BorderRadius.circular(20)),
          child:Text(pendingCount>=50?'50+':'$pendingCount',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
        ),
      ]),
      const SizedBox(height:6),
      Text(pendingCount==0?'لا توجد طلبات جديدة.':pendingCount>=50?'50 طلباً أو أكثر بانتظار الموافقة.':'$pendingCount طلب بانتظار الموافقة.',textAlign:TextAlign.start),
      const SizedBox(height:8),
      FilledButton.icon(onPressed:onOpen,icon:const Icon(Icons.how_to_reg),label:const Text('قبول طلبات العضوية')),
    ]),
  ));
}

class VipAdmissionReviewActions extends StatelessWidget {
  final VoidCallback? onAccept,onReject;
  final bool working;
  const VipAdmissionReviewActions({super.key,required this.onAccept,required this.onReject,this.working=false});
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(working)const Padding(padding:EdgeInsets.only(bottom:8),child:LinearProgressIndicator()),
    FilledButton.icon(onPressed:onAccept,icon:const Icon(Icons.how_to_reg),label:const Text('قبول العضوية وتفعيلها')),
    const SizedBox(height:5),
    OutlinedButton(onPressed:onReject,child:const Text('رفض الطلب')),
  ]);
}

class VipAdmissionPage extends StatelessWidget{
  final WidgetBuilder? loginBuilder;
  const VipAdmissionPage({super.key,this.loginBuilder});
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('طلبات الانتساب VIP')),
    body:StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(c,s){
      if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      final u=s.data;
      if(u==null||!u.emailVerified||u.email==null||u.email!.isEmpty)return Center(child:Padding(
        padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
          const Icon(Icons.verified_user_outlined,color:_gold,size:48),
          const SizedBox(height:12),const Text('سجّل الدخول وأكّد بريدك الإلكتروني قبل إرسال طلب الانتساب.',textAlign:TextAlign.center),
          if(loginBuilder!=null)FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:loginBuilder!)),child:const Text('فتح حسابي')),
        ])));
      return _AdmissionMember(key:ValueKey(u.uid),user:u);
    }),
  );
}

class _AdmissionMember extends StatefulWidget{
  final User user;
  const _AdmissionMember({super.key,required this.user});
  @override State<_AdmissionMember> createState()=>_AdmissionMemberState();
}
class _AdmissionMemberState extends State<_AdmissionMember>{
  late final TextEditingController name,region,bio;
  late final access=_access(widget.user.uid).snapshots(includeMetadataChanges:true);
  late final admin=_db.collection('chatAdmins').doc(widget.user.uid).snapshots(includeMetadataChanges:true);
  late final sanction=_db.collection('chatSanctions').doc(widget.user.uid).snapshots(includeMetadataChanges:true);
  late final request=_request(widget.user.uid).snapshots(includeMetadataChanges:true);
  String profession='',message='';
  bool busy=false,consent=false;
  @override void initState(){
    super.initState();
    final n=(widget.user.displayName??'').trim();
    name=TextEditingController(text:n.length<=80?n:'');
    region=TextEditingController();bio=TextEditingController();
  }
  @override void dispose(){name.dispose();region.dispose();bio.dispose();super.dispose();}
  Future<void> submit()async{
    final u=FirebaseAuth.instance.currentUser;
    if(busy||u?.uid!=widget.user.uid||u?.emailVerified!=true)return;
    final n=name.text.trim(),r=region.text.trim(),b=bio.text.trim(),e=u!.email??'';
    if(!VipAdmissionPolicy.valid(name:n,email:e,profession:profession,region:r,bio:b,consent:consent)){
      setState(()=>message='أكمل الاسم والمهنة والبلد والموافقة على المراجعة.');
      return;
    }
    setState((){busy=true;message='';});
    try{
      await u.getIdToken(true);
      final previous=await _request(u.uid).get(const GetOptions(source:Source.server));
      final status=previous.data()?['state'] as String?;
      final reviewed=(previous.data()?['reviewedAt'] as Timestamp?)?.toDate();
      final a=await _access(u.uid).get(const GetOptions(source:Source.server));
      if(!VipAdmissionPolicy.mayApply(admitted:a.data()?['enabled']==true,status:status,reviewedAt:reviewed,now:DateTime.now()))throw StateError('not allowed');
      await _request(u.uid).set({'uid':u.uid,'name':n,'email':e,'profession':profession,
        'region':r,'bio':b,'consent':true,'state':'pending','createdAt':FieldValue.serverTimestamp(),'reviewedAt':null}).timeout(const Duration(seconds:20));
      if(mounted)setState(()=>message='تم إرسال طلبك. راجع هذه الصفحة لمعرفة القرار.');
    }catch(_){if(mounted)setState(()=>message='تعذّر تأكيد إرسال الطلب. حدّث الصفحة وتحقق من الاتصال أو الصلاحيات.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Widget card(Widget child)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:child));
  Widget form()=>card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('نموذج طلب الانتساب',style:TextStyle(fontSize:22,color:_gold,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),
    const Text('هذه المعلومات لا تظهر في الدليل العام أو الشات. تصل إلى لوحة الإدارة فقط. لا تضع كلمة مرور أو رقم هوية أو معلومات مالية.'),
    const SizedBox(height:10),
    TextField(controller:name,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'الاسم الكامل')),
    ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.verified,color:_gold),title:const Text('البريد المؤكد'),subtitle:Text(widget.user.email??'',textDirection:TextDirection.ltr)),
    DropdownButtonFormField<String>(value:profession.isEmpty?null:profession,isExpanded:true,
      decoration:const InputDecoration(labelText:'مجال العمل / المهنة'),
      items:vipProfessions.map((p)=>DropdownMenuItem(value:p,child:Text(p,overflow:TextOverflow.ellipsis))).toList(),
      onChanged:busy?null:(v)=>setState(()=>profession=v??'')),
    TextField(controller:region,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'البلد / المنطقة العامة')),
    TextField(controller:bio,maxLength:500,maxLines:4,enabled:!busy,decoration:const InputDecoration(labelText:'نبذة عن الخبرة والأعمال (اختياري)')),
    CheckboxListTile(value:consent,controlAffinity:ListTileControlAffinity.leading,
      title:const Text('أوافق على مراجعة الإدارة لهذه المعلومات لغرض تقييم طلب العضوية.'),
      onChanged:busy?null:(v)=>setState(()=>consent=v??false)),
    FilledButton.icon(onPressed:busy||!consent?null:submit,icon:const Icon(Icons.send),label:const Text('إرسال طلب الانتساب')),
    if(busy)const LinearProgressIndicator(),
  ]));
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:access,builder:(c,a){
    if(a.hasError)return const Center(child:Text('تعذّر التحقق من صلاحية العضوية.'));
    if(!_authoritative(a.data))return const Center(child:Text('بانتظار اتصال آمن للتحقق من العضوية…'));
    final admitted=a.data!.data()?['enabled']==true;
    return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:sanction,builder:(c,s){
      if(s.hasError)return const Center(child:Text('تعذّر التحقق من حالة الحساب.'));
      if(!_authoritative(s.data))return const Center(child:CircularProgressIndicator());
      final restricted=s.data!.exists;
      return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:admin,builder:(c,m){
        if(m.hasError)return const Center(child:Text('تعذّر التحقق من الصلاحيات.'));
        if(!_authoritative(m.data))return const Center(child:CircularProgressIndicator());
        final moderator=admitted&&!restricted&&m.data!.data()?['enabled']==true;
        return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:ListView(padding:const EdgeInsets.all(16),children:[
          card(Column(children:[
            const Icon(Icons.workspace_premium_rounded,size:48,color:_gold),
            const SizedBox(height:8),
            Text(restricted?'هذا الحساب مقيّد حالياً':admitted?'عضويتك مفعّلة':'طلب انتساب مشاهير العرب',style:const TextStyle(color:_gold,fontSize:23,fontWeight:FontWeight.bold),textAlign:TextAlign.center),
            Text(restricted?'تواصل مع الإدارة لمراجعة الحالة.':admitted?'لديك إذن الدخول إلى مجتمع الأعضاء.':'الانتساب إلى المجتمع يتطلب موافقة الإدارة؛ لا يوجد دفع من هذه الصفحة.',textAlign:TextAlign.center),
          ])),
          if(admitted&&!restricted)FilledButton.icon(
            onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const VipProfessionalRoomsPage())),
            icon:const Icon(Icons.groups_rounded),label:const Text('الغرف المهنية الذكية')),
          if(moderator)FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const VipAdmissionReviewPage())),
            icon:const Icon(Icons.admin_panel_settings_outlined),label:const Text('لوحة الإدارة • طلبات الانتساب')),
          if(!admitted&&!restricted)StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:request,builder:(c,r){
            if(r.hasError)return card(const Text('نظام الطلبات غير متاح حالياً. تواصل مع الإدارة.'));
            if(!_authoritative(r.data))return const LinearProgressIndicator();
            final d=r.data!.data(),status=d?['state'] as String?;
            final reviewed=(d?['reviewedAt'] as Timestamp?)?.toDate();
            final apply=VipAdmissionPolicy.mayApply(admitted:admitted,status:status,reviewedAt:reviewed,now:DateTime.now());
            if(apply)return form();
            return card(Column(children:[
              Icon(status=='pending'?Icons.hourglass_top:Icons.info_outline,color:_gold,size:36),
              const SizedBox(height:8),Text(VipAdmissionPolicy.label(status),style:const TextStyle(fontSize:19,color:_gold)),
              if(d!=null)Text('${d['name']} • ${d['profession']}',textAlign:TextAlign.center),
              if(status=='pending')const Text('ستظهر النتيجة هنا عند مراجعة الإدارة.'),
              if(status=='rejected')const Text('يمكن إرسال طلب جديد بعد مرور 7 أيام على القرار.'),
              if(status=='approved')const Text('الإذن غير نشط حالياً. تواصل مع الإدارة.'),
            ]));
          }),
          if(message.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(message,textAlign:TextAlign.center,style:const TextStyle(color:_gold))),
        ])));
      });
    });
  });
}

class VipAdmissionReviewPage extends StatefulWidget{
  const VipAdmissionReviewPage({super.key});
  @override State<VipAdmissionReviewPage> createState()=>_VipAdmissionReviewPageState();
}
class _VipAdmissionReviewPageState extends State<VipAdmissionReviewPage>{
  late final query=_pendingRequests();
  String? busyUid;
  String notice='';
  Future<void> review(QueryDocumentSnapshot<Map<String,dynamic>> doc,bool approve)async{
    final user=FirebaseAuth.instance.currentUser;
    if(busyUid!=null||user==null||!user.emailVerified||user.uid==doc.id)return;
    final d=doc.data();
    if(d['state']!='pending')return;
    setState((){busyUid=doc.id;notice='';});
    try{
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:Text(approve?'قبول العضوية وتفعيلها؟':'رفض الانتساب؟'),
        content:Text(approve?'سيتم السماح لـ ${d['name']} بالدخول إلى مجتمع الأعضاء والشات والألعاب المعتمدة. لا تمنحه صلاحيات الإدارة أو العضوية المدفوعة.':'سيظهر القرار لصاحب الطلب دون إلغاء أي صلاحية موجودة.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('رجوع')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(approve?'تأكيد القبول':'رفض'))],
      ));
      if(ok!=true||!mounted||FirebaseAuth.instance.currentUser?.uid!=user.uid)return;
      final batch=_db.batch();
      batch.update(doc.reference,{'state':approve?'approved':'rejected','reviewedAt':FieldValue.serverTimestamp()});
      if(approve)batch.set(_access(doc.id),{'enabled':true},SetOptions(merge:true));
      await batch.commit().timeout(const Duration(seconds:20));
      if(mounted)setState(()=>notice=approve?'تم قبول العضوية وتفعيل الدخول إلى المجتمع.':'تم رفض الطلب.');
    }catch(_){if(mounted)setState(()=>notice='تعذّر تأكيد القرار. ربما عولج الطلب مسبقاً أو تغيرت الصلاحيات. حدّث الصفحة.');}
    finally{if(mounted)setState(()=>busyUid=null);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('إدارة طلبات الانتساب')),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:query,builder:(c,s){
      if(s.hasError)return const Center(child:Text('لا تتوفر صلاحية مراجعة الطلبات.'));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      final data=s.data!;
      if(data.metadata.isFromCache||data.metadata.hasPendingWrites)return const Center(child:Text('بانتظار الاتصال بالخادم للتحقق من الطلبات…'));
      final docs=data.docs.toList()..sort((a,b){
        final x=a.data()['createdAt'] as Timestamp?,y=b.data()['createdAt'] as Timestamp?;
        return (x?.millisecondsSinceEpoch??0).compareTo(y?.millisecondsSinceEpoch??0);
      });
      return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:640),child:ListView(padding:const EdgeInsets.all(14),children:[
        const Text('الطلبات قيد المراجعة',style:TextStyle(color:_gold,fontSize:24,fontWeight:FontWeight.bold),textAlign:TextAlign.center),
        const Text('معلومات خاصة بالإدارة. لا تشارك بيانات المتقدمين خارج المراجعة.',textAlign:TextAlign.center),
        if(notice.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(notice,style:const TextStyle(color:_gold))),
        if(docs.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('لا توجد طلبات جديدة.',textAlign:TextAlign.center)),
        if(docs.length==50)const Text('تُعرض حتى 50 طلباً؛ تظهر الطلبات الأخرى بعد معالجة المعروضة.',textAlign:TextAlign.center),
        for(final doc in docs)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(doc.data()['name'] as String? ??'عضو',style:const TextStyle(color:_gold,fontSize:20,fontWeight:FontWeight.bold)),
          Text(doc.data()['email'] as String? ??'',textDirection:TextDirection.ltr),
          Text('${doc.data()['profession']} • ${doc.data()['region']}'),
          if((doc.data()['bio'] as String? ??'').isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(doc.data()['bio'] as String)),
          const SizedBox(height:8),
          VipAdmissionReviewActions(working:busyUid==doc.id,
            onAccept:busyUid!=null?null:()=>review(doc,true),
            onReject:busyUid!=null?null:()=>review(doc,false)),
        ]))),
      ])));
    }),
  );
}
