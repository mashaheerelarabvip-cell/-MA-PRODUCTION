import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'vip_admin_access.dart';
import 'vip_audience_moderation.dart';
import 'vip_aurora_luxury.dart';
import 'vip_professional_rooms.dart';

const _gold=VipAuroraLuxury.gold;
typedef _Data=Map<String,dynamic>;

/// Counts are capped at 50: neither an unverified cache nor a failed read is zero.
String vipAdminCountLabel(int? count,{required bool confirmed,bool failed=false}) {
  if(failed)return 'غير متاح';
  if(!confirmed||count==null||count<0)return '—';
  return count>=50?'50+':'$count';
}

class VipAdministrationDashboard extends StatelessWidget {
  final String uid;
  final WidgetBuilder admissionBuilder;
  const VipAdministrationDashboard({super.key,required this.uid,required this.admissionBuilder});
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('مركز الإدارة')),
    body:VipAdminAccessBoundary(uid:uid,builder:(_)=>_DashboardBody(uid:uid,admissionBuilder:admissionBuilder)),
  );
}
class _DashboardBody extends StatefulWidget {
  final String uid;
  final WidgetBuilder admissionBuilder;
  const _DashboardBody({required this.uid,required this.admissionBuilder});
  @override State<_DashboardBody> createState()=>_DashboardBodyState();
}
class _DashboardBodyState extends State<_DashboardBody> {
  late final _db=FirebaseFirestore.instance;
  Stream<QuerySnapshot<_Data>> limited(Query<_Data> q)=>q.limit(50).snapshots(includeMetadataChanges:true);
  late final _pending=limited(_db.collection('vipAdmissionRequestsV1').where('state',isEqualTo:'pending'));
  late final _posts=limited(_db.collection('vipAudienceReportsV1'));
  late final _comments=limited(_db.collection('vipAudienceCommentReportsV1'));
  Widget count(Stream<QuerySnapshot<_Data>> stream,Widget Function(String) next)=>StreamBuilder<QuerySnapshot<_Data>>(stream:stream,builder:(c,s) {
    final data=s.data;
    return next(vipAdminCountLabel(data?.size,confirmed:data!=null&&!data.metadata.isFromCache&&!data.metadata.hasPendingWrites,failed:s.hasError));
  });
  void open(WidgetBuilder page) {
    Navigator.push(context,MaterialPageRoute(builder:(_)=>VipAdminAccessBoundary(uid:widget.uid,standaloneRoute:true,builder:page)));
  }
  @override Widget build(BuildContext context)=>count(_pending,(pending)=>count(_posts,(posts)=>count(_comments,(comments)=>
    VipAdminDashboardContent(pending:pending,postReports:posts,commentReports:comments,
      onAdmission:()=>open(widget.admissionBuilder),
      onRooms:()=>open((_)=>VipProfessionalRoomAdminDirectory(uid:widget.uid)),
      onAudience:()=>open((_)=>const VipAudienceModerationPage()),
    ))));
}

/// A presentation-only widget: callbacks are supplied by the gated route.
class VipAdminDashboardContent extends StatelessWidget {
  final String pending,postReports,commentReports;
  final VoidCallback onAdmission,onRooms,onAudience;
  const VipAdminDashboardContent({super.key,required this.pending,required this.postReports,required this.commentReports,
    required this.onAdmission,required this.onRooms,required this.onAudience});
  Widget metric(String name,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
    Expanded(child:Text(name)),const SizedBox(width:10),
    Text(value,style:const TextStyle(fontWeight:FontWeight.w800,color:_gold,fontSize:17)),
  ]));
  Widget section({required IconData icon,required String title,required String detail,required List<Widget> metrics,required String button,required VoidCallback action})=>
    Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[Icon(icon,color:_gold,size:28),const SizedBox(width:10),
        Expanded(child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:_gold)))]),
      const SizedBox(height:8),Text(detail),
      if(metrics.isNotEmpty) ...[const Divider(height:24),...metrics],
      const SizedBox(height:16),FilledButton(onPressed:action,child:Text(button,textAlign:TextAlign.center)),
    ])));
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(c,constraints){
    final cards=[
      section(icon:Icons.verified_user_outlined,title:'العضوية الرسمية',detail:'مراجعة طلبات الانتساب والقبول أو الرفض.',
        metrics:[metric('طلبات قيد المراجعة',pending)],button:'فتح طلبات الانتساب',action:onAdmission),
      section(icon:Icons.meeting_room_outlined,title:'الغرف المهنية',detail:'إدارة اختصاصات الأعضاء وطلبات دخول الغرف.',
        metrics:const [],button:'فتح إدارة الغرف',action:onRooms),
      section(icon:Icons.shield_outlined,title:'مجتمع الجمهور',detail:'مراجعة المنشورات والتعليقات وسجل القرارات.',
        metrics:[metric('بلاغات المنشورات',postReports),metric('بلاغات التعليقات',commentReports)],button:'فتح إدارة البلاغات',action:onAudience),
    ];
    return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:960),child:ListView(padding:const EdgeInsets.all(16),children:[
      Text('إدارة مجتمع مشاهير العرب VIP',style:Theme.of(context).textTheme.headlineSmall?.copyWith(color:_gold,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),const Text('مسارات مستقلة • لا يمنح قبول العضوية أو دخول الغرف صلاحية الإدارة.'),
      const SizedBox(height:16),
      if(constraints.maxWidth>=740)
        LayoutBuilder(builder:(c,inner)=>Wrap(spacing:12,runSpacing:12,children:[for(final card in cards)SizedBox(width:(inner.maxWidth-12)/2,child:card)]))
      else ...cards,
      const SizedBox(height:8),
      const Text('الأعداد من الخادم؛ 50+ تعني 50 حالة أو أكثر. — تعني انتظار التحقق.',textAlign:TextAlign.center,style:TextStyle(fontSize:12)),
    ])));
  });
}
