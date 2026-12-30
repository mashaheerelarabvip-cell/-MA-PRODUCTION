import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_batch_seven_logic.dart';

const _gold=Color(0xffe5c477);
const _navy=Color(0xff182533);
Widget _title(String text)=>Text(text,textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontWeight:FontWeight.bold,fontSize:23));
Widget _note(String text)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Text(text,textAlign:TextAlign.center));
Widget _reset(VoidCallback action)=>OutlinedButton.icon(onPressed:action,icon:const Icon(Icons.refresh),label:const Text('لعبة جديدة'));
Widget _canvas(Widget child,{double ratio=1})=>AspectRatio(aspectRatio:ratio,child:Container(
  clipBehavior:Clip.antiAlias,decoration:BoxDecoration(color:_navy,borderRadius:BorderRadius.circular(12),border:Border.all(color:_gold)),child:child));

class VipMiniGolfGame extends StatefulWidget{
  const VipMiniGolfGame({super.key});
  @override State<VipMiniGolfGame> createState()=>_VipMiniGolfState();
}
class _VipMiniGolfState extends State<VipMiniGolfGame>{
  VipMiniGolf g=VipMiniGolf();
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('⛳ ميني غولف'),_note('المس الملعب لتحديد الاتجاه، واضبط قوة الضربة. أوصل الكرة إلى الحفرة خلال 8 ضربات.'),
    _note('الملعب: ${g.course+1}/3 • الضربات: ${g.strokes}/8 • المجموع: ${g.total}'),
    LayoutBuilder(builder:(context,c)=>GestureDetector(key:const ValueKey('mini-golf-board'),behavior:HitTestBehavior.opaque,
      onTapDown:(d)=>setState(()=>g.aim(d.localPosition.dx/c.maxWidth*VipMiniGolf.width,d.localPosition.dy/c.maxWidth*VipMiniGolf.width)),
      child:_canvas(CustomPaint(painter:_GolfPainter(g)),ratio:VipMiniGolf.width/VipMiniGolf.height))),
    _note('قوة الضربة: ${(100*g.power).round()}%'),
    Slider(key:const ValueKey('mini-golf-power'),value:g.power,min:.1,max:1,onChanged:g.sunk||g.failed?null:(v)=>setState(()=>g.power=v)),
    FilledButton(key:const ValueKey('mini-golf-shot'),onPressed:g.sunk||g.failed?null:()=>setState(g.shoot),child:const Text('اضرب الكرة')),
    if(g.sunk||g.failed)...[
      _note(g.sunk?'✓ دخلت الكرة الحفرة!':'انتهت ضربات هذا الملعب.'),
      if(!g.ended)FilledButton(onPressed:()=>setState(g.next),child:const Text('الملعب التالي'))
      else _note('انتهت الجولة • المجموع: ${g.total} ضربة'),
    ],
    _reset(()=>setState(()=>g=VipMiniGolf())),
  ]);
}
class _GolfPainter extends CustomPainter{
  final VipMiniGolf g;_GolfPainter(this.g);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/VipMiniGolf.width,size.height/VipMiniGolf.height);
    final p=Paint()..color=const Color(0xff28613f);
    canvas.drawRect(const Rect.fromLTWH(0,0,VipMiniGolf.width,VipMiniGolf.height),p);
    for(int i=0;i<6;i++){p.color=i.isEven?const Color(0xff28613f):const Color(0xff306b47);canvas.drawRect(Rect.fromLTWH(0,i*45.0,300,45),p);}
    p.color=const Color(0xffa89068);
    for(final b in VipMiniGolf.barriers[g.course]){canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(b.$1,b.$2,b.$3,b.$4),const Radius.circular(5)),p);}
    p.color=const Color(0xff122219);canvas.drawCircle(Offset(g.hole.$1,g.hole.$2),10,p);
    p.color=Colors.white70;canvas.drawLine(Offset(g.hole.$1,g.hole.$2),Offset(g.hole.$1,g.hole.$2-26),p..strokeWidth=2);
    p.color=_gold;final flag=Path()..moveTo(g.hole.$1,g.hole.$2-26)..lineTo(g.hole.$1+18,g.hole.$2-21)..lineTo(g.hole.$1,g.hole.$2-15)..close();canvas.drawPath(flag,p);
    p.color=Colors.white38;p.strokeWidth=1.5;
    for(int i=1;i<g.trail.length;i++){canvas.drawLine(Offset(g.trail[i-1].$1,g.trail[i-1].$2),Offset(g.trail[i].$1,g.trail[i].$2),p);}
    final radians=g.angle*pi/180;
    p.color=_gold;p.strokeWidth=2;canvas.drawLine(Offset(g.x,g.y),Offset(g.x+cos(radians)*35,g.y+sin(radians)*35),p);
    p.color=Colors.white;canvas.drawCircle(Offset(g.x,g.y),6,p);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _GolfPainter oldDelegate)=>true;
}

class VipLightMazeGame extends StatefulWidget{
  const VipLightMazeGame({super.key});
  @override State<VipLightMazeGame> createState()=>_VipMazeState();
}
class _VipMazeState extends State<VipLightMazeGame>{
  final random=Random();late VipLightMaze g=VipLightMaze(random);
  void move(int d)=>setState(()=>g.move(d));
  Widget arrow(int d,IconData icon)=>FilledButton(key:ValueKey('maze-arrow-$d'),onPressed:g.won?null:()=>move(d),child:Icon(icon));
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('💡 متاهة الضوء'),_note('وجّه النقطة الذهبية إلى بوابة الخروج الخضراء. كل متاهة مختلفة.'),
    _note('الخطوات: ${g.moves}'),
    _canvas(CustomPaint(painter:_MazePainter(g))),
    const SizedBox(height:10),
    Directionality(textDirection:TextDirection.ltr,child:Column(children:[
      arrow(0,Icons.keyboard_arrow_up),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[arrow(3,Icons.keyboard_arrow_left),const SizedBox(width:8),arrow(2,Icons.keyboard_arrow_down),const SizedBox(width:8),arrow(1,Icons.keyboard_arrow_right)]),
    ])),
    if(g.won)_note('🏆 وجدت المخرج!'),
    _reset(()=>setState(()=>g=VipLightMaze(random))),
  ]);
}
class _MazePainter extends CustomPainter{
  final VipLightMaze g;_MazePainter(this.g);
  @override void paint(Canvas canvas,Size size){
    final side=size.width/VipLightMaze.size,p=Paint();
    for(int i=0;i<g.walls.length;i++){
      final x=(i%VipLightMaze.size)*side,y=(i~/VipLightMaze.size)*side,b=g.walls[i];
      if(g.visited.contains(i)){p.color=const Color(0xff384858);canvas.drawRect(Rect.fromLTWH(x,y,side,side),p);}
      if(i==g.walls.length-1){p.color=const Color(0xff508866);canvas.drawRect(Rect.fromLTWH(x+3,y+3,side-6,side-6),p);}
      p.color=Colors.white70;p.strokeWidth=2;
      if((b&1)!=0)canvas.drawLine(Offset(x,y),Offset(x+side,y),p);
      if((b&2)!=0)canvas.drawLine(Offset(x+side,y),Offset(x+side,y+side),p);
      if((b&4)!=0)canvas.drawLine(Offset(x,y+side),Offset(x+side,y+side),p);
      if((b&8)!=0)canvas.drawLine(Offset(x,y),Offset(x,y+side),p);
    }
    p.color=_gold;canvas.drawCircle(Offset((g.position%VipLightMaze.size+.5)*side,(g.position~/VipLightMaze.size+.5)*side),side*.26,p);
  }
  @override bool shouldRepaint(covariant _MazePainter oldDelegate)=>true;
}

class VipRingTossGame extends StatefulWidget{
  const VipRingTossGame({super.key});
  @override State<VipRingTossGame> createState()=>_VipRingState();
}
class _VipRingState extends State<VipRingTossGame>{
  final random=Random();late VipRingToss g=VipRingToss(random);
  Timer? timer;bool running=false;
  void toggle(){
    if(g.ended)return;
    if(running){timer?.cancel();setState(()=>running=false);return;}
    setState(()=>running=true);
    timer=Timer.periodic(const Duration(milliseconds:36),(t){
      if(!mounted){t.cancel();return;}
      setState(g.step);
    });
  }
  void toss(){if(!running||g.ended)return;setState(g.toss);if(g.ended){timer?.cancel();setState(()=>running=false);}}
  void reset(){timer?.cancel();setState((){running=false;g=VipRingToss(random);});}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('⭕ رمي الحلقات'),_note('ارمِ الحلقة عندما يمر المؤشر داخل المنطقة الذهبية. إصابة المركز تضاعف النقاط.'),
    _note('الرميات: ${g.attempts}/10 • الإصابات: ${g.hits} • النقاط: ${g.score}'),
    _canvas(CustomPaint(painter:_RingPainter(g)),ratio:2.1),
    if(g.lastHit!=null)_note(g.lastHit!?'✓ إصابة جميلة!':'حاول توقيت الرمية من جديد.'),
    Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
      FilledButton(key:const ValueKey('ring-toss-start'),onPressed:g.ended?null:toggle,child:Text(running?'إيقاف مؤقت':'ابدأ اللعب')),
      FilledButton(key:const ValueKey('ring-toss-shot'),onPressed:running&&!g.ended?toss:null,child:const Text('ارمِ الحلقة')),
    ]),
    if(g.ended)_note('انتهت الجولة • نتيجتك: ${g.score}'),
    _reset(reset),
  ]);
}
class _RingPainter extends CustomPainter{
  final VipRingToss g;_RingPainter(this.g);
  @override void paint(Canvas canvas,Size size){
    final y=size.height*.54,left=15.0,right=size.width-15,w=right-left;
    final p=Paint()..color=const Color(0xff516277);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(left,y-12,right,y+12),const Radius.circular(12)),p);
    p.color=_gold;canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(left+(g.target-g.tolerance)*w,y-12,left+(g.target+g.tolerance)*w,y+12),const Radius.circular(9)),p);
    p.color=Colors.white;canvas.drawCircle(Offset(left+g.marker*w,y-30),10,p..style=PaintingStyle.stroke..strokeWidth=4);
    canvas.drawLine(Offset(left+g.marker*w,y-18),Offset(left+g.marker*w,y+16),p..strokeWidth=2);
  }
  @override bool shouldRepaint(covariant _RingPainter oldDelegate)=>true;
}

class VipWordBuildGame extends StatefulWidget{
  const VipWordBuildGame({super.key});
  @override State<VipWordBuildGame> createState()=>_VipWordBuildState();
}
class _VipWordBuildState extends State<VipWordBuildGame>{
  final random=Random();late VipWordBuild g=VipWordBuild(random);String feedback='';
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('🔤 تركيب الكلمات'),_note('رتّب الحروف العربية وفق التلميح. ثماني كلمات في كل جولة.'),
    _note('الكلمة: ${g.index+1}/8 • النقاط: ${g.score}'),
    Text(g.clue,textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:21)),
    Container(width:double.infinity,margin:const EdgeInsets.symmetric(vertical:10),padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:_navy,borderRadius:BorderRadius.circular(12)),
      child:Text(g.entry.isEmpty?'اختر الحروف':g.entry,textDirection:TextDirection.rtl,textAlign:TextAlign.center,style:const TextStyle(fontSize:24,color:_gold))),
    Wrap(alignment:WrapAlignment.center,spacing:7,runSpacing:7,children:[
      for(int i=0;i<g.letters.length;i++)FilledButton(key:ValueKey('word-build-letter-$i'),
        onPressed:g.solved||g.selected.contains(i)?null:()=>setState(()=>g.choose(i)),
        child:Text(g.letters[i],style:const TextStyle(fontSize:23))),
    ]),
    Wrap(alignment:WrapAlignment.center,spacing:8,children:[
      OutlinedButton(key:const ValueKey('word-build-undo'),onPressed:g.solved||g.selected.isEmpty?null:()=>setState(g.undo),child:const Text('تراجع')),
      FilledButton(key:const ValueKey('word-build-check'),onPressed:g.solved||g.selected.length!=g.letters.length?null:()=>setState(()=>feedback=g.check()?'✓ صحيح!':'جرّب ترتيباً آخر.'),child:const Text('تحقّق')),
    ]),
    if(feedback.isNotEmpty)_note(feedback),
    if(g.solved&&!g.ended)FilledButton(key:const ValueKey('word-build-next'),onPressed:()=>setState((){g.next();feedback='';}),child:const Text('الكلمة التالية')),
    if(g.ended)_note('🏆 أكملت الكلمات الثماني!'),
    _reset(()=>setState((){g=VipWordBuild(random);feedback='';})),
  ]);
}

class VipSequenceGame extends StatefulWidget{
  const VipSequenceGame({super.key});
  @override State<VipSequenceGame> createState()=>_VipSequenceState();
}
class _VipSequenceState extends State<VipSequenceGame>{
  final random=Random();late VipSequence g=VipSequence(random);
  Timer? timer;int highlighted=-1,showIndex=0;
  String phase='idle';
  void show(){
    timer?.cancel();
    setState((){phase='show';showIndex=0;highlighted=-1;});
    // An on frame then a clear frame also makes repeated symbols distinguishable.
    timer=Timer.periodic(const Duration(milliseconds:460),(t){
      if(!mounted){t.cancel();return;}
      setState((){
        if(highlighted!=-1){highlighted=-1;showIndex++;return;}
        if(showIndex>=g.sequence.length){phase='play';t.cancel();return;}
        highlighted=g.sequence[showIndex];
      });
    });
  }
  void choose(int cell){
    if(phase!='play')return;
    setState((){
      g.choose(cell);
      if(g.ended)phase='ended';
      else if(g.roundComplete)phase='next';
    });
  }
  void reset(){timer?.cancel();setState((){g=VipSequence(random);phase='idle';highlighted=-1;});}
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('✨ ذاكرة التسلسل'),_note('احفظ ترتيب الأرقام التي تضيء ثم اضغط عليها بالترتيب نفسه.'),
    _note('المراحل المكتملة: ${g.completed}/9 • طول التسلسل: ${g.sequence.length}'),
    Text(switch(phase){'show'=>'راقب الأضواء…','play'=>'دورك: كرّر التسلسل','next'=>'✓ نجحت!','ended'=>g.won?'🏆 أكملت التحدّي!':'ترتيب غير صحيح، جرّب من جديد.',_=>'ابدأ لعرض التسلسل.'},textAlign:TextAlign.center,style:const TextStyle(color:_gold,fontSize:18)),
    const SizedBox(height:10),
    Directionality(textDirection:TextDirection.ltr,child:LayoutBuilder(builder:(context,c)=>Wrap(spacing:8,runSpacing:8,children:[
      for(int i=0;i<6;i++)SizedBox(width:(c.maxWidth-16)/3,height:70,child:OutlinedButton(
        key:ValueKey('sequence-cell-$i'),
        style:OutlinedButton.styleFrom(backgroundColor:highlighted==i?_gold:_navy,disabledBackgroundColor:highlighted==i?_gold:_navy,foregroundColor:highlighted==i?Colors.black:Colors.white,
          side:BorderSide(color:highlighted==i?Colors.white:_gold)),
        onPressed:phase=='play'?()=>choose(i):null,
        // Disabled foreground styling is overridden for the showing phase.
        child:Text('${i+1}',style:TextStyle(fontSize:25,color:highlighted==i?Colors.black:Colors.white)),
      )),
    ]))),
    const SizedBox(height:8),
    if(phase=='idle')FilledButton(key:const ValueKey('sequence-start'),onPressed:show,child:const Text('ابدأ')),
    if(phase=='next')FilledButton(key:const ValueKey('sequence-next'),onPressed:(){g.next();show();},child:const Text('المرحلة التالية')),
    _reset(reset),
  ]);
}
