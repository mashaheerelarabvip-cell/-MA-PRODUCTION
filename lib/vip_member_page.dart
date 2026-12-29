import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
const _gold=Color(0xffe5c477);
const _professions=[
  'موسيقيون','ممثلون','رجال وسيدات الأعمال','ستاند أب كوميدي','موزعون موسيقيون',
  'شعراء وملحنون','محاسبون','مهندسو الصوت','تجميل','مطاعم وصالات',
  'رعاة وإعلانات','بنوك','مراكز خيرية','تأجير سيارات ومرافقة','تجار الذهب',
  'بناء ومشاريع','صوتيات واستديوهات','مصورون وإعلاميون','خبراء سوشيال ميديا',
  'ديكور','إضاءة وكليبات','برامج وموظفو التلفزيون','دراما وسينما وتلفزيون','أخرى'
];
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
              final bio=d['bio'] as String? ?? '';
              final region=d['region'] as String? ?? '';
              return ListView(padding:const EdgeInsets.all(20),children:[
                Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(
                  gradient:const LinearGradient(colors:[Color(0xff4b0b1b),Color(0xff14090e)]),
                  border:Border.all(color:_gold,width:1.4),borderRadius:BorderRadius.circular(20)),
                  child:Column(children:[
                    const Text('بطاقة تعريف مهنية VIP',style:TextStyle(color:_gold,fontSize:18,fontWeight:FontWeight.bold)),
                    const SizedBox(height:16),
                    CircleAvatar(radius:56,backgroundImage:image,
                      onBackgroundImageError:image==null?null:(_,__) {},
                      child:image==null?const Icon(Icons.person_outline,size:48,color:_gold):null),
                    const SizedBox(height:12),
                    Text(name,textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:24,fontWeight:FontWeight.bold)),
                    if(job.isNotEmpty)Text(job,textAlign:TextAlign.center,style:const TextStyle(fontSize:17)),
                    const SizedBox(height:14),
                    const Text('رقم تعريفي مختصر'),
                    SelectableText(vipMemberNumber(uid),textDirection:TextDirection.ltr,style:const TextStyle(color:_gold,fontSize:19,letterSpacing:1)),
                    const SizedBox(height:14),
                    QrImageView(data:vipMemberLink(uid),version:QrVersions.auto,size:156,backgroundColor:Colors.white),
                    const SizedBox(height:8),
                    const Text('امسح QR لفتح الملف المهني للأعضاء المقبولين فقط',textAlign:TextAlign.center,style:TextStyle(fontSize:12)),
                    if(mine)TextButton.icon(onPressed:() async {
                      await Clipboard.setData(ClipboardData(text:vipMemberLink(uid)));
                      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم نسخ رابط بطاقتك')));
                    },icon:const Icon(Icons.copy),label:const Text('نسخ رابط البطاقة')),
                  ])),
                const SizedBox(height:20),
                if(region.isNotEmpty)ListTile(leading:const Icon(Icons.public,color:_gold),title:const Text('البلد / المنطقة'),subtitle:Text(region)),
                if(bio.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
                  children:[const Text('نبذة عن العضو',style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),const SizedBox(height:6),Text(bio)]))),
                if(job.isEmpty&&bio.isEmpty&&region.isEmpty)const Center(child:Text('لم يضف العضو معلومات مهنية بعد')),
                if(mine)...[const SizedBox(height:16),
                  FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_VipMemberEditor(uid:uid,data:d))),
                    icon:const Icon(Icons.edit),label:const Text('تعديل المعلومات المهنية')),
                  const Padding(padding:EdgeInsets.all(8),child:Text('الاسم والصورة من إعدادات حسابك. معلومات هذه الصفحة مرئية للأعضاء المقبولين فقط.',textAlign:TextAlign.center)),
                ],
              ]);
            });
        }));
  }
}
class _VipMemberEditor extends StatefulWidget {
  final String uid;
  final Map<String,dynamic> data;
  const _VipMemberEditor({required this.uid,required this.data});
  @override State<_VipMemberEditor> createState()=>_VipMemberEditorState();
}
class _VipMemberEditorState extends State<_VipMemberEditor> {
  late String profession;
  late final TextEditingController bio,region;
  bool busy=false;
  String status='';
  @override void initState(){super.initState();
    final initial=widget.data['profession'] as String? ?? '';
    profession=_professions.contains(initial)?initial:'';
    bio=TextEditingController(text:widget.data['bio'] as String? ?? '');
    region=TextEditingController(text:widget.data['region'] as String? ?? '');
  }
  @override void dispose(){bio.dispose();region.dispose();super.dispose();}
  Future<void> save() async {
    if(busy||FirebaseAuth.instance.currentUser?.uid!=widget.uid)return;
    final description=bio.text.trim(),area=region.text.trim();
    if(description.length>500||area.length>80)return;
    setState(()=>busy=true);
    try{
      await _profile(widget.uid).set({'profession':profession,'bio':description,'region':area,
        'updatedAt':FieldValue.serverTimestamp()});
      if(mounted)Navigator.pop(context);
    }catch(_){if(mounted)setState(()=>status='تعذر حفظ المعلومات. تحقق من الصلاحيات.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('تعديل المعلومات المهنية')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      const Text('المعلومات اختيارية. لا تكتب بريدك الإلكتروني أو رقم هاتفك أو عنوان منزلك؛ هذه الصفحة مرئية للأعضاء المقبولين.'),
      const SizedBox(height:14),
      DropdownButtonFormField<String>(value:profession,isExpanded:true,decoration:const InputDecoration(labelText:'الاختصاص'),
        items:[const DropdownMenuItem(value:'',child:Text('لم أحدد')),for(final p in _professions)DropdownMenuItem(value:p,child:Text(p))],
        onChanged:busy?null:(v)=>setState(()=>profession=v??'')),
      TextField(controller:region,maxLength:80,enabled:!busy,decoration:const InputDecoration(labelText:'البلد / المنطقة العامة (اختياري)')),
      TextField(controller:bio,maxLength:500,maxLines:5,enabled:!busy,decoration:const InputDecoration(labelText:'نبذة عن الخبرة والأعمال')),
      FilledButton(onPressed:busy?null:save,child:const Text('حفظ المعلومات')),
      if(busy)const LinearProgressIndicator(),Text(status),
    ]));
}
