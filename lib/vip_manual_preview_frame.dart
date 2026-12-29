import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Always use the source aspect ratio; swap dimensions for a quarter turn.
/// A rendered MP4 already contains the transforms and must not be transformed again.
class VipManualPreviewFrame extends StatelessWidget {
  final double aspectRatio,zoom;
  final int rotation;
  final bool mirror,rendered;
  final Widget child;
  final Widget? overlay;
  const VipManualPreviewFrame({super.key,required this.aspectRatio,required this.rotation,
    required this.zoom,required this.mirror,required this.rendered,required this.child,this.overlay});

  @override Widget build(BuildContext context) {
    final turns=rendered?0:(rotation~/90)%4;
    final ratio=aspectRatio.isFinite&&aspectRatio>0?aspectRatio:1.0;
    final scale=rendered?1.0:zoom;
    return Center(child:AspectRatio(
      aspectRatio:turns.isOdd?1/ratio:ratio,
      child:ClipRect(child:Stack(fit:StackFit.expand,children:[
        RotatedBox(quarterTurns:turns,
          child:Transform(transform:Matrix4.diagonal3Values(!rendered&&mirror?-scale:scale,scale,1),
            alignment:Alignment.center,child:child)),
        if(!rendered&&overlay!=null)IgnorePointer(child:overlay!),
      ])),
    ));
  }
}

/// Trim controls use seconds, but don't permit crossing or a zero-length selection.
class VipTrimBounds {
  final double start,end,duration;
  const VipTrimBounds(this.start,this.end,this.duration);
  static const minimum=.25;
  VipTrimBounds setStart(double value) => VipTrimBounds(value.clamp(0.0,(end-minimum).clamp(0.0,duration)).toDouble(),end,duration);
  VipTrimBounds setEnd(double value) => VipTrimBounds(start,value.clamp((start+minimum).clamp(0.0,duration),duration).toDouble(),duration);
}

class VipManualStickerPainter extends CustomPainter {
  final String sticker,position,motion;
  final double time;
  const VipManualStickerPainter(this.sticker,this.position,this.motion,this.time);
  Path star(double x,double y,double outer,double inner,int points){
    final path=Path();
    for(int i=0;i<points*2;i++){
      final a=-math.pi/2+i*math.pi/points,r=i.isEven?outer:inner;
      final px=x+math.cos(a)*r,py=y+math.sin(a)*r;
      if(i==0){path.moveTo(px,py);}else{path.lineTo(px,py);}
    }
    return path..close();
  }
  @override void paint(Canvas canvas,Size bounds){
    if(sticker=='none')return;
    final size=math.min(bounds.width,bounds.height)*.18;
    if(size<=0)return;
    final cy=bounds.height*(position=='top' ? .22 : position=='bottom' ? .78 : .5);
    final offset=motion=='float'?math.sin(time*2*math.pi/1.7)*size*.22:0.0;
    final scale=motion=='pulse'?1+.18*math.sin(time*2*math.pi/.9):1.0;
    canvas.save();
    canvas.translate(bounds.width/2,cy+offset);
    canvas.scale(size*scale,size*scale);
    void draw(Path path,Color color){
      canvas.drawPath(path,Paint()..color=color);
      canvas.drawPath(path,Paint()..color=const Color(0xfffff1c4)..style=PaintingStyle.stroke..strokeWidth=.035);
    }
    if(sticker=='heart'){
      draw(Path()..moveTo(0,.48)..cubicTo(-.9,-.05,-.67,-.82,0,-.37)
        ..cubicTo(.67,-.82,.9,-.05,0,.48)..close(),const Color(0xffff3c78));
    }else if(sticker=='crown'){
      draw(Path()..moveTo(-.55,.25)..lineTo(-.68,-.36)..lineTo(-.23,-.05)..lineTo(0,-.53)
        ..lineTo(.23,-.05)..lineTo(.68,-.36)..lineTo(.55,.25)..close(),const Color(0xffffd45b));
      canvas.drawRect(const Rect.fromLTWH(-.55,.31,1.1,.12),Paint()..color=const Color(0xffffd45b));
    }else if(sticker=='sparkles'){
      draw(star(-.18,0,.50,.13,4),const Color(0xffffe56d));
      draw(star(.37,-.28,.27,.07,4),const Color(0xffffe56d));
      draw(star(.37,.33,.18,.05,4),const Color(0xffffe56d));
    }else{draw(star(0,0,.57,.25,5),const Color(0xffffc83d));}
    canvas.restore();
  }
  @override bool shouldRepaint(covariant VipManualStickerPainter old)=>sticker!=old.sticker||position!=old.position||motion!=old.motion||time!=old.time;
}
