import 'vip_aurora_luxury.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'vip_professions.dart';
import 'vip_member_social.dart';

// The short reference is display-only. Authentication and QR resolution use the exact UID.
String vipMemberNumber(String uid) {
  final h=sha256.convert(utf8.encode('MA-VIP-1:'+uid)).toString().substring(0,12).toUpperCase();
  return 'VIP-${h.substring(0,4)}-${h.substring(4,8)}-${h.substring(8)}';
}
final _uidPattern=RegExp(r'^[A-Za-z0-9_-]{1,128}$');
String? vipMemberLinkUid(Uri uri) {
  final uid=uri.queryParameters['member'];
  return uri.queryParametersAll['member']?.length==1 && uid!=null && _uidPattern.hasMatch(uid)?uid:null;
}
String vipMemberLink(String uid)=>Uri.https('mashaheerelarabvip-cell.github.io','/-MA-PRODUCTION/',{'member':uid}).toString();

class VipMemberLinkGate extends StatelessWidget {
  final String uid;
  final WidgetBuilder loginBuilder,homeBuilder;
  const VipMemberLinkGate({super.key,required this.uid,required this.loginBuilder,required this.homeBuilder});
  @override Widget build(BuildContext context)=>StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(c,s){
    if(s.connectionState==ConnectionState.waiting)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    final user=s.data;
    if(user==null || !user.emailVerified)return Scaffold(appBar:AppBar(title:const Text('بطاقة عضوية VIP')),
      body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('سجّل الدخول وأكد بريدك لعرض بطاقة العضو.',textAlign:TextAlign.center),
        FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:loginBuilder)),child:const Text('تسجيل الدخول')),
        TextButton(onPressed:()=>Navigator.pushReplacement(context,MaterialPageRoute(builder:homeBuilder)),child:const Text('الصفحة الرئيسية')),
      ]))));
    return VipMemberPage(uid:uid,homeBuilder:homeBuilder);
  });
}
const _gold=VipAuroraLuxury.gold;

DocumentReference<Map<String,dynamic>> _profile(String uid)=>FirebaseFirestore.instance.collection('vipMemberProfilesV1').doc(uid);

class VipMemberPage extends StatelessWidget {
  final String uid;
  final WidgetBuilder? homeBuilder;
  const VipMemberPage({super.key,required this.uid,this.homeBuilder});
  @override Widget build(BuildContext context){
    final mine=FirebaseAuth.instance.currentUser?.uid==uid;
    return Scaffold(appBar:AppBar(title:const Text('بطاقة العضوية VIP'),actions:[if(homeBuilder!=null)IconButton(tooltip:'الصفحة الرئيسية',icon:const Icon(Icons.home_outlined),onPressed:()=>Navigator.pushReplacement(context,MaterialPageRoute(builder:homeBuilder!)))]),
      body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream:FirebaseFirestore.instance.collection('chatProfiles').doc(uid).snapshots(),
        builder:(c,s){
          if(s.hasError)return const Center(child:Text('الملف متاح للأعضاء المقبولين فقط'));
          if(!s.hasData)return const Center(child:CircularProgressIndicator());
          final account=s.data?.data();
          final name=account?['name'] as String? ?? 'عضو VIP';
          final photo=account?['photo'];
          ImageProvider? image;
          if(photo is String && photo.isNotEmpty && photo.length<=40000){
            try{image=MemoryImage(base64Decode(photo));}catch(_){}
          }
          return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
            stream:_profile(uid).snapshots(),builder:(c,p){
              if(p.hasError)return const Center(child:Text('الملف المهني غير متاح حالياً'));
              if(!p.hasData)return const Center(child:CircularProgressIndicator());
              final d=p.data?.data()??<String,dynamic>{};
              final job=d['profession'] as String? ?? '';
              final fullName=d['fullName'] as String? ?? '';
              final position=d['position'] as String? ?? '';
              final bio=d['bio'] as String? ?? '';
              final region=d['region'] as String? ?? '';
              return ListView(padding:const EdgeInsets.all(20),children:[
                Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:480),
                  child:VipAuroraMemberCard(uid:uid,username:name,fullName:fullName,position:position,job:job,region:region,image:image,mine:mine))),
                const SizedBox(height:12),
                VipMemberSocialPanel(owner: uid, name: name, onOpenMember: (ctx, memberUid) =>
                  Navigator.push(ctx, MaterialPageRoute(builder: (_) => VipMemberPage(uid: memberUid, homeBuilder: homeBuilder)))),
                const SizedBox(height:20),
                if(bio.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
                  children:[const Text('نبذة عن العضو',style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text(bio)]))),
                if(job.isEmpty&&bio.isEmpty&&region.isEmpty&&fullName.isEmpty&&position.isEmpty)const Center(child:Text('لم يضف العضو معلومات مهنية بعد')),
                if(mine)...[const SizedBox(height:16),
                  FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_VipMemberEditor(uid:uid,data:d))),
                    icon:const Icon(Icons.edit),label:const Text('تعديل المعلومات المهنية')),
                  const Padding(padding:EdgeInsets.all(8),child:Text('اسم المستخدم والصورة من إعدادات حسابك. الاسم الكامل والصفة والبلد معلومات مهنية يضيفها العضو؛ لا تمنح أي صلاحيات. البطاقة مرئية للأعضاء المقبولين فقط.',textAlign:TextAlign.center)),
                ],
              ]);
            });
        }));
  }
}
// Premium Aurora styling: a lightweight, local gradient instead of remote assets.
class VipAuroraMemberCard extends StatelessWidget {
  final String uid,username,fullName,position,job,region;
  final ImageProvider? image;
  final bool mine;
  const VipAuroraMemberCard({super.key,required this.uid,required this.username,required this.fullName,required this.position,required this.job,required this.region,required this.image,required this.mine});
  @override Widget build(BuildContext context)=>Container(
    decoration:BoxDecoration(
      borderRadius:BorderRadius.circular(28),
      gradient:VipAuroraLuxury.goldGradient,
      boxShadow:const [BoxShadow(color:Color(0x55ab1745),blurRadius:28,spreadRadius:2),BoxShadow(color:Color(0x33ffd78a),blurRadius:14)]),
    padding:const EdgeInsets.all(1.5),
    child:ClipRRect(borderRadius:BorderRadius.circular(26),child:Stack(children:[
      const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
        begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:[Color(0xff65121c),Color(0xff32090e),Color(0xff100507),Color(0xff470c13)],
        stops:[0,.36,.72,1])))),
      const Positioned(top:-105,left:-100,child:IgnorePointer(child:DecoratedBox(
        decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[Color(0x70e53637),Color(0x33731d1c),Color(0x00731d1c)])),
        child:SizedBox(width:290,height:290)))),
      const Positioned(bottom:-100,right:-70,child:IgnorePointer(child:DecoratedBox(
        decoration:BoxDecoration(shape:BoxShape.circle,gradient:RadialGradient(colors:[Color(0x55db8b38),Color(0x337a2f20),Color(0x007a2f20)])),
        child:SizedBox(width:250,height:250)))),
      Padding(padding:const EdgeInsets.fromLTRB(22,20,22,18),child:Column(children:[
        const Icon(Icons.workspace_premium_rounded,color:Color(0xffffdd9b),size:34),
        const SizedBox(height:4),
        const Text('MA–PRODUCTION VIP',textDirection:TextDirection.ltr,textAlign:TextAlign.center,
          style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xffffe2a5),letterSpacing:2)),
        const Text('بطاقة العضوية المهنية',style:TextStyle(color:Color(0xffd7bca6),fontSize:13)),
        const SizedBox(height:8),
        Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0x88e5c477))),child:const Text('VIP MEMBER',textDirection:TextDirection.ltr,style:TextStyle(color:Color(0xffffdc96),fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.6))),
        const SizedBox(height:20),
        Container(padding:const EdgeInsets.all(3),decoration:const BoxDecoration(shape:BoxShape.circle,
          gradient:SweepGradient(colors:[Color(0xff73311a),Color(0xffffe8a3),Color(0xffb72c54),Color(0xffffd278),Color(0xff73311a)]),
          boxShadow:[BoxShadow(color:Color(0x77e04c79),blurRadius:18),BoxShadow(color:Color(0x44ffe1a0),blurRadius:8)]),
          child:CircleAvatar(radius:54,backgroundColor:const Color(0xff390d13),backgroundImage:image,
            onBackgroundImageError:image==null?null:(_,__) {},
            child:image==null?const Icon(Icons.person_outline,size:48,color:_gold):null)),
        const SizedBox(height:14),
        // The professional name is distinct from the existing account nickname.
        if(fullName.trim().isNotEmpty)Text(fullName,textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffffe9bd),fontSize:24,fontWeight:FontWeight.bold)),
        const SizedBox(height:5),
        const Text('اسم المستخدم',style:TextStyle(color:Color(0xffdbc5bf),fontSize:12)),
        Text(username,textAlign:TextAlign.center,style:TextStyle(color:const Color(0xffffe9bd),fontSize:fullName.trim().isEmpty?24:19,fontWeight:FontWeight.bold)),
        if(position.trim().isNotEmpty||job.trim().isNotEmpty)...[
          const SizedBox(height:10),
          const Text('الصفة المهنية',style:TextStyle(color:Color(0xffdbc5bf),fontSize:12)),
          Text(position.trim().isNotEmpty?position:job,textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffe1ccd3),fontSize:16)),
        ],
        if(region.trim().isNotEmpty)...[
          const SizedBox(height:12),
          const Text('البلد / المنطقة',style:TextStyle(color:Color(0xffdbc5bf),fontSize:12)),
          Row(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.public,color:_gold,size:16),const SizedBox(width:6),Flexible(child:Text(region,textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffffdc96),fontSize:16)))]),
        ],
        const SizedBox(height:18),
        const Divider(color:Color(0x66e5c477)),
        const SizedBox(height:10),
        const Text('رقم العضوية المختصر',style:TextStyle(fontSize:12,color:Color(0xffdbc5bf))),
        const SizedBox(height:5),
        SelectableText(vipMemberNumber(uid),textDirection:TextDirection.ltr,textAlign:TextAlign.center,
          style:const TextStyle(color:Color(0xffffdc96),fontSize:18,fontWeight:FontWeight.w700,letterSpacing:1.1)),
        const SizedBox(height:18),
        Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),
          border:Border.all(color:const Color(0xffffdfa4),width:2)),
          child:QrImageView(data:vipMemberLink(uid),version:QrVersions.auto,size:142,backgroundColor:Colors.white)),
        const SizedBox(height:8),
        const Text('امسح QR لعرض الملف المهني',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Color(0xffe1ccd3))),
        if(mine)TextButton.icon(onPressed:() async {
          await Clipboard.setData(ClipboardData(text:vipMemberLink(uid)));
          if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم نسخ رابط بطاقتك')));
        },icon:const Icon(Icons.copy),label:const Text('نسخ رابط البطاقة')),
      ]))
    ])));
}

class _VipMemberEditor extends StatefulWidget {
  final String uid;
  final Map<String,dynamic> data;
  const _VipMemberEditor({required this.uid,required this.data});
  @override State<_VipMemberEditor> createState()=>_VipMemberEditorState();
}
class _VipMemberEditorState extends State<_VipMemberEditor> {
  late String profession;
  late final TextEditingController bio,region,fullName,position;
  bool busy=false;
  String status='';
  @override void initState(){super.initState();
    final initial=widget.data['profession'] as String? ?? '';
    profession=vipProfessions.contains(initial)?initial:'';
    bio=TextEditingController(text:widget.data['bio'] as String? ?? '');
    region=TextEditingController(text:widget.data['region'] as String? ?? '');
    fullName=TextEditingController(text:widget.data['fullName'] as String? ?? '');
    position=TextEditingController(text:widget.data['position'] as String? ?? '');
  }
  @override void dispose(){bio.dispose();region.dispose();fullName.dispose();position.dispose();super.dispose();}
  Future<void> save() async {
    if(busy||FirebaseAuth.instance.currentUser?.uid!=widget.uid)return;
    final description=bio.text.trim(),area=region.text.trim(),realName=fullName.text.trim(),title=position.text.trim();
    if(description.length>500||area.length>80||realName.length>80||title.length>120){setState(()=>status='تجاوزت المعلومات الحد المسموح.');return;}
    setState(()=>busy=true);
    try{
      await _profile(widget.uid).set({'profession':profession,'bio':description,'region':area,
        'fullName':realName,'position':title,'updatedAt':FieldValue.serverTimestamp()});
      if(mounted)Navigator.pop(context);
    }catch(_){if(mounted)setState(()=>status='تعذر حفظ المعلومات. تحقق من الصلاحيات.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('تعديل المعلومات المهنية')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      const Text('المعلومات اختيارية وتظهر للأعضاء المقبولين. الصفة وصف مهني وليست صلاحية أو شارة موثقة. لا تدخل بيانات اتصال أو عنواناً خاصاً.'),
      const SizedBox(height:14),
      TextField(controller:fullName,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'الاسم الكامل (اختياري)')),
      TextField(controller:position,maxLength:120,enabled:!busy,decoration:const InputDecoration(labelText:'الصفة المهنية (اختياري)')),
      DropdownButtonFormField<String>(value:profession,isExpanded:true,decoration:const InputDecoration(labelText:'الاختصاص'),
        items:[const DropdownMenuItem(value:'',child:Text('لم أحدد')),for(final p in vipProfessions)DropdownMenuItem(value:p,child:Text(p))],
        onChanged:busy?null:(v)=>setState(()=>profession=v??'')),
      TextField(controller:region,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'البلد / المنطقة العامة (اختياري)')),
      TextField(controller:bio,maxLength:500,maxLines:5,enabled:!busy,decoration:const InputDecoration(labelText:'نبذة عن الخبرة والأعمال')),
      FilledButton(onPressed:busy?null:save,child:const Text('حفظ المعلومات')),
      if(busy)const LinearProgressIndicator(),Text(status),
    ]));
}
