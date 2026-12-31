import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_member_page.dart';
import 'package:qr_flutter/qr_flutter.dart';

Widget card({String fullName='Test Artist',String position='Art producer',String region='Lebanon',String job='أخرى'}) =>
  MaterialApp(home:Scaffold(body:SingleChildScrollView(child:Center(child:SizedBox(width:320,child:VipAuroraMemberCard(
    uid:'testMember123',username:'StageName',fullName:fullName,position:position,job:job,region:region,image:null,mine:true))))));

void main(){
  testWidgets('VIP card keeps member number and QR; displays separate professional fields',(tester)async{
    await tester.pumpWidget(card());
    expect(find.text('VIP MEMBER'),findsOneWidget);
    expect(find.text('Test Artist'),findsOneWidget);
    expect(find.text('StageName'),findsOneWidget);
    expect(find.text('Art producer'),findsOneWidget);
    expect(find.text('Lebanon'),findsOneWidget);
    expect(find.text('أخرى'),findsNothing);
    expect(find.byType(QrImageView),findsOneWidget);
    expect(find.text(vipMemberNumber('testMember123')),findsOneWidget);
    expect(vipMemberLinkUid(Uri.parse(vipMemberLink('testMember123'))),'testMember123');
    expect(tester.takeException(),isNull);
  });
  testWidgets('legacy profile uses nickname and category; optional fields do not block QR',(tester)async{
    await tester.pumpWidget(card(fullName:'',position:'',region:'',job:'موسيقيون'));
    expect(find.text('StageName'),findsOneWidget);
    expect(find.text('موسيقيون'),findsOneWidget);
    expect(find.text('البلد / المنطقة'),findsNothing);
    expect(find.byType(QrImageView),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('long permitted fields wrap in narrow card',(tester)async{
    await tester.pumpWidget(card(fullName:List.filled(10,'اسم طويل').join(' '),position:List.filled(10,'منتج فني').join(' '),region:List.filled(10,'لبنان').join(' ')));
    expect(tester.takeException(),isNull);
  });
}
