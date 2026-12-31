import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_admission_page.dart';
import 'package:arab_vip/vip_aurora_luxury.dart';

Widget show(Widget child)=>MaterialApp(theme:VipAuroraLuxury.theme(),home:Scaffold(
  body:Directionality(textDirection:TextDirection.rtl,child:SingleChildScrollView(child:Center(
    child:SizedBox(width:270,child:child))))));

void main(){
  testWidgets('direct admin shortcut displays count and its button opens the reviewer',(tester)async{
    var opened=0;
    await tester.pumpWidget(show(VipAdmissionAdminTile(pendingCount:3,onOpen:()=>opened++)));
    expect(find.text('إدارة العضوية'),findsOneWidget);
    expect(find.text('3'),findsOneWidget);
    await tester.tap(find.text('قبول طلبات العضوية'));
    expect(opened,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('empty list still opens; capped count is not presented as an exact total',(tester)async{
    await tester.pumpWidget(show(VipAdmissionAdminTile(pendingCount:0,onOpen:(){})));
    expect(find.text('لا توجد طلبات جديدة.'),findsOneWidget);
    expect(find.text('قبول طلبات العضوية'),findsOneWidget);
    await tester.pumpWidget(show(VipAdmissionAdminTile(pendingCount:50,onOpen:(){})));
    expect(find.text('50+'),findsOneWidget);
  });
  testWidgets('accept and reject are distinct, disabled while processing',(tester)async{
    var accepted=0,rejected=0;
    await tester.pumpWidget(show(VipAdmissionReviewActions(onAccept:()=>accepted++,onReject:()=>rejected++)));
    await tester.tap(find.text('قبول العضوية وتفعيلها'));
    expect(accepted,1);expect(rejected,0);
    await tester.tap(find.text('رفض الطلب'));
    expect(rejected,1);
    await tester.pumpWidget(show(const VipAdmissionReviewActions(onAccept:null,onReject:null,working:true)));
    expect(find.byType(LinearProgressIndicator),findsOneWidget);
    expect(tester.widget<FilledButton>(find.byWidgetPredicate((w)=>w is FilledButton)).onPressed,isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,isNull);
    expect(tester.takeException(),isNull);
  });
}
