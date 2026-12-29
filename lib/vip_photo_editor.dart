import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const vipPhotoInputLimit = 20000000;
const vipChatPhotoLimit = 240000;
const vipAvatarLimit = 40000;

img.Image decodeVipPhoto(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > vipPhotoInputLimit) throw const FormatException('حد حجم الصورة 20 MB');
  final decoded = img.decodeImage(bytes);
  if (decoded == null || decoded.width * decoded.height > 32000000) throw const FormatException('صيغة أو حجم الصورة غير مدعوم');
  return img.bakeOrientation(decoded);
}

img.Image _fitPhoto(img.Image source, int maxSide) {
  final maxOriginal = math.max(source.width, source.height);
  if (maxOriginal <= maxSide) return source;
  return img.copyResize(source,
    width: math.max(1, (source.width * maxSide / maxOriginal).round()),
    height: math.max(1, (source.height * maxSide / maxOriginal).round()),
    interpolation: img.Interpolation.linear);
}

img.Image _opaquePhoto(img.Image source) {
  final clean = img.Image(width: source.width, height: source.height, numChannels: 3);
  img.fill(clean, color: img.ColorRgb8(20, 9, 14));
  img.compositeImage(clean, source);
  return clean;
}

String encodeChatPhoto(img.Image source) {
  for (final size in [960, 720, 540, 360]) {
    final clean = _opaquePhoto(_fitPhoto(source, size));
    for (final quality in [82, 68, 52, 38]) {
      final value = base64Encode(img.encodeJpg(clean, quality: quality));
      if (value.length <= vipChatPhotoLimit) return value;
    }
  }
  throw const FormatException('لم يمكن ضغط الصورة');
}

img.Image makeVipAvatar(img.Image source, {bool contain = false, int quarterTurns = 0,
    double zoom = 1, double horizontal = 0, double vertical = 0, int size = 192}) {
  final turns = quarterTurns % 4;
  final rotated = turns == 0 ? source : img.copyRotate(source, angle: turns * 90);
  final canvas = img.Image(width: size, height: size, numChannels: 3);
  img.fill(canvas, color: img.ColorRgb8(20, 9, 14));
  if (contain) {
    final f = size / math.max(rotated.width, rotated.height);
    final scaled = img.copyResize(rotated, width: math.max(1, (rotated.width * f).round()),
        height: math.max(1, (rotated.height * f).round()), interpolation: img.Interpolation.linear);
    img.compositeImage(canvas, scaled, dstX: (size-scaled.width)~/2, dstY: (size-scaled.height)~/2);
  } else {
    final side = math.max(1, (math.min(rotated.width, rotated.height) / zoom.clamp(1.0, 4.0)).round());
    final x = ((rotated.width-side) * (horizontal.clamp(-1.0,1.0)+1)/2).round();
    final y = ((rotated.height-side) * (vertical.clamp(-1.0,1.0)+1)/2).round();
    final crop = img.copyCrop(rotated, x:x,y:y,width:side,height:side);
    final scaled = img.copyResize(crop,width:size,height:size,interpolation:img.Interpolation.linear);
    img.compositeImage(canvas, scaled);
  }
  return canvas;
}

String encodeVipAvatar(img.Image source) {
  for (final quality in [85, 70, 55, 40, 25]) {
    final value=base64Encode(img.encodeJpg(source,quality:quality));
    if(value.length<=vipAvatarLimit) return value;
  }
  throw const FormatException('تعذر تصغير الصورة الرمزية');
}

Future<img.Image?> pickVipPhoto() async {
  final file=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:1800,maxHeight:1800);
  if(file==null) return null;
  if(await file.length()>vipPhotoInputLimit) throw const FormatException('حد حجم الصورة 20 MB');
  return decodeVipPhoto(await file.readAsBytes());
}

Future<String?> editVipAvatar(BuildContext context, img.Image source) =>
    showDialog<String>(context:context,builder:(_)=>_VipAvatarEditor(source:source));

class _VipAvatarEditor extends StatefulWidget {
  final img.Image source;
  const _VipAvatarEditor({required this.source});
  @override State<_VipAvatarEditor> createState()=>_VipAvatarEditorState();
}

class _VipAvatarEditorState extends State<_VipAvatarEditor> {
  bool contain=false;
  int turns=0;
  double zoom=1, x=0, y=0;
  late Uint8List preview;
  img.Image get output => makeVipAvatar(widget.source,contain:contain,quarterTurns:turns,zoom:zoom,horizontal:x,vertical:y);
  void refresh(){preview=Uint8List.fromList(img.encodeJpg(output,quality:80));}
  void change(VoidCallback edit){setState((){edit();refresh();});}
  @override void initState(){super.initState();refresh();}
  @override Widget build(BuildContext context)=>AlertDialog(
    title:const Text('تعديل الصورة الشخصية'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ClipOval(child:Image.memory(preview,width:160,height:160,fit:BoxFit.cover,gaplessPlayback:true)),
      const SizedBox(height:12),
      Wrap(spacing:6,children:[
        ChoiceChip(label:const Text('قص مربع'),selected:!contain,onSelected:(_)=>change(()=>contain=false)),
        ChoiceChip(label:const Text('الصورة كاملة'),selected:contain,onSelected:(_)=>change(()=>contain=true)),
        IconButton(tooltip:'تدوير 90°',onPressed:()=>change(()=>turns=(turns+1)%4),icon:const Icon(Icons.rotate_right)),
      ]),
      if(!contain)...[
        const Text('التكبير'),
        Slider(value:zoom,min:1,max:4,onChanged:(v)=>change(()=>zoom=v)),
        const Text('الموضع الأفقي'),
        Slider(value:x,min:-1,max:1,onChanged:(v)=>change(()=>x=v)),
        const Text('الموضع العمودي'),
        Slider(value:y,min:-1,max:1,onChanged:(v)=>change(()=>y=v)),
      ],
      TextButton(onPressed:()=>change((){contain=false;turns=0;zoom=1;x=0;y=0;}),child:const Text('إعادة الضبط')),
    ])),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){try{Navigator.pop(context,encodeVipAvatar(output));}catch(_){ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content:Text('تعذر تصغير الصورة')));}},child:const Text('اعتماد الصورة')),
    ],
  );
}
