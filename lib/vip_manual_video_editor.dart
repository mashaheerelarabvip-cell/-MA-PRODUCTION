import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'reel_converter.dart' if (dart.library.html) 'reel_converter_web.dart';
import 'reel_video_io.dart' if (dart.library.html) 'reel_video_web.dart';
import 'reel_video_validation.dart';
import 'vip_manual_preview_frame.dart';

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
  bool mirror=false,loading=true,rendering=false,speedUpdating=false;
  String sticker='none',position='top',motion='pulse',note='';
  double progress=0;
  bool trimStartHandle=true;
  double dragStart=0,dragEnd=0;
  bool get busy=>loading||rendering||speedUpdating;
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
      if(d<VipTrimBounds.minimum||!d.isFinite){await closeSource(source);setState(()=>note='المقطع أقصر من ربع ثانية أو مدته غير صالحة.');return;}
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
  void releaseOldAfterFrame(ReelVideoSource? value){
    if(value!=null)WidgetsBinding.instance.addPostFrameCallback((_)=>unawaited(closeSource(value)));
  }
  void edit(VoidCallback change){
    if(busy)return;
    final old=editedPreview;
    final p=original?.controller;
    if(p!=null)unawaited(p.pause().catchError((_){ }));
    setState((){change();editedPreview=null;result=null;note='';});
    releaseOldAfterFrame(old);
  }
  void editLive(VoidCallback change){
    if(busy)return;
    final old=editedPreview;
    setState((){change();editedPreview=null;result=null;note='';});
    if(old!=null){
      unawaited(old.controller.pause().catchError((_){ }));
      releaseOldAfterFrame(old);
    }
  }
  void changeVolume(double value){
    editLive(()=>volume=value);
    final source=original;
    if(source!=null)unawaited(source.controller.setVolume(value).catchError((_){ }));
  }
  Future<void> confirmVolume(double value) async {
    final source=original;
    if(source==null||busy)return;
    setState(()=>speedUpdating=true);
    bool applied=false;
    try{applied=await source.applyPreviewVolume(value);}catch(_){}
    finally{if(mounted)setState(()=>speedUpdating=false);}
    if(!mounted||applied)return;
    setState(()=>note='هذا المتصفح لا يؤكد مستوى الصوت مباشرة. جرّب معاينة MP4؛ مستوى الصوت يُحفظ في الملف.');
    if(valid)await render();
  }
  void reset()=>edit((){
    start=0;end=math.min(duration,60.0);speed=1;rotation=0;zoom=1;volume=1;mirror=false;
    sticker='none';position='top';motion='pulse';
  });
  Future<void> seekTrim(bool begin) async {
    final p=original?.controller;if(p==null)return;
    if(editedPreview!=null)edit((){});
    final target=begin?start:math.max(start,end-.05);
    try{await p.pause();await p.seekTo(Duration(milliseconds:(target*1000).round()));}
    catch(_){if(mounted)setState(()=>note='تعذّر الانتقال إلى موضع القص.');}
  }
  void stepTrim(bool begin,double delta){
    final b=VipTrimBounds(start,end,duration);
    final next=begin?b.setStart(start+delta):b.setEnd(end+delta);
    edit((){start=next.start;end=next.end;});
    unawaited(seekTrim(begin));
  }
  void markPosition(bool begin){
    final controller=original?.controller;if(controller==null)return;
    // A rendered preview uses output time, so markers are taken from the source only.
    if(editedPreview!=null){edit((){});unawaited(seekTrim(begin));return;}
    final at=controller.value.position.inMilliseconds/1000;
    final b=VipTrimBounds(start,end,duration);
    final next=begin?b.setStart(at):b.setEnd(at);
    edit((){start=next.start;end=next.end;});
    unawaited(seekTrim(begin));
  }
  Future<void> selectSpeed(double value) async {
    final source=original;
    if(busy||source==null)return;
    final old=editedPreview;
    setState((){speed=value;editedPreview=null;result=null;note='';});
    if(old!=null){
      unawaited(old.controller.pause().catchError((_){ }));
      releaseOldAfterFrame(old);
    }
    // Start the chosen segment immediately instead of silently pausing the preview.
    await playSelectedSpeed(restart:true);
  }
  Future<void> playSelectedSpeed({required bool restart}) async {
    final source=original;if(source==null||busy)return;
    final p=source.controller;
    final rate=speed;
    setState((){speedUpdating=true;note='جارٍ تشغيل المعاينة بسرعة ${rate}×';});
    bool needsActualPreview=false;
    try{
      final at=p.value.position.inMilliseconds/1000;
      if(restart||at<start||at>=end-.08){
        await p.pause();
        await p.seekTo(Duration(milliseconds:(start*1000).round()));
      }
      if(!mounted)return;
      try{await p.setVolume(volume);}catch(_){}
      // On iOS the underlying element can reset playbackRate when play begins.
      // Apply it after play, and verify the actual browser player.
      await p.play();
      var applied=await source.applyPreviewSpeed(rate);
      if(!mounted)return;
      if(applied&&p.value.isPlaying){
        await Future<void>.delayed(const Duration(milliseconds:150));
        if(!mounted)return;
        applied=await source.applyPreviewSpeed(rate);
        if(!mounted)return;
      }
      // When the chosen range is long enough, check real elapsed media time
      // instead of trusting a playbackRate property that can be ignored on mobile.
      if(applied&&rate!=1&&p.value.isPlaying&&!p.value.isBuffering){
        try{
          final before=await p.position;
          if(before!=null&&end-before.inMilliseconds/1000>rate*.9){
            final watch=Stopwatch()..start();
            await Future<void>.delayed(const Duration(milliseconds:650));
            if(!mounted)return;
            final after=await p.position;
            if(after!=null&&p.value.isPlaying&&!p.value.isBuffering){
              final observed=(after-before).inMilliseconds/watch.elapsedMilliseconds;
              applied=(observed-rate).abs()<=math.max(.23,rate*.30);
            }
          }
        }catch(_){applied=false;}
      }
      if(!mounted)return;
      final volumeApplied=await source.applyPreviewVolume(volume);
      if(!mounted)return;
      if((!applied&&(rate!=1||restart))||(!volumeApplied&&volume!=1)){
        needsActualPreview=true;
        try{await p.pause();}catch(_){}
        setState(()=>note='تعذّر تأكيد السرعة أو الصوت مباشرة؛ جارٍ تجهيز معاينة MP4.');
      }else{
        setState(()=>note='معاينة بسرعة ${rate}× • المدة النهائية ${clock(finalDuration)}');
      }
    }catch(_){
      if(mounted){
        needsActualPreview=rate!=1||restart;
        setState(()=>note=needsActualPreview?'تعذّر تشغيل السرعة مباشرة؛ ستُجهّز معاينة MP4.':'تعذرت معاينة الفيديو. اضغط تشغيل وحاول مجدداً.');
      }
    }finally{if(mounted)setState(()=>speedUpdating=false);}
    if(needsActualPreview&&mounted){
      if(valid){await render();}
      else{setState(()=>note='لتجهيز معاينة السرعة اختر جزءاً يعطي فيديو نهائياً مدته دقيقة أو أقل.');}
    }
  }
  Future<void> togglePlayback() async {
    final p=active;if(p==null||busy)return;
    try{
      if(p.value.isPlaying){await p.pause();return;}
      if(editedPreview==null){await playSelectedSpeed(restart:false);return;}
      if(p.value.position>=p.value.duration)await p.seekTo(Duration.zero);
      // The rendered file already has speed baked in; play at 1× to avoid applying it twice.
      try{await p.setPlaybackSpeed(1);}catch(_){}
      await p.play();
    }catch(_){if(mounted)setState(()=>note='تعذرت معاينة الفيديو.');}
  }
  Future<void> render({bool saveDirectly=false}) async {
    if(busy||!valid||original==null)return;
    if(saveDirectly&&result!=null){Navigator.pop(context,result);return;}
    setState((){rendering=true;progress=0;note='جارٍ تجهيز الفيديو المعدّل…';});
    ReelVideoSource? next;
    Uint8List? saved;
    try{
      try{await active?.pause();}catch(_){}
      final bytes=await prepareManualReel(widget.bytes,{
        'start':start,'end':end,'speed':speed,'rotation':rotation,'zoom':zoom,'mirror':mirror,
        'volume':volume,'sticker':sticker,'position':position,'motion':motion,
      },(p){if(mounted)setState(()=>progress=p.clamp(0,1).toDouble());});
      validateReelVideoBytes(bytes);
      if(!mounted)return;
      if(saveDirectly){
        saved=bytes;
      }else{
        // Keep the successfully exported MP4 even if this device cannot initialise
        // a second player; Save can still return the real edited bytes.
        setState(()=>result=bytes);
        next=await createReelVideoSource(bytes);
        await next.controller.initialize().timeout(const Duration(seconds:15));
        if(!mounted){await closeSource(next);return;}
        final old=editedPreview;
        setState((){editedPreview=next;note='معاينة MP4 جاهزة بسرعة ${speed}× • المدة ${clock(finalDuration)}. اضغط تشغيل أو حفظ.';});
        releaseOldAfterFrame(old);
      }
    }catch(e){
      await closeSource(next);
      if(mounted)setState(()=>note=result!=null?'تم تجهيز الملف، لكن تعذرت معاينته. يمكنك حفظ الفيديو المعدّل.':
        e is StateError?'تعذر التعديل: ${e.message}':'تعذر تجهيز الفيديو. جرّب مقطعاً أقصر أو متصفحاً أحدث.');
    }finally{if(mounted)setState(()=>rendering=false);}
    if(saved!=null&&mounted)Navigator.pop(context,saved);
  }
  Widget previewPanel(VideoPlayerController controller){
    final rendered=editedPreview!=null;
    final panelHeight=math.min(230.0,MediaQuery.sizeOf(context).height*.28);
    return Column(mainAxisSize:MainAxisSize.min,children:[
      SizedBox(height:panelHeight,child:Container(color:Colors.black,child:VipManualPreviewFrame(
        aspectRatio:controller.value.aspectRatio,rotation:rotation,zoom:zoom,mirror:mirror,rendered:rendered,
        // Recreate the platform video view when its underlying blob/controller changes.
        child:VideoPlayer(controller,key:ObjectKey(controller)),
        overlay:!rendered&&sticker!='none'?ValueListenableBuilder<VideoPlayerValue>(valueListenable:controller,builder:(context,value,_)=>CustomPaint(
          painter:VipManualStickerPainter(sticker,position,motion,((value.position.inMilliseconds/1000-start)/speed).clamp(0.0,finalDuration).toDouble()),
        )):null,
      ))),
      ValueListenableBuilder<VideoPlayerValue>(key:ObjectKey(controller),valueListenable:controller,builder:(context,value,_)=>Row(
        mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton.filled(onPressed:busy?null:togglePlayback,icon:Icon(value.isPlaying?Icons.pause:Icons.play_arrow),
            tooltip:rendered?'تشغيل الفيديو المعدّل':'تشغيل الجزء المحدّد'),
          const SizedBox(width:8),
          Flexible(child:Text(rendered?'${clock(value.position.inMilliseconds/1000)} / ${clock(value.duration.inMilliseconds/1000)}':
            '${clock(((value.position.inMilliseconds/1000-start)/speed).clamp(0.0,finalDuration).toDouble())} / ${clock(finalDuration)} • ${speed}×',textAlign:TextAlign.center)),
        ],
      )),
      Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Text(rendered?'معاينة MP4 • السرعة ${speed}× محفوظة داخل الملف':'معاينة مباشرة • السرعة ${speed}×',
        textAlign:TextAlign.center,style:const TextStyle(color:gold,fontSize:12))),
    ]);
  }
  Widget trimRow(String label,double value,bool begin)=>Row(children:[
    Expanded(child:Text('$label: ${clock(value)}')),
    IconButton(onPressed:busy?null:()=>stepTrim(begin,-.5),tooltip:'ناقص نصف ثانية',icon:const Icon(Icons.remove_circle_outline)),
    IconButton(onPressed:busy?null:()=>stepTrim(begin,.5),tooltip:'زائد نصف ثانية',icon:const Icon(Icons.add_circle_outline)),
    TextButton(onPressed:busy?null:()=>seekTrim(begin),child:const Text('عرض')),
  ]);
  Widget heading(String label)=>Padding(padding:const EdgeInsets.only(top:18,bottom:6),child:Text(label,style:const TextStyle(color:gold,fontSize:16,fontWeight:FontWeight.bold)));
  @override Widget build(BuildContext context){
    final controller=active;
    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:const Text('VIP Video Editor • تعديل يدوي')),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),child:Column(children:[
        if(controller!=null)previewPanel(controller),
        if(loading)const LinearProgressIndicator(),
        Expanded(child:ListView(padding:const EdgeInsets.symmetric(horizontal:14,vertical:4),children:[
          if(original!=null)...[
            heading('سرعة الفيديو'),
            Wrap(spacing:6,runSpacing:4,children:[
              for(final value in speeds)ChoiceChip(label:Text('${value}×'),selected:speed==value,onSelected:busy?null:(_)=>selectSpeed(value)),
            ]),
            Text('السرعة المختارة: ${speed}× • المدة النهائية: ${clock(finalDuration)}',textAlign:TextAlign.center,style:const TextStyle(color:gold)),
            const Text('اختيار السرعة يشغّل المعاينة. تتغيّر نبرة الصوت الأصلي عند الحفظ.'),
            heading('تدوير و عكس'),
            Wrap(spacing:8,runSpacing:4,children:[
              OutlinedButton.icon(onPressed:busy?null:()=>editLive(()=>rotation=(rotation+270)%360),icon:const Icon(Icons.rotate_left),label:const Text('يسار')),
              OutlinedButton.icon(onPressed:busy?null:()=>editLive(()=>rotation=(rotation+90)%360),icon:const Icon(Icons.rotate_right),label:const Text('يمين')),
              FilterChip(label:const Text('عكس أفقي'),selected:mirror,onSelected:busy?null:(v)=>editLive(()=>mirror=v)),
            ]),
            Text('الدوران: $rotation°'),
            heading('✂️ قص الفيديو'),
            trimRow('البداية',start,true),
            trimRow('النهاية',end,false),
            RangeSlider(min:0,max:duration,values:RangeValues(start,end),
              labels:RangeLabels(clock(start),clock(end)),
              onChangeStart:busy?null:(v){dragStart=v.start;dragEnd=v.end;trimStartHandle=true;},
              onChanged:busy?null:(v){
                if(v.end-v.start>=VipTrimBounds.minimum){
                  trimStartHandle=(v.start-dragStart).abs()>=(v.end-dragEnd).abs();
                  edit((){start=v.start;end=v.end;});
                }
              },
              onChangeEnd:busy?null:(_)=>seekTrim(trimStartHandle)),
            Wrap(alignment:WrapAlignment.center,spacing:6,children:[
              TextButton(onPressed:busy||editedPreview!=null?null:()=>markPosition(true),child:const Text('اجعل الموضع بداية')),
              TextButton(onPressed:busy||editedPreview!=null?null:()=>markPosition(false),child:const Text('اجعل الموضع نهاية')),
              TextButton(onPressed:busy?null:()=>seekTrim(true),child:const Text('من البداية')),
            ]),
            Text('المدة النهائية: ${clock(finalDuration)}',textAlign:TextAlign.center,style:TextStyle(color:valid?gold:Colors.redAccent)),
            if(!valid)const Text('اختر جزءاً صالحاً لا يتجاوز الناتج دقيقة واحدة.',textAlign:TextAlign.center,style:TextStyle(color:Colors.redAccent)),
            heading('تكبير الفيديو'),
            Row(children:[Expanded(child:Slider(min:1,max:2,value:zoom,onChanged:busy?null:(v)=>editLive(()=>zoom=v))),Text('${zoom.toStringAsFixed(1)}×')]),
            heading('مستوى الصوت الأصلي'),
            Row(children:[Expanded(child:Slider(min:0,max:1,value:volume,onChanged:busy?null:changeVolume,onChangeEnd:busy?null:confirmVolume)),Text('${(volume*100).round()}%')]),
            heading('ستيكرات متحركة'),
            Wrap(spacing:6,runSpacing:4,children:[
              for(final item in stickers.entries)ChoiceChip(label:Text(item.value),selected:sticker==item.key,onSelected:busy?null:(_)=>editLive(()=>sticker=item.key)),
            ]),
            if(sticker!='none') ...[
              Wrap(spacing:6,runSpacing:4,children:[
                for(final item in const {'top':'أعلى','center':'وسط','bottom':'أسفل'}.entries)
                  ChoiceChip(label:Text(item.value),selected:position==item.key,onSelected:busy?null:(_)=>editLive(()=>position=item.key)),
              ]),
              Wrap(spacing:6,runSpacing:4,children:[
                for(final item in const {'none':'ثابت','pulse':'نبض','float':'طفو'}.entries)
                  ChoiceChip(label:Text(item.value),selected:motion==item.key,onSelected:busy?null:(_)=>editLive(()=>motion=item.key)),
              ]),
            ],
            const SizedBox(height:10),
            TextButton.icon(onPressed:busy?null:(){reset();unawaited(seekTrim(true));},icon:const Icon(Icons.restore),label:const Text('إعادة الإعدادات')),
          ],
          const SizedBox(height:6),
          const Text('التعديل محلي على الجهاز • MP4 حتى 6 MB • لا يتم النشر دون موافقتك.',textAlign:TextAlign.center),
        ])),
        if(original!=null)Container(
          padding:const EdgeInsets.fromLTRB(10,6,10,8),
          color:Theme.of(context).colorScheme.surface,
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            if(rendering)LinearProgressIndicator(value:progress),
            if(speedUpdating)const LinearProgressIndicator(),
            if(note.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Text(note,textAlign:TextAlign.center,style:const TextStyle(color:gold,fontSize:12))),
            Row(children:[
              Expanded(child:OutlinedButton.icon(onPressed:busy||!valid?null:()=>render(),icon:const Icon(Icons.play_circle_outline),label:const Text('معاينة MP4'))),
              const SizedBox(width:8),
              Expanded(child:FilledButton.icon(onPressed:busy||!valid?null:()=>render(saveDirectly:true),icon:const Icon(Icons.check_circle_outline),label:Text(rendering?'${(progress*100).round()}%':'حفظ التعديل'))),
            ]),
          ])),
        if(original==null&&note.isNotEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(note,textAlign:TextAlign.center,style:const TextStyle(color:gold))),
      ])))),
    ));
  }
}
