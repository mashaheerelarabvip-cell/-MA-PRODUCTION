import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_audience_ui.dart';
import 'package:arab_vip/vip_audience_post_likes.dart';

Widget app(Widget body)=>MaterialApp(home:Scaffold(body:Directionality(textDirection:TextDirection.rtl,child:body)));

class PreviewProbe extends StatefulWidget {
  final VoidCallback onMount,onDispose;
  const PreviewProbe({super.key,required this.onMount,required this.onDispose});
  @override State<PreviewProbe> createState()=>_PreviewProbeState();
}
class _PreviewProbeState extends State<PreviewProbe>{
  @override void initState(){super.initState();widget.onMount();}
  @override void dispose(){widget.onDispose();super.dispose();}
  @override Widget build(BuildContext context)=>const Text('المحتوى المحمي');
}
void main(){
  test('repeated refreshes coalesce; write queues one new count',() async {
    final requests=<Completer<int?>>[];
    var changes=0;
    final counter=VipAudienceCountRefresh(load:(){
      final next=Completer<int?>();requests.add(next);return next.future;
    },onChanged:()=>changes++);
    counter.refresh();counter.refresh();counter.refresh();
    expect(requests.length,1);expect(counter.loading,isTrue);
    counter.refresh(afterWrite:true);counter.refresh(afterWrite:true);
    requests.first.complete(4);await Future<void>.delayed(Duration.zero);
    expect(requests.length,2);expect(counter.loading,isTrue);expect(counter.value,isNull);
    requests.last.complete(5);await Future<void>.delayed(Duration.zero);
    expect(counter.loading,isFalse);expect(counter.value,5);expect(changes,2);
    counter.refresh();expect(requests.length,3);
    counter.dispose();requests.last.complete(10);await Future<void>.delayed(Duration.zero);
    expect(counter.value,isNull);expect(changes,3);
  });
  test('failed count remains unknown and is retryable',() async {
    var calls=0;
    final counter=VipAudienceCountRefresh(load:()async{
      calls++;if(calls==1)throw StateError('offline');return 0;
    },onChanged:(){});
    counter.refresh();await Future<void>.delayed(Duration.zero);
    expect(counter.value,isNull);expect(counter.loading,isFalse);
    counter.refresh();await Future<void>.delayed(Duration.zero);expect(counter.value,0);
    counter.dispose();
  });
  testWidgets('deferred protected preview mounts only when expanded and disposes on collapse',(tester)async{
    var mounted=0,disposed=0;
    await tester.pumpWidget(app(VipDeferredModerationPreview(previewBuilder:(_)=>PreviewProbe(
      onMount:()=>mounted++,onDispose:()=>disposed++))));
    expect(mounted,0);expect(find.text('المحتوى المحمي'),findsNothing);
    await tester.tap(find.text('معاينة المحتوى'));await tester.pump();
    expect(mounted,1);expect(find.text('المحتوى المحمي'),findsOneWidget);
    await tester.tap(find.text('إخفاء المعاينة'));await tester.pump();
    expect(disposed,1);expect(find.text('المحتوى المحمي'),findsNothing);
  });
  testWidgets('mobile viewport scrolls large composer and lazily builds rows',(tester)async{
    await tester.binding.setSurfaceSize(const Size(320,220));addTearDown(()=>tester.binding.setSurfaceSize(null));
    var built=0;
    await tester.pumpWidget(app(VipAudienceLazyList<int>(items:List.generate(50,(i)=>i),idOf:(i)=>'$i',
      header:Column(children:[const SizedBox(height:180,child:Text('منشور')),
        const TextField(maxLines:2),FilledButton(onPressed:(){},child:const Text('إرسال'))]),
      itemBuilder:(c,i){built++;return SizedBox(height:80,child:Text('عنصر $i'));},
      footer:const Text('نهاية القائمة'))));
    expect(tester.takeException(),isNull);expect(built,lessThan(50));
    await tester.scrollUntilVisible(find.text('إرسال'),100,scrollable:find.byType(Scrollable).first);
    expect(find.text('إرسال'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('row identity is preserved when reordered',(tester)async{
    var items=['a','b'];
    late StateSetter change;
    await tester.pumpWidget(app(StatefulBuilder(builder:(c,setState){
      change=setState;
      return VipAudienceLazyList<String>(items:items,idOf:(s)=>s,itemBuilder:(c,s)=>VipDeferredModerationPreview(
        previewBuilder:(_)=>Text('preview $s')));
    })));
    await tester.tap(find.text('معاينة المحتوى').first);await tester.pump();
    expect(find.text('preview a'),findsOneWidget);expect(find.text('preview b'),findsNothing);
    change(()=>items=['b','a']);await tester.pump();
    expect(find.text('preview a'),findsOneWidget);expect(find.text('preview b'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
