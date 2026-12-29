import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'reel_converter.dart' if (dart.library.html) 'reel_converter_web.dart';
import 'reel_video_io.dart' if (dart.library.html) 'reel_video_web.dart';
import 'reel_video_validation.dart';

class VipManualVideoEditor extends StatefulWidget {
  final Uint8List bytes;
  const VipManualVideoEditor({super.key,required this.bytes});
  @override State<VipManualVideoEditor> createState()=>_VipManualVideoEditorState();
}

class _VipManualVideoEditorState extends State<VipManualVideoEditor> {
  static const gold=Color(0xffe5c477);
  static const speeds=<double>[.5,.75,1,1.25,1.5,2];
  static const stickers=<String,String>{'none':'بدون','star':'⭐ نجمة','heart':'💗 قلب','crown':'👑 تاج','sparkles':'✨ لمعة'};
  ReelVideoSource? original,editedPreview;
  Uint8List? result;
  double duration=0,start=0,end=0,speed=1,zoom=1,volume=1;
  int rotation=0;
  bool mirror=false,loading=true,rendering=false;
  String sticker='none',position='top',motion='pulse',note='';
  double progress=0;
  bool get busy=>loading||rendering;
  double get finalDuration=>(end-start)/speed;
  bool get valid=>duration>=.24&&end-start>=.24&&end-start<=120&&finalDuration>=.12&&finalDuration<=60.01;
  VideoPlayerController? get active=>editedPreview?.controller??original?.controller;
  @override void initState(){super.initState();initVideo();}
  Future<void> closeSource(ReelVideoSource? value) async {try{await value?.close();}catch(_){}}
  Future<void> initVideo() async {
    ReelVideoSource? source;
    try{
      source=await createReelVideoSource(widget.bytes);
      await source.controller.initialize().timeout(const Duration(seconds:15));
      if(!mounted){await closeSource(source);return;}
      final d=source.controller.value.duration.inMilliseconds/1000;
      if(d<.24||!d.isFinite){await closeSource(source);setState(()=>note='المقطع أقصر من ربع ثانية أو مدته غير صالحة.');return;}
      source.controller.addListener(onOriginalTick);
      setState((){original=source;duration=d;end=math.min(d,60.0);});
    }catch(e){await closeSource(source);if(mounted)setState(()=>note='تعذرت معاينة الفيديو. جرّب مقطع MP4 آخر.');}
    finally{if(mounted)setState(()=>loading=false);}
  }
  void onOriginalTick(){
    final controller=original?.controller;
    if(controller!=null&&controller.value.isPlaying&&controller.value.position.inMilliseconds/1000>=end){
      unawaited(controller.pause().catchError((_){ }));
    }
  }
  @override void dispose(){
    original?.controller.removeListener(onOriginalTick);
    unawaited(closeSource(original));unawaited(closeSource(editedPreview));super.dispose();
  }
  String clock(double s){final tenths=(s*10).round();return '${tenths~/600}:${((tenths~/10)%60).toString().padLeft(2,'0')}.${tenths%10}';}
  void edit(VoidCallback change){
    if(busy)return;
    final old=editedPreview;
    if(old!=null)unawaited(closeSource(old));
    final p=original?.controller;
    if(p!=null)unawaited(p.pause().catchError((_){ }));
    setState((){change();editedPreview=null;result=null;note='';});
  }
  void reset()=>edit((){
    start=0;end=math.min(duration,60.0);speed=1;rotation=0;zoom=1;volume=1;mirror=false;
    sticker='none';position='top';motion='pulse';
  });
  Future<void> seekToStart() async {
    final p=original?.controller;if(p==null)return;
    try{await p.pause();await p.seekTo(Duration(milliseconds:(start*1000).round()));}catch(_){}
  }
  Future<void> togglePlayback() async {
    final p=active;if(p==null||busy)return;
    try{
      if(p.value.isPlaying){await p.pause();return;}
      final at=p.value.position.inMilliseconds/1000;
      if(editedPreview==null&&(at<start||at>=end-.01))await p.seekTo(Duration(milliseconds:(start*1000).round()));
      else if(editedPreview!=null&&p.value.position>=p.value.duration)await p.seekTo(Duration.zero);
      await p.play();
    }catch(_){if(mounted)setState(()=>note='تعذرت معاينة الفيديو.');}
  }
  Future<void> render() async {
    if(busy||!valid||original==null)return;
    setState((){rendering=true;progress=0;note='جارٍ تجهيز معاينة MP4…';});
    ReelVideoSource? next;
    try{
      await active?.pause();
      final bytes=await prepareManualReel(widget.bytes,{
        'start':start,'end':end,'speed':speed,'rotation':rotation,'zoom':zoom,'mirror':mirror,
        'volume':volume,'sticker':sticker,'position':position,'motion':motion,
      },(p){if(mounted)setState(()=>progress=p.clamp(0,1).toDouble());});
      validateReelVideoBytes(bytes);
      if(!mounted)return;
      next=await createReelVideoSource(bytes);
      await next.controller.initialize().timeout(const Duration(seconds:15));
      if(!mounted){await closeSource(next);return;}
      final old=editedPreview;
      setState((){editedPreview=next;result=bytes;note='المعاينة جاهزة. احفظها إذا أعجبك التعديل.';});
      if(old!=null)await closeSource(old);
    }catch(e){
      await closeSource(next);
      if(mounted)setState(()=>note=e is StateError?'تعذر التعديل: ${e.message}':'تعذر تجهيز المعاينة. جرّب مقطعاً أقصر أو متصفحاً أحدث.');
    }finally{if(mounted)setState(()=>rendering=false);}
  }
  Widget heading(String label)=>Padding(padding:const EdgeInsets.only(top:18,bottom:6),child:Text(label,style:const TextStyle(color:gold,fontSize:16,fontWeight:FontWeight.bold)));
  @override Widget build(BuildContext context){
    final controller=active;
    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:const Text('VIP Video Editor • تعديل يدوي')),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),child:ListView(
        padding:const EdgeInsets.all(14),children:[
          if(controller!=null) ...[
            SizedBox(height:250,child:Container(color:Colors.black,child:Center(
              child:AspectRatio(aspectRatio:controller.value.aspectRatio,child:VideoPlayer(controller)),
            ))),
            ValueListenableBuilder<VideoPlayerValue>(valueListenable:controller,builder:(context,value,_)=>Row(
              mainAxisAlignment:MainAxisAlignment.center,children:[
                IconButton.filled(onPressed:busy?null:togglePlayback,icon:Icon(value.isPlaying?Icons.pause:Icons.play_arrow)),
                const SizedBox(width:10),Text('${clock(value.position.inMilliseconds/1000)} / ${clock(value.duration.inMilliseconds/1000)}'),
              ],
            )),
            Text(editedPreview==null?'معاينة المقطع الأصلي • التعديلات تظهر عند إنشاء المعاينة':'معاينة الفيديو المعدّل',textAlign:TextAlign.center,style:const TextStyle(color:gold)),
          ],
          if(loading)const LinearProgressIndicator(),
          if(original!=null)...[
            heading('✂️ قص الفيديو'),
            Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text('البداية: ${clock(start)}'),Text('النهاية: ${clock(end)}')]),
            RangeSlider(min:0,max:duration,values:RangeValues(start,end),
              labels:RangeLabels(clock(start),clock(end)),
              onChanged:busy?null:(v){if(v.end-v.start>=.24)edit((){start=v.start;end=v.end;});},
              onChangeEnd:busy?null:(_)=>seekToStart()),
            Text('المدة النهائية: ${clock(finalDuration)}',textAlign:TextAlign.center,style:TextStyle(color:valid?gold:Colors.redAccent)),
            if(!valid)const Text('اختر جزءاً صالحاً لا يتجاوز الناتج دقيقة واحدة.',textAlign:TextAlign.center,style:TextStyle(color:Colors.redAccent)),
            heading('سرعة الفيديو'),
            Wrap(spacing:6,runSpacing:4,children:[
              for(final value in speeds)ChoiceChip(label:Text('${value}×'),selected:speed==value,onSelected:busy?null:(_)=>edit(()=>speed=value)),
            ]),
            const Text('تتغيّر نبرة الصوت الأصلي مع السرعة.'),
            heading('تدوير و عكس'),
            Wrap(spacing:8,runSpacing:4,children:[
              OutlinedButton.icon(onPressed:busy?null:()=>edit(()=>rotation=(rotation+270)%360),icon:const Icon(Icons.rotate_left),label:const Text('يسار')),
              OutlinedButton.icon(onPressed:busy?null:()=>edit(()=>rotation=(rotation+90)%360),icon:const Icon(Icons.rotate_right),label:const Text('يمين')),
              FilterChip(label:const Text('عكس أفقي'),selected:mirror,onSelected:busy?null:(v)=>edit(()=>mirror=v)),
            ]),
            Text('الدوران: $rotation°'),
            heading('تكبير الفيديو'),
            Row(children:[Expanded(child:Slider(min:1,max:2,value:zoom,onChanged:busy?null:(v)=>edit(()=>zoom=v))),Text('${zoom.toStringAsFixed(1)}×')]),
            heading('مستوى الصوت الأصلي'),
            Row(children:[Expanded(child:Slider(min:0,max:1,value:volume,onChanged:busy?null:(v)=>edit(()=>volume=v))),Text('${(volume*100).round()}%')]),
            heading('ستيكرات متحركة'),
            Wrap(spacing:6,runSpacing:4,children:[
              for(final item in stickers.entries)ChoiceChip(label:Text(item.value),selected:sticker==item.key,onSelected:busy?null:(_)=>edit(()=>sticker=item.key)),
            ]),
            if(sticker!='none') ...[
              Wrap(spacing:6,runSpacing:4,children:[
                for(final item in const {'top':'أعلى','center':'وسط','bottom':'أسفل'}.entries)
                  ChoiceChip(label:Text(item.value),selected:position==item.key,onSelected:busy?null:(_)=>edit(()=>position=item.key)),
              ]),
              Wrap(spacing:6,runSpacing:4,children:[
                for(final item in const {'none':'ثابت','pulse':'نبض','float':'طفو'}.entries)
                  ChoiceChip(label:Text(item.value),selected:motion==item.key,onSelected:busy?null:(_)=>edit(()=>motion=item.key)),
              ]),
            ],
            const SizedBox(height:14),
            if(rendering)...[
              LinearProgressIndicator(value:progress),
              Text('${(progress*100).round()}%',textAlign:TextAlign.center),
            ],
            FilledButton.icon(onPressed:busy||!valid?null:render,icon:const Icon(Icons.movie_filter),label:const Text('إنشاء معاينة التعديل')),
            OutlinedButton.icon(onPressed:busy||result==null?null:()=>Navigator.pop(context,result),icon:const Icon(Icons.check_circle_outline),label:const Text('حفظ الفيديو المعدّل')),
            TextButton.icon(onPressed:busy?null:reset,icon:const Icon(Icons.restore),label:const Text('إعادة الإعدادات')),
          ],
          if(note.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(note,textAlign:TextAlign.center,style:const TextStyle(color:gold))),
          const Text('التعديل محلي على الجهاز • MP4 حتى 6 MB • لا يتم نشر أي شيء بدون موافقتك.',textAlign:TextAlign.center),
        ],
      )))),
    ));
  }
}
