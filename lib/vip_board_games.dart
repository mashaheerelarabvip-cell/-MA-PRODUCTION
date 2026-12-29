import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_chess.dart';
import 'vip_board_logic.dart';
import 'vip_pool.dart';

const _gold=Color(0xffe5c477);
const _light=Color(0xffe9cf9b);
const _dark=Color(0xff80534b);
Widget _title(String title)=>Text(title,textAlign:TextAlign.center,
  style:const TextStyle(color:_gold,fontSize:23,fontWeight:FontWeight.bold));
Widget _line(String text)=>Padding(padding:const EdgeInsets.symmetric(vertical:8),
  child:Text(text,textAlign:TextAlign.center));
Widget _reset(VoidCallback reset)=>Padding(padding:const EdgeInsets.only(top:12),
  child:OutlinedButton.icon(onPressed:reset,icon:const Icon(Icons.refresh),label:const Text('لعبة جديدة')));
Widget _grid(int rows,int cols,Widget Function(int) cell)=>Directionality(
  textDirection:TextDirection.ltr,child:AspectRatio(aspectRatio:cols/rows,
    child:Column(children:[for(int r=0;r<rows;r++)Expanded(child:Row(
      children:[for(int c=0;c<cols;c++)Expanded(child:cell(r*cols+c))]))])));
Widget _square(int i,String key,Color bg,bool selected,bool target,Widget piece,VoidCallback tap)=>Material(
  color:selected?const Color(0xffbf913b):bg,child:InkWell(key:ValueKey('$key-$i'),onTap:tap,
    child:Stack(alignment:Alignment.center,children:[
      if(target)Container(width:16,height:16,decoration:const BoxDecoration(color:Color(0xaa35a56f),shape:BoxShape.circle)),
      piece,
      if(selected)Positioned.fill(child:IgnorePointer(child:Container(decoration:BoxDecoration(border:Border.all(color:_gold,width:2))))),
    ])));
String _outcome(int? result)=>switch(result){1=>'🏆 ربحت!',-1=>'فاز الكمبيوتر',0=>'تعادل',_=>'دورك'};

class VipChessGame extends StatefulWidget {
  const VipChessGame({super.key});
  @override State<VipChessGame> createState()=>_VipChessGameState();
}
class _VipChessGameState extends State<VipChessGame>{
  VipChess pos=VipChess.start();int? selected;final rng=Random();
  static const pieces={'K':'♔','Q':'♕','R':'♖','B':'♗','N':'♘','P':'♙',
    'k':'♚','q':'♛','r':'♜','b':'♝','n':'♞','p':'♟'};
  Future<void> tap(int i) async {
    if(pos.result!=null||!pos.white)return;
    final before=pos;
    final opts=selected==null?<ChessMove>[]:pos.legal(selected).where((m)=>m.to==i).toList();
    if(opts.isNotEmpty){
      var move=opts.first;
      if(opts.length>1){
        final choice=await showDialog<String>(context:context,builder:(context)=>AlertDialog(
          title:const Text('ترقية البيدق'),content:Wrap(children:[
            for(final p in ['q','r','b','n'])TextButton(onPressed:()=>Navigator.pop(context,p),child:Text(pieces[p.toUpperCase()]!,style:const TextStyle(fontSize:32)))
          ])));
        if(!mounted||!identical(before,pos)||choice==null)return;
        move=opts.firstWhere((m)=>m.promotion==choice);
      }
      final next=pos.play(move);if(next==null)return;
      final reply=next.computer(rng);
      setState((){pos=reply==null?next:next.play(reply)!;selected=null;});
    }else{
      setState(()=>selected=VipChess.isWhite(pos.board[i])?i:null);
    }
  }
  @override Widget build(BuildContext context){
    final result=pos.result,targets=selected==null?<int>{}:pos.legal(selected).map((m)=>m.to).toSet();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _title('♟️ الشطرنج'),_line('أنت الأبيض • اختر قطعة ثم خانة'),
      _line(switch(result){'white'=>'🏆 كش مات! ربحت','black'=>'كش مات • فاز الكمبيوتر','draw'=>'تعادل',_=>pos.inCheck(true)?'كش! احمِ الملك':'دورك'}),
      _grid(8,8,(i)=>_square(i,'chess',((i%8+i~/8).isEven)?_light:_dark,selected==i,targets.contains(i),
        FittedBox(fit:BoxFit.scaleDown,child:Padding(padding:const EdgeInsets.all(2),child:Text(pieces[pos.board[i]]??'',style:TextStyle(
          fontSize:32,color:VipChess.isWhite(pos.board[i])?Colors.white:const Color(0xff181316),
          shadows:const [Shadow(color:Colors.black54,blurRadius:1,offset:Offset(0,1))])))),()=>tap(i))),
      _reset(()=>setState((){pos=VipChess.start();selected=null;}))
    ]);
  }
}

class VipFourGame extends StatefulWidget{
  const VipFourGame({super.key});
  @override State<VipFourGame> createState()=>_VipFourGameState();
}
class _VipFourGameState extends State<VipFourGame>{
  VipFour pos=VipFour.start();final rng=Random();
  void tap(int col){
    final next=pos.drop(col);if(next==null)return;
    final ai=next.computer(rng);
    setState(()=>pos=ai==null?next:next.drop(ai)!);
  }
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('🔴 أربعة على خط'),_line('أنت الذهبي • اضغط على عمود لتسقط القطعة'),_line(_outcome(pos.result)),
    _grid(6,7,(i)=>Material(color:const Color(0xff3e2c66),child:InkWell(key:ValueKey('four-$i'),onTap:()=>tap(i%7),
      child:Padding(padding:const EdgeInsets.all(3),child:DecoratedBox(decoration:BoxDecoration(
        color:pos.board[i]==1?_gold:pos.board[i]==-1?const Color(0xffed6171):const Color(0xff181326),
        shape:BoxShape.circle,border:Border.all(color:Colors.white24))))))),
    _reset(()=>setState(()=>pos=VipFour.start()))
  ]);
}

class VipDraughtsGame extends StatefulWidget{
  const VipDraughtsGame({super.key});
  @override State<VipDraughtsGame> createState()=>_VipDraughtsGameState();
}
class _VipDraughtsGameState extends State<VipDraughtsGame>{
  VipDraughts pos=VipDraughts.start();int? selected;final rng=Random();
  void tap(int i){
    if(pos.result!=null||pos.turn!=1)return;
    final legal=pos.legal();
    final opts=legal.where((m)=>m.from==selected&&m.to==i);
    if(opts.isEmpty){
      setState(()=>selected=legal.any((m)=>m.from==i)?i:pos.chain);
      return;
    }
    var next=pos.play(opts.first)!;
    for(int n=0;next.turn==-1&&next.result==null&&n<12;n++){
      final m=next.computer(rng);if(m==null)break;next=next.play(m)!;
    }
    setState((){pos=next;selected=next.chain;});
  }
  @override Widget build(BuildContext context){
    final legal=pos.legal(),targets=legal.where((m)=>m.from==selected).map((m)=>m.to).toSet();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _title('⚪ الداما'),_line('أنت الأبيض • يجب الأخذ عند توفره'),
      _line(pos.result!=null?_outcome(pos.result):pos.chain!=null?'تابع الأخذ بالقطعة نفسها':legal.any((m)=>m.captured!=null)?'هناك أخذ إجباري':'دورك'),
      _grid(8,8,(i)=>_square(i,'draughts',((i%8+i~/8).isEven)?_light:_dark,selected==i,targets.contains(i),
        pos.board[i]==0?const SizedBox.shrink():FractionallySizedBox(widthFactor:.76,heightFactor:.76,child:DecoratedBox(
          decoration:BoxDecoration(shape:BoxShape.circle,color:pos.board[i]>0?Colors.white:const Color(0xff251321),
            border:Border.all(color:_gold,width:1.5)),
          child:Center(child:pos.board[i].abs()==2?const FittedBox(child:Icon(Icons.star,color:Color(0xffc38c21),size:20)):const SizedBox.shrink()))),()=>tap(i))),
      _reset(()=>setState((){pos=VipDraughts.start();selected=null;}))
    ]);
  }
}

class VipTableGame extends StatefulWidget{
  const VipTableGame({super.key});
  @override State<VipTableGame> createState()=>_VipTableGameState();
}
class _VipTableGameState extends State<VipTableGame>{
  VipTable pos=VipTable.start();final rng=Random();bool rolled=false;int? source;String note='';
  VipTable roll(VipTable p)=>p.roll(rng.nextInt(6)+1,rng.nextInt(6)+1);
  void advance(){
    if(pos.result!=null||pos.legal().isNotEmpty)return;
    var next=roll(pos.nextTurn());
    final originalDice=next.dice.join('، ');
    int moves=0;
    while(next.result==null&&moves<4){
      final m=next.computer(rng);if(m==null)break;next=next.play(m)!;moves++;
    }
    note='نرد الكمبيوتر: $originalDice • $moves نقلات';
    pos=next.result==null?next.nextTurn():next;rolled=false;source=null;
  }
  void rollMine(){
    if(rolled||pos.result!=null)return;
    setState((){pos=roll(pos);rolled=true;source=null;note='';advance();});
  }
  void move(TableMove m){
    final n=pos.play(m);if(n==null)return;
    setState((){pos=n;source=null;advance();});
  }
  String name(int i)=>i==-1?'البار':i==-2?'إخراج': '${i+1}';
  @override Widget build(BuildContext context){
    final legal=rolled&&pos.result==null?pos.legal():<TableMove>[];
    final opts=legal.where((m)=>m.from==source).toList();
    return Column(mainAxisSize:MainAxisSize.min,children:[
      _title('🎲 طاولة الزهر'),_line('أنت الأبيض • تتحرك من 24 نحو 1 • دون رهان'),
      _line('خارج اللوح: أنت ${pos.whiteOff} / الكمبيوتر ${pos.blackOff}  |  البار: ${pos.whiteBar} / ${pos.blackBar}'),
      _line(switch(pos.result){'white'=>'🏆 ربحت!','black'=>'فاز الكمبيوتر',_=>rolled?'النرد: ${pos.dice.join("، ")} • اختر نقطة ثم نقلة':'ارمِ النرد'}),
      if(note.isNotEmpty)_line(note),
      FilledButton.icon(key:const ValueKey('table-roll'),onPressed:rolled||pos.result!=null?null:rollMine,icon:const Icon(Icons.casino),label:const Text('ارمِ النرد')),
      if(pos.whiteBar>0)OutlinedButton(onPressed:legal.any((m)=>m.from==-1)?()=>setState(()=>source=-1):null,child:const Text('البار')),
      const SizedBox(height:10),
      _grid(4,6,(i){
        final v=pos.points[i],can=legal.any((m)=>m.from==i);
        return Material(color:source==i?const Color(0xff9f7731):i.isEven?const Color(0xff623a37):const Color(0xff3d2626),
          child:InkWell(key:ValueKey('table-$i'),onTap:can?()=>setState(()=>source=i):null,
            child:Container(decoration:BoxDecoration(border:Border.all(color:can?_gold:Colors.black26)),
              child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                Text('${i+1}',style:const TextStyle(fontSize:11,color:Colors.white70)),
                if(v!=0)Flexible(child:FittedBox(child:Text('${v>0?"⚪":"⚫"}${v.abs()}',style:const TextStyle(fontSize:18))))
              ]))));
      }),
      if(source!=null)Wrap(spacing:6,runSpacing:4,alignment:WrapAlignment.center,children:[
        for(final m in opts)OutlinedButton(onPressed:()=>move(m),child:Text('${name(m.from)} ← ${name(m.to)} (${m.die})'))
      ]),
      _reset(()=>setState((){pos=VipTable.start();rolled=false;source=null;note='';}))
    ]);
  }
}

class VipPoolGame extends StatefulWidget{
  const VipPoolGame({super.key});
  @override State<VipPoolGame> createState()=>_VipPoolGameState();
}
class _VipPoolGameState extends State<VipPoolGame>{
  VipPool game=VipPool.start();Offset aim=const Offset(190,80);double power=.7;Timer? timer;
  void fire(){
    if(!game.shoot(aim.dx,aim.dy,power))return;
    setState((){});
    timer?.cancel();
    timer=Timer.periodic(const Duration(milliseconds:20),(t){
      if(!mounted){t.cancel();return;}
      setState(game.step);
      if(!game.moving)t.cancel();
    });
  }
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    _title('🎱 بلياردو'),_line('تدريب فردي • المس الطاولة للتصويب، ثم حدّد القوة واضرب'),
    _line(game.won?'🏆 أدخلت كل الكرات!':'الكرات ${game.potted}/6 • الضربات ${game.shots} • الأخطاء ${game.scratches}'),
    LayoutBuilder(builder:(context,c)=>GestureDetector(
      key:const ValueKey('pool-table'),onTapDown:(d){
        if(game.moving||game.won)return;
        setState(()=>aim=Offset(d.localPosition.dx/c.maxWidth*VipPool.width,d.localPosition.dy/c.maxWidth*VipPool.width));
      },
      child:AspectRatio(aspectRatio:VipPool.width/VipPool.height,child:CustomPaint(painter:_PoolPainter(game,aim))))),
    _line('قوة الضربة: ${(power*100).round()}%'),
    Slider(value:power,min:.15,max:1,onChanged:game.moving||game.won?null:(v)=>setState(()=>power=v)),
    FilledButton.icon(key:const ValueKey('pool-shoot'),onPressed:game.moving||game.won?null:fire,icon:const Icon(Icons.sports),label:const Text('اضرب')),
    _reset(()=>setState((){timer?.cancel();game=VipPool.start();aim=const Offset(190,80);power=.7;}))
  ]);
}
class _PoolPainter extends CustomPainter{
  final VipPool game;final Offset aim;
  const _PoolPainter(this.game,this.aim);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/VipPool.width,size.height/VipPool.height);
    final paint=Paint()..color=const Color(0xff126d4d);
    canvas.drawRect(const Rect.fromLTWH(0,0,300,160),paint);
    paint..color=const Color(0xffb18a4a)..style=PaintingStyle.stroke..strokeWidth=3;
    canvas.drawRect(const Rect.fromLTWH(1,1,298,158),paint);
    paint..style=PaintingStyle.fill..color=const Color(0xff14131a);
    for(final x in [0.0,150.0,300.0]){for(final y in [0.0,160.0]){canvas.drawCircle(Offset(x,y),12,paint);}}
    final cue=game.cue;
    if(cue!=null&&!game.moving&&!game.won){
      paint..color=Colors.white70..strokeWidth=1;
      canvas.drawLine(Offset(cue.x,cue.y),aim,paint);
      canvas.drawCircle(aim,3,paint);
    }
    const colors=[Colors.white,Color(0xfff1bf41),Color(0xff347cd6),Color(0xffef5656),Color(0xffbb7cf0),Color(0xffed9742),Color(0xff161723)];
    for(final b in game.balls){
      paint.color=colors[b.id%colors.length];canvas.drawCircle(Offset(b.x,b.y),VipPool.radius,paint);
      paint.color=Colors.white54;canvas.drawCircle(Offset(b.x-2,b.y-2),1.5,paint);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _PoolPainter oldDelegate)=>true;
}
