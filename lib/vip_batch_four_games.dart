import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_puzzle_batch.dart';
import 'vip_sport_batch.dart';

const _gold=Color(0xffe5c477);
const _rose=Color(0xff452430);
const _dark=Color(0xff21101a);
Widget _head(String title)=>Text(title,textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:23,fontWeight:FontWeight.bold));
Widget _note(String text)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Text(text,textAlign:TextAlign.center));
Widget _reset(VoidCallback onPressed)=>Padding(padding:const EdgeInsets.only(top:12),child:OutlinedButton.icon(
  onPressed:onPressed,icon:const Icon(Icons.refresh),label:const Text('لعبة جديدة')));
Widget _grid(int n,Widget Function(int) cell)=>Directionality(textDirection:TextDirection.ltr,
  child:AspectRatio(aspectRatio:1,child:Column(children:[
    for(int r=0;r<n;r++)Expanded(child:Row(children:[for(int c=0;c<n;c++)Expanded(child:cell(r*n+c))]))
  ])));

class VipSudokuGame extends StatefulWidget{
  const VipSudokuGame({super.key});
  @override State<VipSudokuGame> createState()=>_VipSudokuGameState();
}
class _VipSudokuGameState extends State<VipSudokuGame>{
  final rng=Random();late VipSudoku game;int? selected;
  @override void initState(){super.initState();game=VipSudoku.start(rng);}
  void enter(int n){if(selected!=null)setState(()=>game.put(selected!,n));}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🔢 سودوكو'),_note('ضع الأرقام من 1 إلى 9 دون تكرار في الصف والعمود والمربع'),
    _note(game.won?'🏆 أحسنت! حللت اللغز':'الخانات الفارغة: ${game.remaining}'),
    _grid(9,(i){
      final r=i~/9,c=i%9,given=game.givens[i]!=0,v=game.cells[i];
      return Semantics(label:'خانة ${r+1}، ${c+1}',child:Material(
        color:selected==i?const Color(0xff785c37):given?_rose:_dark,
        child:InkWell(key:ValueKey('sudoku-cell-$i'),onTap:()=>setState(()=>selected=i),
          child:Container(decoration:BoxDecoration(border:Border(
            top:BorderSide(width:r%3==0?1.7:.4,color:_gold),
            left:BorderSide(width:c%3==0?1.7:.4,color:_gold),
            right:BorderSide(width:c==8?1.7:0,color:_gold),
            bottom:BorderSide(width:r==8?1.7:0,color:_gold))),
            child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text(v==0?'':'$v',
              style:TextStyle(fontSize:22,fontWeight:given?FontWeight.bold:FontWeight.normal,
                color:game.wrong(i)?Colors.redAccent:given?_gold:Colors.white))))))));
    }),
    const SizedBox(height:10),
    Wrap(alignment:WrapAlignment.center,spacing:5,runSpacing:5,children:[
      for(int n=1;n<=9;n++)SizedBox(width:48,height:44,child:OutlinedButton(
        key:ValueKey('sudoku-number-$n'),style:OutlinedButton.styleFrom(padding:EdgeInsets.zero),
        onPressed:selected!=null&&!game.won&&game.givens[selected!]==0?()=>enter(n):null,child:Text('$n'))),
      OutlinedButton(onPressed:selected!=null&&!game.won&&game.givens[selected!]==0?()=>enter(0):null,child:const Text('مسح'))
    ]),
    _note('الأرقام الذهبية ثابتة، والأحمر يعني إجابة غير صحيحة.'),
    _reset(()=>setState((){game=VipSudoku.start(rng);selected=null;}))
  ]);
}

class VipMinesGame extends StatefulWidget{
  const VipMinesGame({super.key});
  @override State<VipMinesGame> createState()=>_VipMinesGameState();
}
class _VipMinesGameState extends State<VipMinesGame>{
  final rng=Random();late VipMines game;bool flagMode=false;
  @override void initState(){super.initState();game=VipMines(rng);}
  void tap(int i)=>setState((){if(flagMode){game.flag(i);}else{game.reveal(i);}});
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🧩 كشف الألغام'),_note('افتح كل الخانات الآمنة. الرقم يدلّ على عدد الألغام المجاورة.'),
    _note(game.won?'🏆 ربحت!':game.lost?'انتهت المحاولة • جرّب مجدداً':'أعلام: ${game.flags.length}/10 • خانات آمنة: ${game.opened.length}/54'),
    Wrap(alignment:WrapAlignment.center,spacing:8,children:[
      ChoiceChip(key:const ValueKey('mines-reveal-mode'),label:const Text('كشف'),selected:!flagMode,onSelected:(_)=>setState(()=>flagMode=false)),
      ChoiceChip(key:const ValueKey('mines-flag-mode'),label:const Text('🚩 وضع علم'),selected:flagMode,onSelected:(_)=>setState(()=>flagMode=true))
    ]),
    const SizedBox(height:8),
    _grid(8,(i){
      final open=game.opened.contains(i),mine=game.lost&&(game.mines?.contains(i)??false),flag=game.flags.contains(i),near=game.near(i);
      return Padding(padding:const EdgeInsets.all(1),child:Material(
        color:game.exploded==i?Colors.redAccent:open?const Color(0xff594337):_rose,
        borderRadius:BorderRadius.circular(4),child:InkWell(
          key:ValueKey('mines-cell-$i'),onTap:()=>tap(i),onLongPress:()=>setState(()=>game.flag(i)),
          child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text(mine?'✹':flag?'🚩':open&&near>0?'$near':'',
            style:TextStyle(fontSize:20,color:mine?Colors.white:open?_gold:Colors.white)))))));
    }),
    _reset(()=>setState((){game=VipMines(rng);flagMode=false;}))
  ]);
}

Widget _tile(DominoTile t,{bool selected=false,bool enabled=true,VoidCallback? onTap,Key? key})=>Material(
  color:enabled?const Color(0xfff5e2ba):const Color(0xffac9a7b),borderRadius:BorderRadius.circular(7),
  child:InkWell(key:key,onTap:onTap,borderRadius:BorderRadius.circular(7),child:Container(
    width:59,height:38,decoration:BoxDecoration(border:Border.all(color:selected?const Color(0xff00a96f):const Color(0xff907040),width:selected?3:1),
      borderRadius:BorderRadius.circular(7)),child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
        Text('${t.a}',style:const TextStyle(color:Colors.black,fontSize:19,fontWeight:FontWeight.bold)),
        Container(width:1,height:26,color:Colors.black54),
        Text('${t.b}',style:const TextStyle(color:Colors.black,fontSize:19,fontWeight:FontWeight.bold)),
      ]))));
class VipDominoGame extends StatefulWidget{
  const VipDominoGame({super.key});
  @override State<VipDominoGame> createState()=>_VipDominoGameState();
}
class _VipDominoGameState extends State<VipDominoGame>{
  final rng=Random();late VipDomino game;DominoTile? selected;String note='';
  @override void initState(){super.initState();game=VipDomino.start(rng);}
  void play(DominoSide side){
    final tile=selected;if(tile==null||!game.humanTurn)return;
    setState((){
      if(game.play(tile,side)){selected=null;note=game.computer();}
    });
  }
  void pass(){
    setState((){if(game.pass()){selected=null;note=game.computer();}});
  }
  @override Widget build(BuildContext context){
    final result=game.result,sides=selected==null?<DominoSide>[]:game.sides(selected!);
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _head('🁫 الدومينو'),_note('طابق رقم إحدى قطعك مع طرف السلسلة • ضد الكمبيوتر'),
      _note(switch(result){1=>'🏆 ربحت!',-1=>'فاز الكمبيوتر',0=>'تعادل',_=>'دورك • الكمبيوتر: ${game.bot.length} قطع • السحب: ${game.stock.length}'}),
      if(note.isNotEmpty)_note(note),
      _note(game.chain.isEmpty?'ابدأ بأي قطعة':'الطرف الأيسر: ${game.left}  |  الطرف الأيمن: ${game.right}'),
      if(game.chain.isNotEmpty)Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(
        color:const Color(0xff144a37),borderRadius:BorderRadius.circular(10)),child:Directionality(textDirection:TextDirection.ltr,
        child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
          for(final t in game.chain)Padding(padding:const EdgeInsets.all(2),child:_tile(t))
        ])))),
      const SizedBox(height:10),
      const Text('قطعك',style:TextStyle(color:_gold,fontWeight:FontWeight.bold)),
      Directionality(textDirection:TextDirection.ltr,child:Wrap(spacing:6,runSpacing:6,alignment:WrapAlignment.center,children:[
        for(int i=0;i<game.human.length;i++)_tile(game.human[i],key:ValueKey('domino-tile-$i'),
          selected:selected==game.human[i],enabled:game.sides(game.human[i]).isNotEmpty,
          onTap:result==null&&game.humanTurn&&game.sides(game.human[i]).isNotEmpty?()=>setState(()=>selected=game.human[i]):null)
      ])),
      if(selected!=null)Wrap(spacing:6,children:[
        OutlinedButton(key:const ValueKey('domino-left'),onPressed:sides.contains(DominoSide.left)?()=>play(DominoSide.left):null,child:const Text('الطرف الأيسر')),
        FilledButton(key:const ValueKey('domino-right'),onPressed:sides.contains(DominoSide.right)?()=>play(DominoSide.right):null,child:const Text('الطرف الأيمن')),
      ]),
      Wrap(spacing:6,children:[
        OutlinedButton(onPressed:result==null&&!game.canPlay&&game.stock.isNotEmpty?()=>setState((){game.draw();selected=null;}):null,child:const Text('اسحب قطعة')),
        OutlinedButton(onPressed:result==null&&!game.canPlay&&game.stock.isEmpty?pass:null,child:const Text('مرّر الدور')),
      ]),
      _reset(()=>setState((){game=VipDomino.start(rng);selected=null;note='';}))
    ]);
  }
}

class VipBricksGame extends StatefulWidget{
  const VipBricksGame({super.key});
  @override State<VipBricksGame> createState()=>_VipBricksGameState();
}
class _VipBricksGameState extends State<VipBricksGame>{
  VipBricks game=VipBricks();Timer? timer;bool paused=false;
  void run(){
    timer?.cancel();paused=false;
    timer=Timer.periodic(const Duration(milliseconds:19),(t){
      if(!mounted){t.cancel();return;}
      setState(game.step);if(!game.active)t.cancel();
    });
  }
  void action(){
    if(game.ended)return;
    if(game.active&&!paused){timer?.cancel();setState(()=>paused=true);return;}
    if(!game.active)game.launch();
    setState(run);
  }
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🧱 تكسير المكعبات'),_note('حرّك المضرب بلمسة أو بالسحب؛ حافظ على الكرة حتى تكسر كل المكعبات.'),
    _note(game.won?'🏆 ربحت!':game.lost?'انتهت المحاولة':'النقاط: ${game.score} • المحاولات المتبقية: ${game.lives}'),
    LayoutBuilder(builder:(context,c)=>GestureDetector(key:const ValueKey('bricks-table'),
      behavior:HitTestBehavior.opaque,onTapDown:(d)=>setState(()=>game.move(d.localPosition.dx/c.maxWidth*VipBricks.width)),
      onHorizontalDragUpdate:(d)=>setState(()=>game.move(d.localPosition.dx/c.maxWidth*VipBricks.width)),
      child:AspectRatio(aspectRatio:VipBricks.width/VipBricks.height,child:CustomPaint(painter:_BricksPainter(game))))),
    const SizedBox(height:8),
    Wrap(alignment:WrapAlignment.center,spacing:8,children:[
      OutlinedButton(onPressed:game.ended?null:()=>setState(()=>game.move(game.paddle-24)),child:const Icon(Icons.arrow_back)),
      FilledButton(key:const ValueKey('bricks-action'),onPressed:game.ended?null:action,
        child:Text(game.active?(paused?'تابع':'إيقاف مؤقت'):'أطلق الكرة')),
      OutlinedButton(onPressed:game.ended?null:()=>setState(()=>game.move(game.paddle+24)),child:const Icon(Icons.arrow_forward)),
    ]),
    _reset(()=>setState((){timer?.cancel();game=VipBricks();paused=false;}))
  ]);
}
class _BricksPainter extends CustomPainter{
  final VipBricks game;
  const _BricksPainter(this.game);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/VipBricks.width,size.height/VipBricks.height);
    final p=Paint()..color=const Color(0xff161124);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0,0,300,320),const Radius.circular(9)),p);
    const colors=[Color(0xffd97a86),Color(0xfff4bd66),Color(0xff72c8ac),Color(0xff7599e0),Color(0xffcf94e6)];
    for(final i in game.bricks){
      p.color=colors[i~/VipBricks.cols];
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(VipBricks.left(i),VipBricks.top(i),36,14),const Radius.circular(3)),p);
    }
    p.color=_gold;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(game.paddle-VipBricks.paddleWidth/2,VipBricks.paddleY,VipBricks.paddleWidth,8),const Radius.circular(4)),p);
    p.color=Colors.white;canvas.drawCircle(Offset(game.x,game.y),VipBricks.radius,p);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _BricksPainter oldDelegate)=>true;
}

class VipBowlingGame extends StatefulWidget{
  const VipBowlingGame({super.key});
  @override State<VipBowlingGame> createState()=>_VipBowlingGameState();
}
class _VipBowlingGameState extends State<VipBowlingGame>{
  VipBowling game=VipBowling();Set<int> standing={for(int i=0;i<10;i++)i};
  double aim=0,power=.2;bool charging=false;int direction=1;Timer? timer;int? last;
  void start(){
    if(game.ended||charging)return;
    setState((){charging=true;power=.2;direction=1;});
    timer=Timer.periodic(const Duration(milliseconds:48),(t){
      if(!mounted){t.cancel();return;}
      setState((){
        power=(power+direction*.045).clamp(.05,1.0).toDouble();
        if(power>=1)direction=-1;if(power<=.05)direction=1;
      });
    });
  }
  void throwBall(){
    if(!charging||game.ended)return;
    timer?.cancel();
    setState((){
      charging=false;
      final hits=VipBowling.hits(standing,aim,power);
      if(!game.roll(hits.length))return;
      last=hits.length;standing.removeAll(hits);
      if(!game.ended&&game.maxPins==10)standing={for(int i=0;i<10;i++)i};
    });
  }
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _head('🎳 البولينغ'),_note('عشر جولات • وجّه الكرة نحو الدبابيس وأطلق عند قوة قريبة من 82%'),
    _note(game.ended?'🏆 انتهت المباراة • مجموعك: ${game.score}/300':'الجولة ${game.frame+1}/10 • المجموع: ${game.score}'),
    Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(
      color:const Color(0xff91643e),borderRadius:BorderRadius.circular(12),border:Border.all(color:_gold)),
      child:Column(children:[
        for(int row=3;row>=0;row--)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          for(int i=row*(row+1)~/2;i<(row+1)*(row+2)~/2;i++)
            Padding(padding:const EdgeInsets.all(3),child:Opacity(opacity:standing.contains(i)?1:.22,
              child:SizedBox(width:16,height:28,child:Column(children:[
                Container(width:8,height:8,decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle)),
                Container(width:6,height:4,color:const Color(0xffc84857)),
                Expanded(child:Container(width:15,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(7))))
              ]))))
        ]),
        const SizedBox(height:26),
        Align(alignment:Alignment(aim,0),child:const Icon(Icons.circle,color:Color(0xff3a1528),size:30)),
      ])),
    if(last!=null)_note('آخر رمية: $last دبابيس'),
    _note('التصويب'),
    Slider(key:const ValueKey('bowling-aim'),min:-1,max:1,value:aim,onChanged:game.ended?null:(v)=>setState(()=>aim=v)),
    _note('قوّة الرمية: ${(power*100).round()}%'),
    LinearProgressIndicator(value:power,color:power>=.74&&power<=.90?Colors.greenAccent:_gold),
    const SizedBox(height:8),
    FilledButton(key:const ValueKey('bowling-action'),onPressed:game.ended?null:charging?throwBall:start,
      child:Text(charging?'أطلق الكرة':'جهّز الرمية')),
    const SizedBox(height:8),
    Wrap(spacing:4,runSpacing:4,alignment:WrapAlignment.center,children:[
      for(int i=0;i<10;i++)Container(width:55,padding:const EdgeInsets.all(4),
        decoration:BoxDecoration(color:_rose,borderRadius:BorderRadius.circular(5),border:Border.all(color:game.frame==i?_gold:Colors.white24)),
        child:Column(children:[Text('${i+1}',style:const TextStyle(color:_gold,fontSize:11)),
          Text(game.frames[i].isEmpty?'—':game.frames[i].join(' · '),maxLines:1,overflow:TextOverflow.ellipsis),
          Text(game.frameScore(i)?.toString()??'—',style:const TextStyle(fontSize:11,color:Colors.white70))
        ]))
    ]),
    _reset(()=>setState((){timer?.cancel();game=VipBowling();standing={for(int i=0;i<10;i++)i};aim=0;power=.2;charging=false;last=null;}))
  ]);
}
