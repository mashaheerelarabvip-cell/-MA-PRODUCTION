import 'vip_aurora_luxury.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'vip_pk_games.dart';
import 'vip_pk_standings.dart';
import 'vip_pk_league_page.dart';
import 'vip_solo_games.dart';

const _gold=VipAuroraLuxury.gold;
const _modes={'vote':'PK • تحدّي الجمهور','xo':'XO • إكس أو','rps':'حجر ورقة مقص'};
const _seconds={'vote':120,'xo':180,'rps':60};
const _choices={'rock':'🪨 حجر','paper':'📄 ورقة','scissors':'✂️ مقص'};

class VipPkPage extends StatelessWidget {
  final bool initialSolo;
  const VipPkPage({super.key,this.initialSolo=true});
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('VIP PK & GAMES')),
    body:StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(context,auth){
      final u=auth.data;
      if(auth.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(u==null||!u.emailVerified)return const Center(child:Text('سجّل الدخول وأكّد بريدك أولاً.'));
      return _PkAccess(key:ValueKey(u.uid),user:u,initialSolo:initialSolo);
    }),
  );
}
class _PkAccess extends StatefulWidget{
  final User user;
  final bool initialSolo;
  const _PkAccess({super.key,required this.user,required this.initialSolo});
  @override State<_PkAccess> createState()=>_PkAccessState();
}
class _PkAccessState extends State<_PkAccess>{
  final db=FirebaseFirestore.instance;
  late int tab=widget.initialSolo?0:1;
  late final access=db.collection('chatAccess').doc(widget.user.uid).snapshots(includeMetadataChanges:true);
  late final sanction=db.collection('chatSanctions').doc(widget.user.uid).snapshots(includeMetadataChanges:true);
  late final admin=db.collection('chatAdmins').doc(widget.user.uid).snapshots(includeMetadataChanges:true);
  bool usable(AsyncSnapshot<DocumentSnapshot<Map<String,dynamic>>> s)=>s.hasData&&!s.data!.metadata.isFromCache&&!s.data!.metadata.hasPendingWrites;
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:access,builder:(context,a){
    if(a.hasError)return const Center(child:Text('تعذّر التحقق من العضوية.'));
    if(!usable(a))return const Center(child:Text('بانتظار التحقق من العضوية عبر الإنترنت…'));
    if(a.data!.data()?['enabled']!=true)return const Center(child:Text('تحتاج إلى موافقة الإدارة على عضويتك.'));
    return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:sanction,builder:(context,s){
      if(s.hasError)return const Center(child:Text('تعذّر التحقق من حالة العضوية.'));
      if(!usable(s))return const Center(child:Text('بانتظار التحقق من صلاحياتك…'));
      final mode=s.data!.data()?['mode'];
      if(mode=='ban')return const Center(child:Text('لا يحق لهذا الحساب دخول الساحة.'));
      return Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(12,12,12,4),child:Wrap(
          alignment:WrapAlignment.center,spacing:10,runSpacing:6,children:[
            ChoiceChip(label:const Text('🎮 ألعاب فردية مجانية'),selected:tab==0,onSelected:(_)=>setState(()=>tab=0)),
            ChoiceChip(label:const Text('🏆 تحديات جماعية PK'),selected:tab==1,onSelected:(_)=>setState(()=>tab=1)),
            ChoiceChip(label:const Text('🏅 الدوري والترتيب'),selected:tab==2,onSelected:(_)=>setState(()=>tab=2)),
          ],
        )),
        Expanded(child:tab==0?const VipSoloGames():tab==2?VipPkLeaguePage(uid:widget.user.uid):StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:admin,builder:(context,m){
          if(m.hasError)return const Center(child:Text('تعذّر التحقق من الصلاحيات.'));
          if(!usable(m))return const Center(child:Text('بانتظار التحقق من الصلاحيات…'));
          return _PkArena(key:ValueKey(widget.user.uid),user:widget.user,admin:m.data!.data()?['enabled']==true&&mode!='mute',muted:mode=='mute');
        })),
      ]);
    });
  });
}

class _Round{
  final String id,mode,state,a,b,aName,bName,turn;
  final int aScore,bScore,seconds;
  final List<String> board;
  final DateTime? created,started;
  final bool aReady,bReady;
  _Round(Map<String,dynamic> d):
    id=d['session'] as String,mode=d['mode'] as String,state=d['state'] as String,
    a=d['aUid'] as String,b=d['bUid'] as String,aName=d['aName'] as String,bName=d['bName'] as String,
    aScore=d['aScore'] as int,bScore=d['bScore'] as int,seconds=d['seconds'] as int,turn=d['turn'] as String,
    board=List<String>.from(d['board'] as List),created=(d['createdAt'] as Timestamp?)?.toDate(),
    started=(d['startedAt'] as Timestamp?)?.toDate(),aReady=d['aReady']==true,bReady=d['bReady']==true;
  bool get complete=>state=='running'&&((mode=='xo'&&VipPkGames.xoResult(board)!=null)||(mode=='rps'&&aReady&&bReady)||(mode=='vote'&&aScore+bScore>=500));
  int left(DateTime now)=>state=='waiting'?VipPkGames.secondsLeft(created,300,now):
    state=='running'?VipPkGames.secondsLeft(started,seconds,now):0;
  bool waiting(DateTime now)=>state=='waiting'&&left(now)>0;
  bool running(DateTime now)=>state=='running'&&!complete&&left(now)>0;
  bool active(DateTime now)=>waiting(now)||running(now);
  bool archivable(DateTime now)=>state=='running'&&started!=null&&a.isNotEmpty&&b.isNotEmpty&&a!=b&&
    (mode=='vote'?aScore+bScore>0&&(complete||left(now)==0):complete);
  bool participant(String uid)=>uid==a||uid==b;
  bool readyFor(String uid)=>uid==a?aReady:uid==b?bReady:false;
}

class _PkArena extends StatefulWidget{
  final User user;
  final bool admin,muted;
  const _PkArena({super.key,required this.user,required this.admin,required this.muted});
  @override State<_PkArena> createState()=>_PkArenaState();
}
class _PkArenaState extends State<_PkArena>{
  final db=FirebaseFirestore.instance;
  late final stage=db.collection('vipPkArenaV1').doc('stage');
  late final stageStream=stage.snapshots(includeMetadataChanges:true);
  Timer? timer;
  bool busy=false,online=false;
  String selected='vote',message='';
  DateTime now=DateTime.now();
  String get uid=>widget.user.uid;
  bool get canWrite=>!busy&&online&&!widget.muted;
  @override void initState(){super.initState();timer=Timer.periodic(const Duration(seconds:1),(_){if(mounted)setState(()=>now=DateTime.now());});}
  @override void dispose(){timer?.cancel();super.dispose();}
  Future<void> run(Future<void> Function() action) async {
    if(!canWrite)return;
    setState((){busy=true;message='';});
    try{await action().timeout(const Duration(seconds:15));}
    on FirebaseException catch(e){
      if(mounted)setState(()=>message=e.code=='permission-denied'?'لم تُمنح الصلاحية أو انتهت الجولة. تأكّد من قواعد Firebase.':'تعذّر تنفيذ العملية. حدّث الاتصال وحاول مجدداً.');
    }catch(_){if(mounted)setState(()=>message='تعذّر تنفيذ العملية، تأكّد من حالة الجولة وحاول مجدداً.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String name(){
    final n=(widget.user.displayName??'').trim();
    if(n.isEmpty)return 'عضو VIP';
    return n.length>60?n.substring(0,60):n;
  }
  DocumentReference<Map<String,dynamic>> voteDoc(String id)=>db.collection('vipPkRoundsV1').doc(id).collection('votes').doc(uid);
  DocumentReference<Map<String,dynamic>> choiceDoc(String id,String player)=>db.collection('vipPkRoundsV1').doc(id).collection('choices').doc(player);
  DocumentReference<Map<String,dynamic>> resultDoc(String id)=>db.collection('vipPkResultsV1').doc(id);
  Future<void> archiveRound(_Round r) async{
    if(!widget.admin)return;
    await run(()=>db.runTransaction((tx)async{
      final d=(await tx.get(stage)).data();
      if(d==null||d['session']!=r.id)throw StateError('changed');
      final current=_Round(d);
      if(!current.archivable(DateTime.now()))throw StateError('not completed');
      final ref=resultDoc(r.id);
      if((await tx.get(ref)).exists)return;
      String? aChoice,bChoice;
      if(current.mode=='rps'){
        aChoice=(await tx.get(choiceDoc(r.id,current.a))).data()?['choice'] as String?;
        bChoice=(await tx.get(choiceDoc(r.id,current.b))).data()?['choice'] as String?;
      }
      final outcome=VipPkResult.outcomeFor(mode:current.mode,state:current.state,board:current.board,
        aScore:current.aScore,bScore:current.bScore,timeFinished:current.left(DateTime.now())==0,
        aReady:current.aReady,bReady:current.bReady,aChoice:aChoice,bChoice:bChoice);
      if(outcome==null)throw StateError('no result');
      tx.set(ref,{'mode':current.mode,'aUid':current.a,'bUid':current.b,'aName':current.aName,
        'bName':current.bName,'startedAt':d['startedAt'],'recordedAt':FieldValue.serverTimestamp(),'outcome':outcome});
    }));
  }
  Future<void> newRound() async {
    if(!widget.admin)return;
    final mode=selected,id=db.collection('vipPkRoundsV1').doc().id;
    await run(()=>stage.set({
      'session':id,'mode':mode,'state':'waiting','createdAt':FieldValue.serverTimestamp(),'startedAt':null,
      'seconds':_seconds[mode],'aUid':'','bUid':'','aName':'','bName':'','aScore':0,'bScore':0,
      'board':List.filled(9,''),'turn':'X','lastMove':-1,'aReady':false,'bReady':false,
    }));
  }
  Future<void> seat(_Round r,bool join) async {
    await run(()=>db.runTransaction((tx)async{
      final snap=await tx.get(stage);
      final d=snap.data();if(d==null)throw StateError('missing');
      final current=_Round(d);if(current.id!=r.id||!current.waiting(DateTime.now()))throw StateError('closed');
      if(join){
        if(current.participant(uid))throw StateError('joined');
        final String side=current.a.isEmpty?'a':current.b.isEmpty?'b':'';
        if(side.isEmpty)throw StateError('full');
        tx.update(stage,{'${side}Uid':uid,'${side}Name':name()});
      }else{
        final side=current.a==uid?'a':current.b==uid?'b':'';
        if(side.isEmpty)throw StateError('not seated');
        tx.update(stage,{'${side}Uid':'','${side}Name':''});
      }
    }));
  }
  Future<void> startRound(_Round r) async{
    if(!widget.admin)return;
    await run(()=>db.runTransaction((tx)async{
      final d=(await tx.get(stage)).data();
      if(d==null||d['session']!=r.id)throw StateError('changed');
      tx.update(stage,{'state':'running','startedAt':FieldValue.serverTimestamp()});
    }));
  }
  Future<void> cancelRound(_Round r) async{
    if(!widget.admin)return;
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('إلغاء الجولة؟'),content:const Text('لن تُحسب نتيجة هذه الجولة.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('رجوع')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('إلغاء الجولة'))],
    ));
    if(ok!=true||!mounted)return;
    await run(()=>db.runTransaction((tx)async{
      if((await tx.get(stage)).data()?['session']!=r.id)throw StateError('changed');
      tx.update(stage,{'state':'cancelled'});
    }));
  }
  Future<void> vote(_Round r,String side) async{
    await run(()=>db.runTransaction((tx)async{
      final d=(await tx.get(stage)).data(),oldVote=await tx.get(voteDoc(r.id));
      if(d==null||d['session']!=r.id||oldVote.exists)throw StateError('already voted');
      tx.set(voteDoc(r.id),{'side':side,'createdAt':FieldValue.serverTimestamp()});
      tx.update(stage,{(side=='a'?'aScore':'bScore'):FieldValue.increment(1)});
    }));
  }
  Future<void> move(_Round r,int index) async{
    await run(()=>db.runTransaction((tx)async{
      final d=(await tx.get(stage)).data();if(d==null)throw StateError('missing');
      final current=_Round(d);
      if(current.id!=r.id||!current.running(DateTime.now())||current.mode!='xo'||
        (current.turn=='X'?current.a:current.b)!=uid)throw StateError('not turn');
      final board=VipPkGames.xoMove(current.board,current.turn,index);if(board==null)throw StateError('invalid move');
      tx.update(stage,{'board':board,'turn':current.turn=='X'?'O':'X','lastMove':index});
    }));
  }
  Future<void> choose(_Round r,String choice) async{
    await run(()=>db.runTransaction((tx)async{
      final d=(await tx.get(stage)).data();if(d==null)throw StateError('missing');
      final current=_Round(d);
      if(current.id!=r.id||!current.running(DateTime.now())||!current.participant(uid)||current.readyFor(uid))throw StateError('already picked');
      tx.set(choiceDoc(r.id,uid),{'choice':choice,'createdAt':FieldValue.serverTimestamp()});
      tx.update(stage,{(current.a==uid?'aReady':'bReady'):true});
    }));
  }
  Widget seatCard(String name,String mark,int score,bool showScore)=>Expanded(child:Container(
    padding:const EdgeInsets.all(12),decoration:BoxDecoration(gradient:VipAuroraLuxury.panelGradient,borderRadius:BorderRadius.circular(16),border:Border.all(color:_gold.withValues(alpha:.5))),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(mark,style:const TextStyle(color:_gold,fontSize:22,fontWeight:FontWeight.bold)),
      Text(name.isEmpty?'مقعد فارغ':name,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis),
      if(showScore)Text('$score',style:const TextStyle(fontSize:30,color:_gold,fontWeight:FontWeight.bold)),
    ]),
  ));
  String winner(_Round r,String? side){
    if(side==null)return 'بانتظار النتيجة';
    if(side=='draw')return 'تعادل!';
    return '🏆 الفائز: ${side=='a'||side=='X'?r.aName:r.bName}';
  }
  String time(int s)=>'${s~/60}:${(s%60).toString().padLeft(2,'0')}';
  Widget card(Widget child)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:child));
  Widget votePanel(_Round r)=>Column(children:[
    if(!r.running(now))Text(r.state=='cancelled'?'الجولة ملغاة':r.aScore+r.bScore==0?'انتهت بلا أصوات • لا نقاط':winner(r,VipPkGames.voteResult(r.aScore,r.bScore)),style:const TextStyle(color:_gold,fontSize:19)),
    if(r.running(now)&&r.participant(uid))const Text('أنت متنافس. التصويت متاح للجمهور فقط.'),
    if(r.running(now)&&!r.participant(uid))_VoteButtons(key:ValueKey(r.id),ref:voteDoc(r.id),enabled:canWrite,cast:(s)=>vote(r,s)),
    const Text('صوت واحد لكل عضو معتمد • لا هدايا أو مدفوعات'),
  ]);
  Widget xoPanel(_Round r){
    final result=VipPkGames.xoResult(r.board);
    final myTurn=(r.turn=='X'?r.a:r.b)==uid;
    return Column(children:[
      Text(r.state=='cancelled'?'الجولة ملغاة':result!=null?winner(r,result):
        r.running(now)?'الدور: ${r.turn} • ${r.turn=='X'?r.aName:r.bName}':'انتهى الوقت',style:const TextStyle(color:_gold,fontSize:18)),
      const SizedBox(height:10),
      SizedBox(width:270,child:GridView.count(crossAxisCount:3,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:5,crossAxisSpacing:5,
        children:[for(int i=0;i<9;i++)OutlinedButton(onPressed:canWrite&&r.running(now)&&myTurn&&r.board[i].isEmpty?()=>move(r,i):null,
          style:OutlinedButton.styleFrom(padding:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
          child:Text(r.board[i],style:TextStyle(fontSize:38,fontWeight:FontWeight.bold,color:r.board[i]=='X'?_gold:Colors.lightBlueAccent)))],
      )),
      if(r.running(now))Text(myTurn?'اختَر مربعاً فارغاً':'بانتظار دور المنافس'),
    ]);
  }
  Widget rpsPanel(_Round r)=>Column(children:[
    Text('${r.aName}: ${r.aReady?'اختار':'ينتظر'} • ${r.bName}: ${r.bReady?'اختار':'ينتظر'}',textAlign:TextAlign.center),
    if(r.state=='cancelled')const Text('الجولة ملغاة')
    else if(r.aReady&&r.bReady)_RpsResult(key:ValueKey(r.id),a:choiceDoc(r.id,r.a),b:choiceDoc(r.id,r.b),round:r)
    else if(r.running(now)&&r.participant(uid)&&!r.readyFor(uid))
      Wrap(spacing:6,runSpacing:8,alignment:WrapAlignment.center,children:[
        for(final item in _choices.entries)FilledButton(onPressed:canWrite?()=>choose(r,item.key):null,child:Text(item.value)),
      ])
    else if(r.running(now))const Padding(padding:EdgeInsets.all(12),child:Text('الاختيارات تبقى مخفية حتى يختار المتنافسان.'))
    else const Text('انتهى الوقت قبل إكمال اللعب.'),
  ]);
  Widget roundPanel(_Round r)=>card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(_modes[r.mode]??'PK',textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:22,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),
    Text(r.state=='cancelled'?'ملغاة':r.complete?'اكتملت الجولة':r.active(now)?time(r.left(now)):'انتهت المهلة',textAlign:TextAlign.center,style:const TextStyle(fontSize:24)),
    const SizedBox(height:12),
    Row(children:[seatCard(r.aName,r.mode=='xo'?'X':'A',r.aScore,r.mode=='vote'),const SizedBox(width:8),
      seatCard(r.bName,r.mode=='xo'?'O':'B',r.bScore,r.mode=='vote')]),
    const SizedBox(height:14),
    if(r.waiting(now))...[
      Text(r.a.isEmpty||r.b.isEmpty?'بانتظار لاعبَين: يلزم ملء المقعدين قبل تفعيل زر بدء الجولة.':'المقعدان ممتلئان. الإدارة تستطيع بدء الجولة الآن.',textAlign:TextAlign.center),
      if(r.participant(uid))OutlinedButton(onPressed:canWrite?()=>seat(r,false):null,child:const Text('مغادرة المقعد'))
      else if(r.a.isEmpty||r.b.isEmpty)FilledButton(onPressed:canWrite?()=>seat(r,true):null,child:const Text('انضم كمتنافس')),
      if(widget.admin)FilledButton.icon(onPressed:canWrite&&r.a.isNotEmpty&&r.b.isNotEmpty?()=>startRound(r):null,icon:const Icon(Icons.play_arrow),label:const Text('ابدأ الجولة')),
    ]else if(r.state!='waiting')...[
      if(r.mode=='vote')votePanel(r),
      if(r.mode=='xo')xoPanel(r),
      if(r.mode=='rps')rpsPanel(r),
    ],
    if(widget.admin&&r.active(now))TextButton(onPressed:canWrite?()=>cancelRound(r):null,child:const Text('إلغاء الجولة')),
  ]));
  Widget newRoundPanel()=>card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const Text('فتح جولة جديدة',style:TextStyle(color:_gold,fontSize:18)),
        for(final item in _modes.entries)RadioListTile<String>(value:item.key,groupValue:selected,onChanged:canWrite?(v)=>setState(()=>selected=v!):null,title:Text(item.value)),
        FilledButton.icon(onPressed:canWrite?newRound:null,icon:const Icon(Icons.sports_esports),label:const Text('افتح الجولة')),
      ]));
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:stageStream,builder:(context,s){
    online=s.hasData&&!s.data!.metadata.isFromCache&&!s.data!.metadata.hasPendingWrites;
    if(s.hasError)return const Center(child:Padding(padding:EdgeInsets.all(20),child:Text('لم يتم تفعيل قواعد VIP PK في Firebase بعد أو تعذّر الوصول. تواصل مع الإدارة.',textAlign:TextAlign.center)));
    if(!s.hasData)return const Center(child:CircularProgressIndicator());
    _Round? r;
    try{final data=s.data!.data();if(data!=null)r=_Round(data);}catch(_){return const Center(child:Text('تعذّر قراءة بيانات الجولة بأمان.'));}
    return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:ListView(padding:const EdgeInsets.all(12),children:[
      const Text('ساحة التحديات والألعاب',style:TextStyle(color:_gold,fontSize:23,fontWeight:FontWeight.bold),textAlign:TextAlign.center),
      const Text('تحدّي الجمهور، XO، وحجر ورقة مقص • أعضاء معتمدون فقط',textAlign:TextAlign.center),
      if(!online)const Text('غير متصل بالخادم • اللعب متوقف حتى يعود الاتصال',style:TextStyle(color:Colors.orangeAccent),textAlign:TextAlign.center),
      if(widget.muted)const Text('المشاركة موقوفة لهذا الحساب. يمكنك المشاهدة فقط.',textAlign:TextAlign.center),
      if(r!=null)roundPanel(r),
      if(r==null&&!widget.admin)card(const Text('لا توجد جولة حالياً. انتظر الإدارة لتفتح ساحة اللعب.',textAlign:TextAlign.center)),
      if(r!=null&&r.archivable(now))_PkArchivePanel(key:ValueKey(r.id),ref:resultDoc(r.id),
        admin:widget.admin,enabled:canWrite,archive:()=>archiveRound(r!),nextRound:widget.admin?newRoundPanel():null)
      else if(widget.admin&&(r==null||!r.active(now)))newRoundPanel(),
      if(busy)const LinearProgressIndicator(),
      if(message.isNotEmpty)Text(message,textAlign:TextAlign.center,style:const TextStyle(color:_gold)),
      const SizedBox(height:12),
      const Text('تجربة ألعاب مستقلة عن البث المباشر. لا تحويل نقاط إلى أموال أو مراهنات.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.white70)),
    ])));
  });
}
class _PkArchivePanel extends StatefulWidget{
  final DocumentReference<Map<String,dynamic>> ref;
  final bool admin,enabled;
  final VoidCallback archive;
  final Widget? nextRound;
  const _PkArchivePanel({super.key,required this.ref,required this.admin,required this.enabled,required this.archive,this.nextRound});
  @override State<_PkArchivePanel> createState()=>_PkArchivePanelState();
}
class _PkArchivePanelState extends State<_PkArchivePanel>{
  late final stream=widget.ref.snapshots(includeMetadataChanges:true);
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:stream,builder:(context,s){
    if(s.hasError)return Column(children:[
      const Text('الدوري غير متاح حالياً. تأكّد من تفعيل قواعده في Firebase.',textAlign:TextAlign.center),
      if(widget.nextRound!=null)widget.nextRound!,
    ]);
    if(!s.hasData||s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return const LinearProgressIndicator();
    if(s.data!.exists)return Column(children:[
      const Text('✓ تم اعتماد النتيجة وإضافتها للدوري',style:TextStyle(color:_gold),textAlign:TextAlign.center),
      if(widget.nextRound!=null)widget.nextRound!,
    ]);
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
      const Text('بانتظار اعتماد نتيجة الجولة من الإدارة',textAlign:TextAlign.center),
      if(widget.admin)FilledButton.icon(onPressed:widget.enabled?widget.archive:null,icon:const Icon(Icons.verified),label:const Text('اعتماد النتيجة وإضافتها للدوري')),
    ])));
  });
}
class _VoteButtons extends StatefulWidget{
  final DocumentReference<Map<String,dynamic>> ref;
  final bool enabled;
  final void Function(String) cast;
  const _VoteButtons({super.key,required this.ref,required this.enabled,required this.cast});
  @override State<_VoteButtons> createState()=>_VoteButtonsState();
}
class _VoteButtonsState extends State<_VoteButtons>{
  late final stream=widget.ref.snapshots(includeMetadataChanges:true);
  @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:stream,builder:(context,s){
    if(s.hasError)return const Text('تعذّر التحقق من التصويت.');
    if(!s.hasData||s.data!.metadata.isFromCache||s.data!.metadata.hasPendingWrites)return const LinearProgressIndicator();
    if(s.data!.exists)return Text('تم تسجيل صوتك للمتنافس ${s.data!.data()?['side']=='a'?'A':'B'}',style:const TextStyle(color:_gold));
    return Wrap(alignment:WrapAlignment.center,spacing:10,children:[
      FilledButton(onPressed:widget.enabled?()=>widget.cast('a'):null,child:const Text('صوّت A')),
      FilledButton(onPressed:widget.enabled?()=>widget.cast('b'):null,child:const Text('صوّت B')),
    ]);
  });
}
class _RpsResult extends StatefulWidget{
  final DocumentReference<Map<String,dynamic>> a,b;
  final _Round round;
  const _RpsResult({super.key,required this.a,required this.b,required this.round});
  @override State<_RpsResult> createState()=>_RpsResultState();
}
class _RpsResultState extends State<_RpsResult>{
  late final result=Future.wait([widget.a.get(const GetOptions(source:Source.server)),widget.b.get(const GetOptions(source:Source.server))]);
  @override Widget build(BuildContext context)=>FutureBuilder<List<DocumentSnapshot<Map<String,dynamic>>>>(future:result,builder:(context,s){
    if(s.hasError)return const Text('تعذّر قراءة الاختيارات. أعد فتح الغرفة.');
    if(!s.hasData)return const LinearProgressIndicator();
    final a=s.data![0].data()?['choice'] as String?,b=s.data![1].data()?['choice'] as String?;
    final w=VipPkGames.rpsResult(a,b);
    return Column(children:[
      Text('${_choices[a]??'—'}     VS     ${_choices[b]??'—'}',style:const TextStyle(fontSize:22)),
      Text(w==null?'بانتظار النتيجة':w=='draw'?'تعادل!':'🏆 الفائز: ${w=='a'?widget.round.aName:widget.round.bName}',style:const TextStyle(color:_gold,fontSize:20)),
    ]);
  });
}

