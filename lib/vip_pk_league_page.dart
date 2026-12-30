import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'vip_pk_standings.dart';

const _gold=Color(0xffe5c477);

class VipPkLeaguePage extends StatefulWidget{
  final String uid;
  const VipPkLeaguePage({super.key,required this.uid});
  @override State<VipPkLeaguePage> createState()=>_VipPkLeaguePageState();
}
class _VipPkLeaguePageState extends State<VipPkLeaguePage>{
  static const pageSize=100, maxResults=300;
  final db=FirebaseFirestore.instance;
  int previous=0,requestId=0,rounds=0;
  bool loading=true,partial=false;
  String? error;
  List<VipPkStanding> rows=[];
  late DateTime week;
  @override void initState(){super.initState();week=VipPkStandings.weekStart(DateTime.now());load();}
  String date(DateTime d)=>'${d.day}/${d.month}/${d.year}';
  Future<void> load()async{
    final id=++requestId;
    final start=VipPkStandings.weekStart(DateTime.now()).subtract(Duration(days:7*previous));
    setState((){loading=true;error=null;rows=[];rounds=0;partial=false;week=start;});
    try{
      final query=db.collection('vipPkResultsV1').where('startedAt',isGreaterThanOrEqualTo:Timestamp.fromDate(start))
        .where('startedAt',isLessThan:Timestamp.fromDate(start.add(const Duration(days:7))))
        .orderBy('startedAt',descending:true);
      final results=<VipPkResult>[];
      QueryDocumentSnapshot<Map<String,dynamic>>? last;
      bool capped=false;
      while(results.length<maxResults){
        final page=await (last==null?query:query.startAfterDocument(last)).limit(pageSize).get(const GetOptions(source:Source.server));
        if(!mounted||id!=requestId)return;
        if(page.metadata.isFromCache||page.metadata.hasPendingWrites)throw StateError('not authoritative');
        for(final doc in page.docs){
          final d=doc.data();
          results.add(VipPkResult(session:doc.id,mode:d['mode'] as String,aUid:d['aUid'] as String,bUid:d['bUid'] as String,
            aName:d['aName'] as String,bName:d['bName'] as String,outcome:d['outcome'] as String,
            startedAt:(d['startedAt'] as Timestamp).toDate()));
        }
        if(page.docs.length<pageSize)break;
        last=page.docs.last;
        if(results.length==maxResults){
          final more=await query.startAfterDocument(last).limit(1).get(const GetOptions(source:Source.server));
          if(!mounted||id!=requestId)return;
          capped=more.docs.isNotEmpty;
        }
      }
      if(results.any((r)=>!r.valid))throw StateError('invalid result');
      if(mounted&&id==requestId)setState((){rows=VipPkStandings.rank(results,start);rounds=results.length;partial=capped;loading=false;});
    }on FirebaseException catch(e){
      if(mounted&&id==requestId)setState((){error=e.code=='permission-denied'?'لم يُفعّل الدوري في Firebase بعد. تواصل مع الإدارة.':'تعذّر تحميل الترتيب من الخادم. حاول مجدداً.';loading=false;});
    }catch(_){if(mounted&&id==requestId)setState((){error='تعذّر التحقق من النتائج بأمان. حاول مجدداً.';loading=false;});}
  }
  @override Widget build(BuildContext context)=>Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:ListView(padding:const EdgeInsets.all(14),children:[
    const Text('🏆 الدوري الأسبوعي VIP',textAlign:TextAlign.center,style:TextStyle(fontSize:25,fontWeight:FontWeight.bold,color:_gold)),
    const SizedBox(height:8),
    Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:6,children:[
      ChoiceChip(label:const Text('الأسبوع الحالي'),selected:previous==0,onSelected:loading?null:(_){if(previous!=0){previous=0;load();}}),
      ChoiceChip(label:const Text('الأسبوع الماضي'),selected:previous==1,onSelected:loading?null:(_){if(previous!=1){previous=1;load();}}),
      IconButton(tooltip:'تحديث الترتيب',onPressed:loading?null:load,icon:const Icon(Icons.refresh)),
    ]),
    Text('${date(week)} – ${date(week.add(const Duration(days:6)))} (UTC)',textAlign:TextAlign.center),
    const SizedBox(height:8),
    const Text('فوز +3 • تعادل +1 • خسارة 0\nنتائج PK المعتمدة من الإدارة فقط. لا أموال أو جوائز مادية.',textAlign:TextAlign.center),
    if(loading)const Padding(padding:EdgeInsets.all(22),child:Center(child:CircularProgressIndicator()))
    else if(error!=null)Padding(padding:const EdgeInsets.all(12),child:Text(error!,textAlign:TextAlign.center,style:const TextStyle(color:Colors.orangeAccent)))
    else ...[
      const SizedBox(height:12),
      Text('$rounds جولة معتمدة',textAlign:TextAlign.center,style:const TextStyle(color:_gold)),
      if(partial)const Text('عرض آخر 300 جولة فقط لهذا الأسبوع؛ الترتيب غير مكتمل والأوسمة غير معتمدة.',textAlign:TextAlign.center,style:TextStyle(color:Colors.orangeAccent)),
      if(rows.isEmpty)const Padding(padding:EdgeInsets.all(18),child:Text('لا توجد نتائج معتمدة خلال هذا الأسبوع بعد.',textAlign:TextAlign.center)),
      for(final player in rows)Card(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
        SizedBox(width:38,child:Text(!partial&&player.medal.isNotEmpty?player.medal:'#${player.rank}',textAlign:TextAlign.center,style:const TextStyle(fontSize:21,color:_gold))),
        const SizedBox(width:8),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(player.uid==widget.uid?'${player.name} (أنت)':player.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
          Text('${player.wins} فوز • ${player.draws} تعادل • ${player.losses} خسارة',style:const TextStyle(fontSize:12)),
        ])),
        Column(children:[Text('${player.points}',style:const TextStyle(fontSize:24,color:_gold,fontWeight:FontWeight.bold)),const Text('نقطة',style:TextStyle(fontSize:12))]),
      ]))),
      if(rows.isNotEmpty&&!partial)const Padding(padding:EdgeInsets.all(8),child:Text('🥇 ذهبية • 🥈 فضية • 🥉 برونزية\nالأوسمة حسب ترتيب الأسبوع؛ في حال تساوي النقاط وعدد مرات الفوز يتشارك الأعضاء المرتبة.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.white70))),
    ],
  ])));
}
