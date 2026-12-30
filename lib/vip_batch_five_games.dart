import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'vip_batch_five_cards.dart';
import 'vip_batch_five_puzzles.dart';
import 'vip_hockey.dart';

const _gold=Color(0xffe5c477);
const _rose=Color(0xff452430);
const _dark=Color(0xff21101a);
Widget _head(String title)=>Text(title,textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:23,fontWeight:FontWeight.bold));
Widget _note(String text)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Text(text,textAlign:TextAlign.center));
Widget _reset(VoidCallback onPressed)=>Padding(padding:const EdgeInsets.only(top:12),child:OutlinedButton.icon(
  onPressed:onPressed,icon:const Icon(Icons.refresh),label:const Text('لعبة جديدة')));
Widget _grid(int n,Widget Function(int) cell)=>Directionality(textDirection:TextDirection.ltr,
  child:AspectRatio(aspectRatio:1,child:Column(children:[
    for(int r=0;r<n;r++)Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(int c=0;c<n;c++)Expanded(child:cell(r*n+c))]))
  ])));

Widget _playingCard(SoloCard? c,{Key? key,bool selected=false,String empty='—',VoidCallback? tap,double height=47})=>
  SizedBox(height:height,child:Material(
    color:c==null?_rose:c.up?const Color(0xfff5e2ba):const Color(0xff782944),
    borderRadius:BorderRadius.circular(6),child:InkWell(key:key,onTap:tap,borderRadius:BorderRadius.circular(6),
      child:Container(decoration:BoxDecoration(borderRadius:BorderRadius.circular(6),
        border:Border.all(color:selected?Colors.greenAccent:_gold,width:selected?2.5:.8)),
        padding:const EdgeInsets.all(3),alignment:Alignment.topCenter,
        child:FittedBox(fit:BoxFit.scaleDown,child:Text(c==null?empty:c.up?c.label:'✦',
          textDirection:TextDirection.ltr,style:TextStyle(fontSize:19,fontWeight:FontWeight.bold,
            color:c==null?_gold:!c.up?_gold:c.red?const Color(0xffb22142):const Color(0xff201322))))))));

class VipSolitaireGame extends StatefulWidget{
  const VipSolitaireGame({super.key});
  @override State<VipSolitaireGame> createState()=>_VipSolitaireGameState();
}
class _VipSolitaireGameState extends State<VipSolitaireGame>{
  final rng=Random();late VipSolitaire game;int? source,index;String message='';
  @override void initState(){super.initState();game=VipSolitaire.start(rng);}
  void clear(){source=null;index=null;}
  void selectWaste(){
    if(game.waste.isEmpty||game.won)return;
    setState((){source=-1;index=0;message='اختر عموداً أو مكان الأساس.';});
  }
  void column(int c,int i){
    if(game.won)return;
    setState((){
      if(source!=null&&index!=null&&game.toColumn(source!,index!,c)){clear();message='';return;}
      if(game.run(c,i).isNotEmpty){source=c;index=i;message='اختر وجهة للورقة أو المجموعة.';}
      else if(source!=null){message='لا يمكن وضع الورق هنا.';}
    });
  }
  void foundation(int suit){
    if(source==null||index==null||game.won)return;
    setState((){
      if(game.toFoundation(source!,index!,suit)){clear();message='';}
      else{message='الأساس يبدأ بـ A ثم يصعد حسب النوع.';}
    });
  }
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🃏 سوليتير'),_note('رتّب الورق تنازلياً بألوان متناوبة، ثم اجمع كل نوع في أساسه من A إلى K.'),
    _note(game.won?'🏆 ربحت!':'الأساس: ${game.completed}/52 • الحركات: ${game.moves}'),
    Directionality(textDirection:TextDirection.ltr,child:Row(children:[
      Expanded(child:Column(children:[_playingCard(null,key:const ValueKey('solitaire-draw'),empty:game.stock.isEmpty?'↻':'✦ ${game.stock.length}',
        tap:game.won?null:()=>setState((){game.draw();clear();message='';})),const Text('الرزمة')])),
      const SizedBox(width:8),
      Expanded(child:Column(children:[_playingCard(game.waste.isEmpty?null:game.waste.last,key:const ValueKey('solitaire-waste'),
        selected:source==-1,tap:selectWaste),const Text('المسحوب')])),
      const Spacer()
    ])),
    const SizedBox(height:10),
    const Text('الأساس',style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),
    Directionality(textDirection:TextDirection.ltr,child:Row(children:[
      for(int s=0;s<4;s++)Expanded(child:Padding(padding:const EdgeInsets.all(2),
        child:_playingCard(game.foundations[s].isEmpty?null:game.foundations[s].last,key:ValueKey('solitaire-foundation-$s'),
          empty:['A♠','A♥','A♦','A♣'][s],tap:()=>foundation(s))))
    ])),
    const SizedBox(height:12),
    Directionality(textDirection:TextDirection.ltr,child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      for(int c=0;c<7;c++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:1.5),child:
        game.columns[c].isEmpty?_playingCard(null,key:ValueKey('solitaire-empty-$c'),empty:'K',tap:()=>column(c,0)):
        SizedBox(height:47+(game.columns[c].length-1)*24.0,child:Stack(children:[
          for(int i=0;i<game.columns[c].length;i++)Positioned(top:i*24.0,left:0,right:0,
            child:_playingCard(game.columns[c][i],key:ValueKey('solitaire-$c-$i'),
              selected:source==c&&index!=null&&i>=index!,tap:()=>column(c,i)))
        ]))
      ))
    ])),
    if(message.isNotEmpty)_note(message),
    _note('عمود فارغ يستقبل K فقط. اضغط الرزمة لسحب ورقة أو إعادة تدويرها.'),
    _reset(()=>setState((){game=VipSolitaire.start(rng);clear();message='';}))
  ]);
}

class VipWordsGame extends StatefulWidget{
  const VipWordsGame({super.key});
  @override State<VipWordsGame> createState()=>_VipWordsGameState();
}
class _VipWordsGameState extends State<VipWordsGame>{
  final rng=Random();late VipWords game;int? start;String note='';
  @override void initState(){super.initState();game=VipWords.start(rng);}
  void choose(int i){
    if(game.won)return;
    setState((){
      if(start==null){start=i;note='اختر آخر حرف من الكلمة.';return;}
      final ok=game.choose(start!,i);start=null;note=ok?'وجدت كلمة!':'جرّب من جديد.';
    });
  }
  @override Widget build(BuildContext context){
    final marked=game.marked;
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _head('🔎 البحث عن الكلمات'),_note('اضغط أول وآخر حرف للكلمة، أفقياً أو عمودياً أو قطرياً، بأي اتجاه.'),
      _note(game.won?'🏆 وجدت كل الكلمات!':'الكلمات: ${game.found.length}/${game.paths.length}'),
      _grid(8,(i)=>Padding(padding:const EdgeInsets.all(1),child:Material(
        color:start==i?const Color(0xff8e7035):marked.contains(i)?const Color(0xff215945):_rose,
        borderRadius:BorderRadius.circular(5),child:InkWell(key:ValueKey('word-cell-$i'),onTap:()=>choose(i),
          child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text(game.board[i],
            style:const TextStyle(fontSize:23,color:Colors.white,fontWeight:FontWeight.bold)))))))),
      const SizedBox(height:10),
      Wrap(alignment:WrapAlignment.center,spacing:7,runSpacing:6,children:[
        for(final p in game.paths)Chip(label:Text(game.found.contains(p.word)?'✓ ${p.word}':p.word,
          style:TextStyle(decoration:game.found.contains(p.word)?TextDecoration.lineThrough:TextDecoration.none)))
      ]),
      if(note.isNotEmpty)_note(note),
      _reset(()=>setState((){game=VipWords.start(rng);start=null;note='';}))
    ]);
  }
}

class VipMatchGame extends StatefulWidget{
  const VipMatchGame({super.key});
  @override State<VipMatchGame> createState()=>_VipMatchGameState();
}
class _VipMatchGameState extends State<VipMatchGame>{
  static const palette=[Color(0xffe5788e),Color(0xffe4bd58),Color(0xff73c5ac),Color(0xff80a4ec),Color(0xffb98ad8)];
  static const symbols=['●','◆','▲','✦','■'];
  final rng=Random();late VipMatch game;int? selected;Set<int> hint={};String message='';
  @override void initState(){super.initState();game=VipMatch(rng);}
  void tap(int i){
    if(game.ended)return;
    setState((){
      hint={};
      if(selected==null){selected=i;return;}
      if(selected==i){selected=null;return;}
      if(!VipMatch.adjacent(selected!,i)){selected=i;return;}
      if(game.play(selected!,i)){
        selected=null;
        message=game.reshuffled?'تم خلط اللوح لوجود حركات جديدة.':'تطابق! سلسلة: ${game.lastCombo}';
      }else{selected=i;message='بدّل قطعتين لتكوين خط من ثلاث قطع أو أكثر.';}
    });
  }
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🎨 مطابقة الألوان'),_note('بدّل قطعتين متجاورتين لتكوّن 3 أشكال متطابقة أو أكثر. هدفك 600 نقطة خلال 15 حركة.'),
    _note(game.won?'🏆 ربحت!':game.ended?'انتهت الحركات • ${game.score} نقطة':'النقاط: ${game.score}/600 • الحركات: ${game.moves}'),
    LinearProgressIndicator(value:(game.score/VipMatch.target).clamp(0,1).toDouble(),color:_gold),
    const SizedBox(height:10),
    _grid(6,(i)=>Padding(padding:const EdgeInsets.all(2),child:Material(
      color:palette[game.board[i]],borderRadius:BorderRadius.circular(8),child:InkWell(
        key:ValueKey('match-cell-$i'),onTap:()=>tap(i),child:Container(
          decoration:BoxDecoration(borderRadius:BorderRadius.circular(8),border:Border.all(color:selected==i?Colors.white:hint.contains(i)?const Color(0xff1a7048):Colors.transparent,width:3)),
          alignment:Alignment.center,child:FittedBox(fit:BoxFit.scaleDown,child:Text(symbols[game.board[i]],
            style:const TextStyle(color:Color(0xff291523),fontSize:26,fontWeight:FontWeight.bold)))))))),
    if(message.isNotEmpty)_note(message),
    OutlinedButton.icon(key:const ValueKey('match-hint'),onPressed:game.ended?null:()=>setState((){
      final h=VipMatch.hint(game.board);hint=h==null?{}:{h.$1,h.$2};message='بدّل القطعتين المحدّدتين.';
    }),icon:const Icon(Icons.lightbulb_outline),label:const Text('تلميح')),
    _reset(()=>setState((){game=VipMatch(rng);selected=null;hint={};message='';}))
  ]);
}

class VipPipesGame extends StatefulWidget{
  const VipPipesGame({super.key});
  @override State<VipPipesGame> createState()=>_VipPipesGameState();
}
class _VipPipesGameState extends State<VipPipesGame>{
  final rng=Random();late VipPipes game;
  @override void initState(){super.initState();game=VipPipes.start(rng);}
  @override Widget build(BuildContext context){
    final flow=game.connected;
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _head('🔧 توصيل الأنابيب'),_note('دوّر الأنابيب حتى يصل الماء من أول خانة أعلى اليسار إلى آخر خانة أسفل اليمين.'),
      _note(game.won?'🏆 وصل الماء!':'الحركات: ${game.moves}'),
      const Align(alignment:Alignment.centerLeft,child:Text('↘ مدخل الماء',style:TextStyle(color:Colors.lightBlueAccent))),
      _grid(5,(i)=>Padding(padding:const EdgeInsets.all(1),child:Material(
        borderRadius:BorderRadius.circular(5),color:_rose,child:GestureDetector(key:ValueKey('pipe-cell-$i'),behavior:HitTestBehavior.opaque,
          onTap:()=>setState(()=>game.turn(i)),child:CustomPaint(painter:_PipePainter(game.masks[i],flow.contains(i),i==0||i==24),child:const SizedBox.expand()))))),
      const Align(alignment:Alignment.centerRight,child:Text('مخرج الماء ↗',style:TextStyle(color:Colors.lightBlueAccent))),
      _reset(()=>setState(()=>game=VipPipes.start(rng)))
    ]);
  }
}
class _PipePainter extends CustomPainter{
  final int mask;final bool wet,terminal;
  const _PipePainter(this.mask,this.wet,this.terminal);
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width/2,size.height/2),w=size.shortestSide;
    final outer=Paint()..color=const Color(0xffa47b52)..strokeWidth=w*.33..strokeCap=StrokeCap.round;
    final inside=Paint()..color=(wet?const Color(0xff6edaff):const Color(0xff40302c))..strokeWidth=w*.19..strokeCap=StrokeCap.round;
    final points={VipPipes.north:Offset(center.dx,0),VipPipes.east:Offset(size.width,center.dy),
      VipPipes.south:Offset(center.dx,size.height),VipPipes.west:Offset(0,center.dy)};
    for(final entry in points.entries){if((mask&entry.key)!=0)canvas.drawLine(center,entry.value,outer);}
    for(final entry in points.entries){if((mask&entry.key)!=0)canvas.drawLine(center,entry.value,inside);}
    if(terminal){canvas.drawCircle(center,w*.095,Paint()..color=wet?Colors.white:_gold);}
  }
  @override bool shouldRepaint(covariant _PipePainter old)=>old.mask!=mask||old.wet!=wet||old.terminal!=terminal;
}

class VipHockeyGame extends StatefulWidget{
  const VipHockeyGame({super.key});
  @override State<VipHockeyGame> createState()=>_VipHockeyGameState();
}
class _VipHockeyGameState extends State<VipHockeyGame>{
  VipHockey game=VipHockey();Timer? timer;bool active=false;
  void toggle(){
    if(game.ended)return;
    if(active){timer?.cancel();setState(()=>active=false);return;}
    setState(()=>active=true);
    timer=Timer.periodic(const Duration(milliseconds:18),(t){
      if(!mounted){t.cancel();return;}
      setState((){game.step();if(game.ended){active=false;t.cancel();}});
    });
  }
  void aim(Offset p,double width){
    if(width>0)setState(()=>game.aim(p.dx/width*VipHockey.width,p.dy/width*VipHockey.width));
  }
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🏒 هوكي الطاولة'),
    Wrap(key:const ValueKey('hockey-score'),alignment:WrapAlignment.center,spacing:14,runSpacing:4,children:[
      Text('أنت: ${game.player}',style:const TextStyle(color:_gold,fontSize:18,fontWeight:FontWeight.bold)),
      Text('الكمبيوتر: ${game.computer}',style:const TextStyle(color:Colors.pinkAccent,fontSize:18,fontWeight:FontWeight.bold)),
    ]),
    if(game.ended)_note(game.won?'🏆 ربحت!':'فاز الكمبيوتر'),
    _note('اسحب المضرب الذهبي في النصف السفلي. الهدف: 5 نقاط.'),
    LayoutBuilder(builder:(context,c){
      final width=min(c.maxWidth,MediaQuery.sizeOf(context).height*.43*VipHockey.width/VipHockey.height);
      final height=width*VipHockey.height/VipHockey.width;
      return Center(child:SizedBox(key:const ValueKey('hockey-field'),width:width,height:height,child:Stack(children:[
        Positioned.fill(child:CustomPaint(painter:_HockeyPainter(game))),
        // The lower half owns the drag immediately so the parent page cannot steal the player's movement.
        Positioned(left:0,right:0,bottom:0,height:height/2,child:RawGestureDetector(
          behavior:HitTestBehavior.opaque,
          gestures:<Type,GestureRecognizerFactory>{
            EagerGestureRecognizer:GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              ()=>EagerGestureRecognizer(),(recognizer){}),
          },
          child:Listener(behavior:HitTestBehavior.opaque,
            onPointerDown:(e)=>aim(e.localPosition+Offset(0,height/2),width),
            onPointerMove:(e)=>aim(e.localPosition+Offset(0,height/2),width),
          ),
        )),
      ])));
    }),
    const SizedBox(height:10),
    FilledButton(key:const ValueKey('hockey-start'),onPressed:game.ended?null:toggle,child:Text(active?'إيقاف مؤقت':'ابدأ اللعب')),
    _reset(()=>setState((){timer?.cancel();active=false;game=VipHockey();}))
  ]);
}
class _HockeyPainter extends CustomPainter{
  final VipHockey g;
  const _HockeyPainter(this.g);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/VipHockey.width,size.height/VipHockey.height);
    final p=Paint()..color=const Color(0xff183f49);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0,0,300,350),const Radius.circular(8)),p);
    p..color=const Color(0xff64b8bc)..strokeWidth=1.5;
    canvas.drawLine(const Offset(0,175),const Offset(300,175),p);
    p.style=PaintingStyle.stroke;canvas.drawCircle(const Offset(150,175),43,p);p.style=PaintingStyle.fill;
    p.color=const Color(0xff131a24);canvas.drawRect(const Rect.fromLTWH(105,0,90,10),p);canvas.drawRect(const Rect.fromLTWH(105,340,90,10),p);
    p.color=_gold;canvas.drawCircle(Offset(g.px,g.py),VipHockey.malletRadius,p);
    p.color=const Color(0xffee7293);canvas.drawCircle(Offset(g.bx,g.by),VipHockey.malletRadius,p);
    p.color=const Color(0xfff9ead2);canvas.drawCircle(Offset(g.x,g.y),VipHockey.puckRadius,p);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _HockeyPainter old)=>true;
}

