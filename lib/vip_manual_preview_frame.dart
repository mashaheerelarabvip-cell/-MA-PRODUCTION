import 'package:flutter/material.dart';

/// Always use the source aspect ratio; swap dimensions for a quarter turn.
/// A rendered MP4 already contains the transforms and must not be transformed again.
class VipManualPreviewFrame extends StatelessWidget {
  final double aspectRatio,zoom;
  final int rotation;
  final bool mirror,rendered;
  final Widget child;
  const VipManualPreviewFrame({super.key,required this.aspectRatio,required this.rotation,
    required this.zoom,required this.mirror,required this.rendered,required this.child});

  @override Widget build(BuildContext context) {
    final turns=rendered?0:(rotation~/90)%4;
    final ratio=aspectRatio.isFinite&&aspectRatio>0?aspectRatio:1.0;
    final scale=rendered?1.0:zoom;
    return Center(child:AspectRatio(
      aspectRatio:turns.isOdd?1/ratio:ratio,
      child:ClipRect(child:RotatedBox(quarterTurns:turns,
        child:Transform(transform:Matrix4.diagonal3Values(!rendered&&mirror?-scale:scale,scale,1),
          alignment:Alignment.center,child:child))),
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
