import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_photo_editor.dart';

const _gold = Color(0xffe5c477);
const _requests = 'chatPhotoRequestsV1';
const _messages = 'chatMessages';

DocumentReference<Map<String,dynamic>> _request(String uid) =>
    FirebaseFirestore.instance.collection(_requests).doc(uid);

Future<bool> _confirm(BuildContext context,String title,String detail) async =>
    await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),
      content:Text(detail),actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد')),
      ]))??false;

Uint8List? _safeBytes(dynamic value) {
  if(value is! String || value.length>vipChatPhotoLimit || !value.startsWith('/9j/')) return null;
  try{return base64Decode(value);}catch(_){return null;}
}

Widget _image(dynamic value,{double height=180}) {
  final bytes=_safeBytes(value);
  if(bytes==null)return const Text('الصورة غير متاحة');
  return ConstrainedBox(constraints:BoxConstraints(maxHeight:height,maxWidth:320),
    child:Image.memory(bytes,fit:BoxFit.contain,
      errorBuilder:(_,__,___)=>const Text('الصورة غير صالحة')));
}

class VipChatPhotoControls extends StatefulWidget {
  final String uid;
  final bool disabled;
  const VipChatPhotoControls({super.key,required this.uid,this.disabled=false});
  @override State<VipChatPhotoControls> createState()=>_VipChatPhotoControlsState();
}

class _VipChatPhotoControlsState extends State<VipChatPhotoControls> {
  bool busy=false;
  void notice(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<void> choose() async {
    if(busy||widget.disabled)return;
    setState(()=>busy=true);
    try{
      final src=await pickVipPhoto();
      if(!mounted||src==null)return;
      final image=encodeChatPhoto(src);
      String caption='';
      final accepted=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:const Text('إرسال صورة للمراجعة'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          _image(image,height:240),
          TextField(maxLength:300,maxLines:2,onChanged:(v)=>caption=v.trim(),
            decoration:const InputDecoration(labelText:'وصف الصورة (اختياري)')),
          const Text('بالمتابعة تؤكد امتلاك حق مشاركة الصورة. لن تظهر للأعضاء قبل موافقة الإدارة، ويمكن للأعضاء حفظها بعد النشر.'),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('إرسال للمراجعة'))],
      ))??false;
      if(!mounted||!accepted||FirebaseAuth.instance.currentUser?.uid!=widget.uid)return;
      final db=FirebaseFirestore.instance;
      final ref=_request(widget.uid);
      final id=db.collection(_messages).doc().id;
      await ref.set({'uid':widget.uid,'id':id,'caption':caption.isEmpty?'🖼️ صورة':caption,
        'image':image,'state':'pending','createdAt':FieldValue.serverTimestamp(),'reviewedAt':null});
      notice('أرسلت الصورة للإدارة');
    } on FormatException catch(e){notice(e.message);}
      catch(_){notice('تعذر إرسال الصورة. تحقق من الصلاحيات أو من وجود صورة قيد المراجعة.');}
    finally{if(mounted)setState(()=>busy=false);}
  }

  Future<void> cancel(String id) async {
    if(busy||!await _confirm(context,'إلغاء الصورة؟','سيتم حذف الصورة المعلّقة، ويمكنك إرسال صورة أخرى.'))return;
    if(!mounted||FirebaseAuth.instance.currentUser?.uid!=widget.uid)return;
    setState(()=>busy=true);
    try{
      final ref=_request(widget.uid);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final current=(await tx.get(ref)).data();
        if(current==null||current['state']!='pending'||current['id']!=id)throw StateError('stale request');
        tx.update(ref,{'state':'cancelled','image':'','reviewedAt':FieldValue.serverTimestamp()});
      });notice('ألغيت الصورة');
    }
    catch(_){notice('تعذر الإلغاء، ربما راجعت الإدارة الصورة');}
    finally{if(mounted)setState(()=>busy=false);}
  }

  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:_request(widget.uid).snapshots(),builder:(c,s){
      if(s.hasError)return const Text('إرسال الصور غير متاح حالياً',style:TextStyle(fontSize:12));
      final state=s.data?.data()?['state'];
      return Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:6,children:[
        TextButton.icon(onPressed:busy||widget.disabled||!s.hasData||state=='pending'?null:choose,
          icon:const Icon(Icons.add_photo_alternate_outlined,color:_gold),label:const Text('صورة للمراجعة')),
        if(state=='pending')...[
          const Text('بانتظار الإدارة',style:TextStyle(color:_gold,fontSize:12)),
          TextButton(onPressed:busy?null:()=>cancel(s.data!.data()!['id'] as String),child:const Text('إلغاء')),
        ] else if(state=='approved')const Text('تمت الموافقة',style:TextStyle(fontSize:12))
        else if(state=='rejected')const Text('لم توافق الإدارة',style:TextStyle(fontSize:12)),
        if(busy)const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)),
      ]);
    });
}

class VipChatPhotoReviewList extends StatefulWidget {
  final Widget Function(String uid) identity;
  const VipChatPhotoReviewList({super.key,required this.identity});
  @override State<VipChatPhotoReviewList> createState()=>_VipChatPhotoReviewState();
}
class _VipChatPhotoReviewState extends State<VipChatPhotoReviewList> {
  final active=<String>{};
  void notice(String text){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));}
  Future<void> review(QueryDocumentSnapshot<Map<String,dynamic>> d,bool approve) async {
    if(active.contains(d.id))return;
    final ok=await _confirm(context,approve?'الموافقة على الصورة؟':'رفض الصورة؟',
      approve?'ستنشر الصورة لجميع أعضاء الدردشة المقبولين.':'لن تظهر الصورة للأعضاء وسيتم مسح بياناتها المعلقة.');
    if(!mounted||!ok||active.contains(d.id))return;
    setState(()=>active.add(d.id));
    try{
      final db=FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
      final data=(await tx.get(d.reference)).data();
      if(data==null||data['state']!='pending'||data['id']!=d.data()['id'])throw StateError('stale request');
      if(approve){
        final id=data['id'] as String;
        final msg=db.collection(_messages).doc(id);
        tx.set(msg,{'uid':d.id,'kind':'photo','text':data['caption'],'hidden':false,'createdAt':FieldValue.serverTimestamp()});
        tx.set(msg.collection('photo').doc('image'),{'image':data['image']});
      }
      tx.update(d.reference,{'state':approve?'approved':'rejected','image':'','reviewedAt':FieldValue.serverTimestamp()});
      });
      notice(approve?'تم نشر الصورة':'تم رفض الصورة');
    }catch(_){notice('تعذرت المراجعة. تحقق من الحالة وصلاحيات الإدارة.');}
    finally{if(mounted)setState(()=>active.remove(d.id));}
  }

  @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream:FirebaseFirestore.instance.collection(_requests).where('state',isEqualTo:'pending').limit(10).snapshots(),
    builder:(c,s){
      if(s.hasError)return const ListTile(title:Text('مراجعة الصور غير متاحة حالياً'));
      if(!s.hasData)return const LinearProgressIndicator();
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const ListTile(title:Text('مراجعة صور الشات',style:TextStyle(color:_gold)),
          subtitle:Text('كل صورة تحتاج موافقة قبل ظهورها')),
        if(s.data!.docs.isEmpty)const ListTile(title:Text('لا توجد صور بانتظار المراجعة')),
        for(final d in s.data!.docs) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            widget.identity(d.id),const SizedBox(height:8),
            Center(child:_image(d.data()['image'],height:260)),Text(d.data()['caption'] as String? ?? ''),
            Wrap(spacing:8,children:[
              FilledButton(onPressed:active.contains(d.id)?null:()=>review(d,true),child:const Text('موافقة ونشر')),
              OutlinedButton(onPressed:active.contains(d.id)?null:()=>review(d,false),child:const Text('رفض')),
            ]),
          ]))),
      ]);
    });
}

class VipChatPhotoImage extends StatelessWidget {
  final String messageId;
  const VipChatPhotoImage({super.key,required this.messageId});
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:FirebaseFirestore.instance.collection(_messages).doc(messageId).collection('photo').doc('image').snapshots(),
    builder:(c,s){
      if(s.hasError)return const Text('الصورة غير متاحة');
      if(!s.hasData)return const SizedBox(width:40,height:40,child:CircularProgressIndicator());
      final bytes=_safeBytes(s.data?.data()?['image']);
      if(bytes==null)return const Text('الصورة غير متاحة');
      return InkWell(onTap:()=>showDialog<void>(context:context,builder:(c)=>Dialog(
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(c).height*.65),
            child:InteractiveViewer(child:Image.memory(bytes,fit:BoxFit.contain,
              errorBuilder:(_,__,___)=>const Text('الصورة غير صالحة')))),
          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('إغلاق'))
        ]))),
        child:ClipRRect(borderRadius:BorderRadius.circular(12),child:ConstrainedBox(
          constraints:const BoxConstraints(maxHeight:220,maxWidth:280),
          child:Image.memory(bytes,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('الصورة غير صالحة')))));
    });
}
