import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import '../lib/reel_photo_filters.dart';
import '../lib/reel_photo_editor.dart';

img.Image sample({int width=80, int height=120}) {
  final result = img.Image(width:width, height:height, numChannels:3);
  for (var y=0;y<height;y++) {
    for (var x=0;x<width;x++) {
      result.setPixelRgb(x,y,100 + x%50, 80 + y%50, 60);
    }
  }
  return result;
}

void main() {
  test('original filter is identity; 0 strength returns original', () {
    final source = sample();
    final original = renderVipPhoto(source, const VipPhotoEdits());
    final zero = renderVipPhoto(source, const VipPhotoEdits(preset:VipPhotoPreset.golden,strength:0));
    for (final item in [original,zero]) {
      final p = item.getPixel(7,9);
      expect([p.r,p.g,p.b],[107,89,60]);
    }
  });
  test('filters affect saved RGB, monochrome has equal channels, source is unmodified', () {
    final source = sample();
    final mono = renderVipPhoto(source, const VipPhotoEdits(preset:VipPhotoPreset.mono));
    final pixel = mono.getPixel(7,9);
    expect(pixel.r,pixel.g);
    expect(pixel.g,pixel.b);
    final golden = renderVipPhoto(source, const VipPhotoEdits(preset:VipPhotoPreset.golden));
    expect(golden.getPixel(7,9).r, greaterThan(107));
    expect(source.getPixel(7,9).r,107);
    expect(source.getPixel(7,9).b,60);
  });
  test('rotate, mirror, crop and adjust independently', () {
    final source = sample();
    final rotated = vipPhotoGeometry(source,const VipPhotoEdits(turns:1));
    expect([rotated.width,rotated.height],[120,80]);
    final square = vipPhotoGeometry(source,const VipPhotoEdits(crop:VipPhotoCrop.square));
    expect([square.width,square.height],[80,80]);
    final flipped = vipPhotoGeometry(source,const VipPhotoEdits(flipped:true));
    expect(flipped.getPixel(0,0).r, source.getPixel(79,0).r);
    final lighter = renderVipPhoto(source,const VipPhotoEdits(brightness:1));
    expect(lighter.getPixel(0,0).r, greaterThan(source.getPixel(0,0).r));
  });
  test('valid JPEG fits current Firestore cap and preserves crop', () {
    final input = sample(width:720,height:720);
    final bytes = encodeVipPhoto(input,const VipPhotoEdits(crop:VipPhotoCrop.story,preset:VipPhotoPreset.vivid));
    expect(bytes.length,lessThanOrEqualTo(vipPhotoMaxBytes));
    final out = img.decodeJpg(bytes)!;
    expect(out.height,greaterThan(out.width));
    expect(out.width/out.height,closeTo(9/16,.01));
    expect(() => prepareVipPhoto(Uint8List(0)),throwsStateError);
  });
  testWidgets('photo editor selects a filter and returns a JPEG', (tester) async {
    VipPhotoEditResult? saved;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context) => Scaffold(body: TextButton(
      child:const Text('open'), onPressed:() async {
        saved = await Navigator.of(context).push<VipPhotoEditResult>(MaterialPageRoute(
          builder:(_) => VipPhotoEditor(source:sample())));
      },
    )))));
    await tester.tap(find.text('open')); await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('photo-filter-golden'))); await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ')); await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.edits.preset,VipPhotoPreset.golden);
    expect(img.decodeJpg(saved!.bytes),isNotNull);
  });
}
