import 'dart:async';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart' as files;
import 'package:flutter/material.dart';
import 'reel_converter.dart' if (dart.library.html) 'reel_converter_web.dart';

class VipArtistSelection {
  final Uint8List bytes;
  final String title,artist;
  final double start;
  const VipArtistSelection(this.bytes,this.title,this.artist,this.start);
}

class VipArtistLibrary extends StatefulWidget {
  final String owner;
  final bool canSelect;
  const VipArtistLibrary({super.key,required this.owner,required this.canSelect});
  @override State<VipArtistLibrary> createState()=>_VipArtistLibraryState();
}

class _VipArtistLibraryState extends State<VipArtistLibrary> {
  static const gold=Color(0xffe5c477);
  static const mimeTypes=<String,String>{
    'mp3':'audio/mpeg','m4a':'audio/mp4','wav':'audio/wav',
    'aac':'audio/aac','ogg':'audio/ogg','flac':'audio/flac',
  };
  final player=AudioPlayer();
  Timer? previewTimer;
  StreamSubscription<void>? finished;
  List<Map<String,dynamic>> tracks=[];
  Map<String,dynamic>? selected;
  double start=0;
  String search='',notice='';
  bool busy=true,playing=false;
  @override void initState(){
    super.initState();
    finished=player.onPlayerComplete.listen((_){previewTimer?.cancel();if(mounted)setState(()=>playing=false);});
    reload();
  }
  @override void dispose(){previewTimer?.cancel();finished?.cancel();player.dispose();super.dispose();}
  Future<void> reload() async {
    if(!mounted)return;
    setState(()=>busy=true);
    try {
      final result=await listArtistTracks(widget.owner);
      if(mounted)setState(()=>tracks=result);
    } catch(e){if(mounted)setState(()=>notice='تعذر فتح المكتبة المحلية. تأكد من السماح بالتخزين في المتصفح.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String field(Map<String,dynamic> row,String key)=>row[key] as String;
  double duration(Map<String,dynamic> row)=>(row['duration'] as num).toDouble();
  String clock(double value){final s=value.floor();return '${s~/60}:${(s%60).toString().padLeft(2,'0')}';}
  Future<void> stop() async {
    previewTimer?.cancel();
    try{await player.stop();}catch(_){}
    if(mounted)setState(()=>playing=false);
  }
  Future<void> addTrack() async {
    if(busy)return;
    setState((){busy=true;notice='';});
    try{
      final chosen=await files.openFile(acceptedTypeGroups:const [
        files.XTypeGroup(label:'Audio',extensions:['mp3','m4a','wav','aac','ogg','flac'],
          mimeTypes:['audio/mpeg','audio/mp4','audio/wav','audio/aac','audio/ogg','audio/flac']),
      ]);
      if(chosen==null||!mounted)return;
      await stop();
      final mime=mimeTypes[chosen.name.split('.').last.toLowerCase()];
      final size=await chosen.length().timeout(const Duration(seconds:25));
      if(mime==null||size==0||size>20*1024*1024){setState(()=>notice='اختر ملف صوت MP3 أو M4A أو WAV أو صيغة مدعومة حتى 20 MB.');return;}
      if(!mounted)return;
      String artist='',title=chosen.name.replaceFirst(RegExp(r'\.[^.]+$'),''),source='';
      if(title.length>80)title=title.substring(0,80);
      bool rights=false;
      final approved=await showDialog<bool>(context:context,builder:(dialogContext)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
        title:const Text('إضافة أغنية الفنان'),
        scrollable:true,
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(chosen.name,maxLines:2,overflow:TextOverflow.ellipsis),
          TextFormField(maxLength:80,onChanged:(v)=>refresh(()=>artist=v),decoration:const InputDecoration(labelText:'اسم الفنان')),
          TextFormField(initialValue:title,maxLength:80,onChanged:(v)=>refresh(()=>title=v),decoration:const InputDecoration(labelText:'اسم الأغنية')),
          TextFormField(maxLength:500,keyboardType:TextInputType.url,onChanged:(v)=>source=v,
            decoration:const InputDecoration(labelText:'رابط YouTube / TikTok (اختياري)',helperText:'مرجع فقط، لا يتم تحميل الصوت من الرابط.')),
          CheckboxListTile(contentPadding:EdgeInsets.zero,value:rights,onChanged:(v)=>refresh(()=>rights=v??false),
            title:const Text('لدي الإذن باستخدام هذا التسجيل في الريلز.')),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialogContext,false),child:const Text('إلغاء')),
          FilledButton(onPressed:rights&&artist.trim().isNotEmpty&&title.trim().isNotEmpty?()=>Navigator.pop(dialogContext,true):null,child:const Text('حفظ محلياً')),
        ],
      )));
      if(approved!=true||!mounted)return;
      if(source.trim().isNotEmpty){
        final uri=Uri.tryParse(source.trim()),hosts=['youtube.com','youtu.be','tiktok.com'];
        if(uri==null||uri.scheme!='https'||uri.userInfo.isNotEmpty||uri.hasPort||!hosts.any((h)=>uri.host==h||uri.host.endsWith('.$h'))){
          setState(()=>notice='أدخل رابط HTTPS صالحاً من YouTube أو TikTok، أو اتركه فارغاً.');return;
        }
      }
      final bytes=await chosen.readAsBytes().timeout(const Duration(seconds:30));
      if(bytes.isEmpty||bytes.length>20*1024*1024)throw StateError('حجم الملف غير صالح.');
      await saveArtistTrack(widget.owner,artist,title,source,mime,bytes);
      if(mounted){setState(()=>notice='تم حفظ الأغنية على هذا الجهاز.');await reload();}
    }catch(e){if(mounted)setState(()=>notice='تعذر حفظ الأغنية. تحقق من صيغة الصوت والمساحة (12 أغنية أو 80 MB إجمالاً).');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> selectTrack(Map<String,dynamic> row) async {
    if(busy)return;
    await stop();
    if(mounted)setState((){selected=row;start=0;notice='';});
  }
  Future<void> preview() async {
    final row=selected;if(row==null||busy)return;
    if(playing){await stop();return;}
    setState((){busy=true;notice='';});
    try{
      final bytes=await readArtistTrack(widget.owner,field(row,'id'));
      if(!mounted)return;
      await player.play(BytesSource(bytes,mimeType:field(row,'mime')),position:Duration(milliseconds:(start*1000).round()));
      if(!mounted)return;
      setState(()=>playing=true);
      final remaining=(duration(row)-start).clamp(0.0,8.0).toDouble();
      previewTimer=Timer(Duration(milliseconds:(remaining*1000).round()),(){if(mounted)unawaited(stop());});
    }catch(e){if(mounted)setState(()=>notice='تعذرت المعاينة. حاول مجدداً أو اختر صيغة MP3.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> useTrack() async {
    final row=selected;if(row==null||busy||!widget.canSelect)return;
    setState(()=>busy=true);
    try{
      await stop();
      final bytes=await readArtistTrack(widget.owner,field(row,'id'));
      if(mounted)Navigator.pop(context,VipArtistSelection(bytes,field(row,'title'),field(row,'artist'),start));
    }catch(e){if(mounted)setState(()=>notice='تعذر قراءة الأغنية من المكتبة.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> deleteTrack() async {
    final row=selected;if(row==null||busy)return;
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('حذف الأغنية من هذا الجهاز؟'),
      content:Text(field(row,'title')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حذف'))],
    ));
    if(confirmed!=true||!mounted)return;
    setState(()=>busy=true);
    try{await stop();await removeArtistTrack(widget.owner,field(row,'id'));if(mounted){setState((){selected=null;start=0;notice='تم حذف الأغنية.';});await reload();}}
    catch(e){if(mounted)setState(()=>notice='تعذر حذف الأغنية. حاول مجدداً.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final row=selected,q=search.trim().toLowerCase();
    final filtered=tracks.where((t)=>'${field(t,'artist')} ${field(t,'title')}'.toLowerCase().contains(q));
    final maxStart=row==null?0.0:(duration(row)-2).clamp(0.0,898.0).toDouble();
    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:const Text('VIP Music Library')),
      body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:ListView(padding:const EdgeInsets.all(16),children:[
        const Text('أغاني الفنانين',style:TextStyle(color:gold,fontSize:22,fontWeight:FontWeight.bold)),
        const Text('مكتبة خاصة بهذا الحساب على هذا الجهاز. لا تُرفع الملفات إلى الإنترنت حتى تستخدمها في منشور.'),
        const SizedBox(height:12),
        FilledButton.icon(onPressed:busy?null:addTrack,icon:const Icon(Icons.add),label:const Text('إضافة أغنية مرخّصة من ملفاتك')),
        const SizedBox(height:12),
        TextField(onChanged:(v)=>setState(()=>search=v),enabled:!busy,
          decoration:const InputDecoration(prefixIcon:Icon(Icons.search),labelText:'بحث باسم الفنان أو الأغنية')),
        const SizedBox(height:8),
        Text('${tracks.length} / 12 • حد التخزين 80 MB',style:const TextStyle(color:gold)),
        if(busy)const LinearProgressIndicator(),
        if(tracks.isEmpty&&!busy)const Padding(padding:EdgeInsets.symmetric(vertical:20),child:Text('ما في أغاني مضافة بعد.',textAlign:TextAlign.center)),
        if(tracks.isNotEmpty&&filtered.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('ما في نتائج للبحث.')),
        for(final track in filtered)Card(
          child:ListTile(enabled:!busy,selected:row!=null&&field(row,'id')==field(track,'id'),
            onTap:()=>selectTrack(track),leading:const Icon(Icons.music_note,color:gold),
            title:Text(field(track,'title'),maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Text('${field(track,'artist')} • ${clock(duration(track))}',maxLines:2,overflow:TextOverflow.ellipsis),
            trailing:const Icon(Icons.chevron_right)),
        ),
        if(row!=null)...[
          const Divider(color:gold),
          Text(field(row,'title'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
          Text(field(row,'artist'),style:const TextStyle(color:gold)),
          if(field(row,'source').isNotEmpty)Text('مرجع: ${field(row,'source')}',maxLines:2,overflow:TextOverflow.ellipsis),
          const SizedBox(height:6),
          Text('بداية الصوت: ${clock(start)} / ${clock(duration(row))}'),
          if(maxStart>0)Slider(value:start.clamp(0.0,maxStart).toDouble(),min:0,max:maxStart,
            onChanged:busy||playing?null:(v)=>setState(()=>start=v)),
          OutlinedButton.icon(onPressed:busy?null:preview,icon:Icon(playing?Icons.stop_circle_outlined:Icons.play_circle_outline),
            label:Text(playing?'إيقاف المعاينة':'معاينة حتى 8 ثوانٍ')),
          FilledButton.icon(onPressed:busy||!widget.canSelect?null:useTrack,icon:const Icon(Icons.check),
            label:const Text('استخدام الأغنية في الريل')),
          if(!widget.canSelect)const Text('اختر فيديو أو مقاطع AutoCut أولاً لاستخدام الأغنية.'),
          TextButton.icon(onPressed:busy?null:deleteTrack,icon:const Icon(Icons.delete_outline),label:const Text('حذف من المكتبة')),
        ],
        if(notice.isNotEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(notice,textAlign:TextAlign.center,style:const TextStyle(color:gold))),
      ]))))));
  }
}
