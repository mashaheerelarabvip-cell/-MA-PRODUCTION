import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_manual_preview_frame.dart';

void main(){
  test('trim start and end can move independently without crossing',(){
    final b=VipTrimBounds(0,10,10).setStart(2).setEnd(6);
    expect(b.start,2);expect(b.end,6);
    expect(b.setStart(9).end-b.setStart(9).start,closeTo(.25,.00001));
    expect(b.setEnd(-2).end-b.setEnd(-2).start,closeTo(.25,.00001));
    expect(b.setStart(-9).start,0);
    expect(b.setEnd(99).end,10);
  });
  testWidgets('raw preview rotates immediately but rendered video is not rotated twice',(tester) async{
    Future<void> paint(int rotation,bool rendered) async{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:SizedBox(width:320,height:320,
        child:VipManualPreviewFrame(aspectRatio:0.5,rotation:rotation,zoom:1.5,mirror:true,rendered:rendered,
          overlay:const SizedBox(key:ValueKey('sticker-overlay')),child:const ColoredBox(color:Colors.blue)))))));
    }
    await paint(0,false);
    expect(tester.getSize(find.byType(AspectRatio)),const Size(160,320));
    expect(find.byKey(const ValueKey('sticker-overlay')),findsOneWidget);
    await paint(90,false);
    expect(tester.getSize(find.byType(AspectRatio)),const Size(320,160));
    expect(tester.widget<RotatedBox>(find.byType(RotatedBox)).quarterTurns,1);
    final raw=tester.widget<Transform>(find.descendant(of:find.byType(VipManualPreviewFrame),matching:find.byType(Transform)));
    expect(raw.transform.entry(0,0),-1.5);
    await paint(270,true);
    expect(find.byKey(const ValueKey('sticker-overlay')),findsNothing);
    expect(tester.getSize(find.byType(AspectRatio)),const Size(160,320));
    expect(tester.widget<RotatedBox>(find.byType(RotatedBox)).quarterTurns,0);
    final exported=tester.widget<Transform>(find.descendant(of:find.byType(VipManualPreviewFrame),matching:find.byType(Transform)));
    expect(exported.transform.entry(0,0),1);
  });
}
