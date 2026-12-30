import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_batch_six_logic.dart';

const _gold=Color(0xffe5c477);
const _board=Color(0xff152738);
Widget _heading(String text)=>Text(text,textAlign:TextAlign.center,style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:_gold));
Widget _note(String text)=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Text(text,textAlign:TextAlign.center));
Widget _controls(VoidCallback? left,VoidCallback? right,String id)=>Directionality(textDirection:TextDirection.ltr,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
  FilledButton(key:ValueKey('$id-left'),onPressed:left,child:const Icon(Icons.arrow_left)),
  const SizedBox(width:12),
  FilledButton(key:ValueKey('$id-right'),onPressed:right,child:const Icon(Icons.arrow_right)),
]));
Widget _new(VoidCallback action)=>OutlinedButton.icon(onPressed:action,icon:const Icon(Icons.refresh),label:const Text('لعبة جديدة'));
Widget _frame(Widget child,{double ratio=1})=>AspectRatio(aspectRatio:ratio,child:Container(
  decoration:BoxDecoration(color:_board,border:Border.all(color:_gold.withOpacity(.65)),borderRadius:BorderRadius.circular(12)),
  clipBehavior:Clip.antiAlias,child:child));
Widget _cellGrid(int rows,int cols,Widget Function(int,int) cell)=>Directionality(textDirection:TextDirection.ltr,
  child:Column(children:[for(int r=0;r<rows;r++)Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    for(int c=0;c<cols;c++)Expanded(child:cell(r,c)),
  ]))]));

/// Each game owns one timer, and disposes it immediately on navigation.
abstract class _TimedGameState<T extends StatefulWidget> extends State<T>{
  Timer? _clock;
  bool active=false;
  bool get ended;
  Duration get interval;
  void advance();
  void resetModel();
  void toggle(){
    if(ended)return;
    if(active){_clock?.cancel();setState(()=>active=false);return;}
    setState(()=>active=true);
    _clock=Timer.periodic(interval,(t){
      if(!mounted){t.cancel();return;}
      setState((){advance();if(ended){active=false;t.cancel();}});
    });
  }
  void reset(){_clock?.cancel();setState((){active=false;resetModel();});}
  Widget buttons(String id)=>Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
    FilledButton(key:ValueKey('$id-start'),onPressed:ended?null:toggle,child:Text(active?'إيقاف مؤقت':'ابدأ اللعب')),
    _new(reset),
  ]);
  @override void dispose(){_clock?.cancel();super.dispose();}
}

class VipPaddleGame extends StatefulWidget{
  const VipPaddleGame({super.key});
  @override State<VipPaddleGame> createState()=>_VipPaddleGameState();
}
class _VipPaddleGameState extends _TimedGameState<VipPaddleGame>{
  VipPaddle g=VipPaddle();
  @override bool get ended=>g.ended;
  @override Duration get interval=>const Duration(milliseconds:25);
  @override void advance()=>g.step();
  @override void resetModel()=>g=VipPaddle();
  void aim(double x,double w){if(!ended&&w>0)setState(()=>g.aim(x/w));}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _heading('🏓 تنس الطاولة'),_note('حرّك المضرب الذهبي يميناً ويساراً. أول من يسجل 7 نقاط يفوز.'),
    _note('أنت ${g.player} • الكمبيوتر ${g.opponent}'),
    LayoutBuilder(builder:(context,c)=>GestureDetector(
      key:const ValueKey('paddle-field'),behavior:HitTestBehavior.opaque,
      onTapDown:(d)=>aim(d.localPosition.dx,c.maxWidth),onHorizontalDragUpdate:(d)=>aim(d.localPosition.dx,c.maxWidth),
      child:_frame(CustomPaint(painter:_PaddlePainter(g)),ratio:1.1))),
    const SizedBox(height:8),
    _controls(ended?null:()=>setState(()=>g.move(-1)),ended?null:()=>setState(()=>g.move(1)),'paddle'),
    if(ended)_note(g.player>=7?'🏆 ربحت!':'فاز الكمبيوتر'),
    buttons('paddle'),
  ]);
}
class _PaddlePainter extends CustomPainter{
  final VipPaddle g;_PaddlePainter(this.g);
  @override void paint(Canvas canvas,Size size){
    final w=size.width,h=size.height,p=Paint()..color=const Color(0xff2d6578)..strokeWidth=2;
    canvas.drawLine(Offset(0,h/2),Offset(w,h/2),p);
    void paddle(double x,double y,Color color){p.color=color;canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset(x*w,y*h),width:w*.26,height:9),const Radius.circular(4)),p);}
    paddle(g.cpu,.075,Colors.pinkAccent);paddle(g.paddle,.925,_gold);
    p.color=Colors.white;canvas.drawCircle(Offset(g.ballX*w,g.ballY*h),w*.025,p);
  }
  @override bool shouldRepaint(covariant _PaddlePainter old)=>true;
}

class VipSpaceGame extends StatefulWidget{
  const VipSpaceGame({super.key});
  @override State<VipSpaceGame> createState()=>_VipSpaceGameState();
}
class _VipSpaceGameState extends _TimedGameState<VipSpaceGame>{
  final random=Random();late VipSpace g=VipSpace(random);
  @override bool get ended=>g.ended;
  @override Duration get interval=>const Duration(milliseconds:650);
  @override void advance()=>g.step();
  @override void resetModel()=>g=VipSpace(random);
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _heading('🚀 مغامرة الفضاء'),_note('تجنّب الصخور واجمع الوقود حتى تصل إلى نهاية الرحلة.'),
    _note('الرحلة: ${g.tick}/45 • الطاقة: ${g.health} • النقاط: ${g.score}'),
    _frame(_cellGrid(6,5,(r,c){
      final hits=g.items.where((v)=>v.lane==c&&v.row==r);
      return DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.white12)),child:Center(
        child:Text(r==5&&c==g.lane?'🚀':hits.isEmpty?'·':hits.first.fuel?'⚡':'☄️',style:const TextStyle(fontSize:24))));
    }),ratio:1.05),
    const SizedBox(height:8),
    _controls(ended?null:()=>setState(()=>g.move(-1)),ended?null:()=>setState(()=>g.move(1)),'space'),
    if(ended)_note(g.won?'🏆 وصلت بسلام!':'نفدت الطاقة'),
    buttons('space'),
  ]);
}

class VipBlocksGame extends StatefulWidget{
  const VipBlocksGame({super.key});
  @override State<VipBlocksGame> createState()=>_VipBlocksGameState();
}
class _VipBlocksGameState extends State<VipBlocksGame>{
  final random=Random();late VipBlocks g=VipBlocks(random);int selected=0;String feedback='';
  static const colors=[Color(0xffb174df),Color(0xffe1a552),Color(0xff79c4c3),Color(0xffe3789d)];
  Color color(int v)=>v==0?const Color(0xff21374a):colors[(v-1)%colors.length];
  void place(int r,int c){
    if(g.ended)return;
    setState((){
      if(g.place(selected,r,c)){
        feedback='';
        if(g.tray[selected]==null)selected=g.tray.indexWhere((v)=>v!=null);
      }else{feedback='اختر مكاناً يتسع للقطعة.';}
    });
  }
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _heading('🧩 ترتيب المكعبات'),_note('اختر قطعة ثم اضغط مكانها على اللوحة. امتلاء صف أو عمود يزيله ويضيف نقاطاً.'),
    _note('النقاط: ${g.score} • الخطوط: ${g.lines}'),
    _frame(_cellGrid(VipBlocks.n,VipBlocks.n,(r,c)=>GestureDetector(
      key:ValueKey('blocks-cell-${r*VipBlocks.n+c}'),behavior:HitTestBehavior.opaque,onTap:()=>place(r,c),
      child:Container(margin:const EdgeInsets.all(2),decoration:BoxDecoration(color:color(g.board[r*VipBlocks.n+c]),borderRadius:BorderRadius.circular(5)))))),
    const SizedBox(height:8),
    Directionality(textDirection:TextDirection.ltr,child:Row(children:[
      for(int i=0;i<3;i++)Expanded(child:Padding(padding:const EdgeInsets.all(3),child:OutlinedButton(
        key:ValueKey('blocks-piece-$i'),style:OutlinedButton.styleFrom(padding:const EdgeInsets.all(6),
          side:BorderSide(color:i==selected?_gold:Colors.white38,width:i==selected?2:1)),
        onPressed:g.tray[i]==null||g.ended?null:()=>setState(()=>selected=i),
        child:SizedBox(width:54,height:54,child:_cellGrid(3,3,(r,c)=>Container(margin:const EdgeInsets.all(1.5),
          decoration:BoxDecoration(color:g.tray[i]!=null&&VipBlocks.shapes[g.tray[i]!].contains((r,c))?color(g.tray[i]!+1):Colors.transparent,borderRadius:BorderRadius.circular(3))))),
      ))),
    ])),
    if(feedback.isNotEmpty)_note(feedback),
    if(g.ended)_note('انتهت المساحات. نتيجتك: ${g.score}'),
    _new(()=>setState((){g=VipBlocks(random);selected=0;feedback='';})),
  ]);
}

class VipBikeGame extends StatefulWidget{
  const VipBikeGame({super.key});
  @override State<VipBikeGame> createState()=>_VipBikeGameState();
}
class _VipBikeGameState extends _TimedGameState<VipBikeGame>{
  final random=Random();late VipBike g=VipBike(random);
  @override bool get ended=>g.ended;
  @override Duration get interval=>const Duration(milliseconds:1300);
  @override void advance()=>g.step();
  @override void resetModel()=>g=VipBike(random);
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _heading('🏍️ سباق الدراجات'),_note('وجّه الدراجة نحو الممر الذهبي قبل وصول البوابة. أكمل 20 منعطفاً.'),
    _note('المنعطف: ${g.round}/20 • الطاقة: ${g.energy} • النقاط: ${g.score}'),
    _frame(_cellGrid(4,3,(r,c)=>Container(
      margin:const EdgeInsets.all(2),decoration:BoxDecoration(color:r==0&&c==g.target?const Color(0xffa9873c):const Color(0xff344052),
      border:Border.all(color:Colors.white24),borderRadius:BorderRadius.circular(6)),
      child:Center(child:Text(r==0&&c==g.target?'⬇':r==3&&c==g.lane?'🏍️':'',style:const TextStyle(fontSize:28))))),ratio:1.25),
    const SizedBox(height:8),
    _controls(ended?null:()=>setState(()=>g.steer(-1)),ended?null:()=>setState(()=>g.steer(1)),'bike'),
    if(ended)_note(g.won?'🏆 أكملت السباق!':'انتهت المحاولات'),
    buttons('bike'),
  ]);
}

class VipBrainGame extends StatefulWidget{
  const VipBrainGame({super.key});
  @override State<VipBrainGame> createState()=>_VipBrainGameState();
}
class _VipBrainGameState extends State<VipBrainGame>{
  final random=Random();late VipBrain g=VipBrain(random);bool? last;
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _heading('🧠 تحدّي الذكاء'),_note('أجب عن 10 مسائل حسابية. اختر الإجابة الصحيحة.'),
    _note('الأسئلة: ${g.index}/10 • الصحيحة: ${g.score}'),
    if(!g.ended)...[
      Directionality(textDirection:TextDirection.ltr,child:Text(g.questions[g.index].label,style:const TextStyle(fontSize:30,color:_gold))),
      const SizedBox(height:10),
      Wrap(spacing:8,runSpacing:8,alignment:WrapAlignment.center,children:[
        for(int i=0;i<4;i++)FilledButton(key:ValueKey('brain-answer-$i'),
          onPressed:()=>setState(()=>last=g.answer(g.questions[g.index].options[i])),child:Text('${g.questions[g.index].options[i]}')),
      ]),
    ]else _note('انتهى التحدّي! نتيجتك ${g.score}/10'),
    if(last!=null)_note(last==true?'✓ إجابة صحيحة':'إجابة غير صحيحة'),
    _new(()=>setState((){g=VipBrain(random);last=null;})),
  ]);
}
