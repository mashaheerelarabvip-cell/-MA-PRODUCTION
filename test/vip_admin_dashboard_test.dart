import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_admin_access.dart';
import 'package:arab_vip/vip_admin_dashboard.dart';
import 'package:arab_vip/vip_aurora_luxury.dart';

void main(){
  test('the identity must be the same verified account with an email',(){
    bool ok(String? uid,bool verified,String? email)=>vipAdminIdentityMatches(
      expectedUid:'owner',uid:uid,emailVerified:verified,email:email);
    expect(ok('owner',true,'owner@example.test'),isTrue);
    expect(ok('other',true,'owner@example.test'),isFalse);
    expect(ok(null,true,'owner@example.test'),isFalse);
    expect(ok('owner',false,'owner@example.test'),isFalse);
    expect(ok('owner',true,''),isFalse);
    expect(ok('owner',true,null),isFalse);
  });
  test('only one of the sixteen role combinations may pass',(){
    for(final confirmed in [false,true]){
      for(final access in [false,true]){
        for(final admin in [false,true]){
          for(final sanction in [false,true]){
            expect(vipAdminServerRoleAllowed(confirmed:confirmed,accessEnabled:access,
              adminEnabled:admin,sanctionExists:sanction),confirmed&&access&&admin&&!sanction);
          }
        }
      }
    }
  });
  test('counts distinguish zero, cap, cache, and errors',(){
    expect(vipAdminCountLabel(0,confirmed:true),'0');
    expect(vipAdminCountLabel(49,confirmed:true),'49');
    expect(vipAdminCountLabel(50,confirmed:true),'50+');
    expect(vipAdminCountLabel(100,confirmed:true),'50+');
    expect(vipAdminCountLabel(0,confirmed:false),'—');
    expect(vipAdminCountLabel(null,confirmed:false,failed:true),'غير متاح');
  });
  testWidgets('small RTL dashboard invokes the three distinct destinations',(tester) async {
    await tester.binding.setSurfaceSize(const Size(320,1050));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    final opened=<String>[];
    await tester.pumpWidget(MaterialApp(theme:VipAuroraLuxury.theme(),home:Scaffold(body:Directionality(
      textDirection:TextDirection.rtl,child:VipAdminDashboardContent(pending:'50+',postReports:'0',commentReports:'—',
        onAdmission:()=>opened.add('admission'),onRooms:()=>opened.add('rooms'),onAudience:()=>opened.add('audience'))))));
    expect(find.text('50+'),findsOneWidget);
    expect(find.text('0'),findsOneWidget);
    expect(find.text('—'),findsOneWidget);
    for(final button in ['فتح طلبات الانتساب','فتح إدارة الغرف','فتح إدارة البلاغات']){
      await tester.ensureVisible(find.text(button));
      await tester.tap(find.text(button));
    }
    expect(opened,['admission','rooms','audience']);
    expect(tester.takeException(),isNull);
  });
  testWidgets('wide layout has no overflow and shows separate report counts',(tester) async {
    await tester.binding.setSurfaceSize(const Size(1024,768));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(textDirection:TextDirection.rtl,
      child:VipAdminDashboardContent(pending:'3',postReports:'4',commentReports:'5',
        onAdmission:(){},onRooms:(){},onAudience:(){})))));
    expect(find.text('بلاغات المنشورات'),findsOneWidget);
    expect(find.text('بلاغات التعليقات'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
