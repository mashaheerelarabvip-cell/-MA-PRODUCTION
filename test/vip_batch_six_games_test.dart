import 'dart:math';
import 'package:arab_vip/vip_batch_six_logic.dart';
import 'package:arab_vip/vip_batch_six_games.dart';
import 'package:arab_vip/vip_batch_five_games.dart';
import 'package:arab_vip/vip_hockey.dart';
import 'package:arab_vip/vip_scroll_behavior.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('table tennis returns paddle hits, scores missed balls, and ends at seven',(){
    final g=VipPaddle();
    g.aim(-10);expect(g.paddle,.13);g.aim(.5);
    g.ballX=.5;g.ballY=.899;g.vy=.02;g.vx=0;
    g.step();expect(g.vy,lessThan(0));
    for(int i=0;i<7;i++){g.ballY=.999;g.vy=.02;g.step();}
    expect(g.opponent,7);expect(g.ended,true);
  });
  test('space collision, fuel, steering and successful journey',(){
    final g=VipSpace(Random(3));
    g.move(-10);expect(g.lane,0);
    g.items=[(lane:0,row:4,fuel:false)];g.step();expect(g.health,2);
    g.items=[(lane:0,row:4,fuel:true)];g.step();expect(g.health,3);
    for(int i=0;i<43;i++){g.items=[];g.step();}
    expect(g.won,true);expect(g.ended,true);
  });
  test('block placement clears full row and column; invalid placement does not consume a piece',(){
    final g=VipBlocks(Random(2));
    g.tray=[0,0,0];
    for(int i=1;i<6;i++){g.board[i]=1;g.board[i*6]=1;}
    expect(g.place(0,0,1),false);expect(g.tray[0],0);
    expect(g.place(0,0,0),true);expect(g.lines,2);expect(g.score,21);
    expect(g.board.every((v)=>v==0),true);
    expect(g.tray[0],isNull);
  });
  test('bike scores matching gates and completes track; wrong gates drain energy',(){
    final g=VipBike(Random(1));
    for(int i=0;i<20;i++){g.steer(g.target-g.lane);g.step();}
    expect(g.won,true);expect(g.score,200);
    final bad=VipBike(Random(2));
    for(int i=0;i<3;i++){bad.steer((bad.target+1)%3-bad.lane);bad.step();}
    expect(bad.ended,true);expect(bad.won,false);
  });
  test('brain answers are unique, valid and count exactly ten',(){
    for(int seed=0;seed<10;seed++){
      final g=VipBrain(Random(seed));
      for(final q in g.questions){
        expect(q.options.toSet(),hasLength(4));expect(q.options,contains(q.answer));
        expect(g.answer(q.answer),true);
      }
      expect(g.score,10);expect(g.ended,true);expect(g.answer(0),isNull);
    }
  });
  test('hockey does not remain pinned at rail or corner',(){
    for(final corner in [(7.0,7.0),(293.0,7.0),(7.0,343.0),(293.0,343.0)]){
      final g=VipHockey();g.x=corner.$1;g.y=corner.$2;g.vx=0;g.vy=0;
      var escaped=false;
      for(int i=0;i<150;i++){
        g.step();expect(g.x.isFinite&&g.y.isFinite,true);
        expect(g.x,inInclusiveRange(7.0,293.0));
        if((g.x-corner.$1).abs()+(g.y-corner.$2).abs()>55)escaped=true;
      }
      expect(escaped,true);
    }
  });

  Future<void> mount(WidgetTester t,Widget w)async{
    t.view.physicalSize=const Size(360,640);t.view.devicePixelRatio=1;
    addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(theme:ThemeData.dark(),scrollBehavior:const VipScrollBehavior(),
      home:Scaffold(body:Directionality(textDirection:TextDirection.rtl,child:SingleChildScrollView(
        padding:const EdgeInsets.all(16),child:w)))));
    await t.pumpAndSettle();
  }
  Future<void> tap(WidgetTester t,String id)async{
    final f=find.byKey(ValueKey(id));await t.ensureVisible(f);await t.pump();
    await t.tap(f);await t.pump();
  }
  testWidgets('vertical gold scrollbar shows on touch RTL and scrolls by dragging',(t)async{
    await mount(t,SizedBox(width:double.infinity,child:Column(children:List.generate(40,(i)=>SizedBox(height:55,child:Text('Item $i'))))));
    final scrollbar=t.widget<RawScrollbar>(find.byType(RawScrollbar).first);
    expect(scrollbar.thumbVisibility,true);expect(scrollbar.interactive,true);
    expect(scrollbar.scrollbarOrientation,ScrollbarOrientation.right);
    expect(scrollbar.controller, isNotNull);
    final before=scrollbar.controller!.offset;
    expect(scrollbar.controller!.position.maxScrollExtent,greaterThan(0));
    final rect=t.getRect(find.byType(RawScrollbar).first);
    // Match the framework's real touch sequence: let the zero-duration
    // thumb press recognizer accept before sending drag movement.
    final finger=await t.startGesture(Offset(rect.right-3,rect.top+30));
    await t.pump(const Duration(milliseconds:100));
    await finger.moveBy(const Offset(0,260));
    await t.pump();
    await finger.up();
    await t.pumpAndSettle();
    expect(scrollbar.controller!.offset,greaterThan(before));
    expect(t.takeException(),isNull);
  });
  testWidgets('hockey lower-half drag does not scroll away and score fits phone',(t)async{
    await mount(t,const VipHockeyGame());
    final field=find.byKey(const ValueKey('hockey-field'));
    final score=find.byKey(const ValueKey('hockey-score'));
    expect(t.getRect(score).top,greaterThanOrEqualTo(0));
    final ctrl=t.widget<RawScrollbar>(find.byType(RawScrollbar).first).controller!;
    final before=ctrl.offset;
    final rect=t.getRect(field);
    await t.dragFrom(Offset(rect.center.dx,rect.bottom-22),const Offset(45,-65));
    await t.pump();expect(ctrl.offset,before);
    await tap(t,'hockey-start');
    await t.pump(const Duration(milliseconds:250));
    await t.pumpWidget(const SizedBox());await t.pump();
    expect(t.takeException(),isNull);
  });
  testWidgets('new games accept actions and active timers are disposed',(t)async{
    await mount(t,const VipPaddleGame());await tap(t,'paddle-left');await tap(t,'paddle-start');
    await t.pump(const Duration(milliseconds:100));
    await mount(t,const VipSpaceGame());await tap(t,'space-right');await tap(t,'space-start');
    await t.pump(const Duration(milliseconds:700));
    expect(find.textContaining('الرحلة: 1/45'),findsOneWidget);
    await mount(t,const VipBlocksGame());await tap(t,'blocks-piece-0');await tap(t,'blocks-cell-0');
    expect(find.textContaining('النقاط: 0'),findsNothing);
    await mount(t,const VipBikeGame());await tap(t,'bike-start');
    await t.pump(const Duration(milliseconds:1400));
    expect(find.textContaining('المنعطف: 1/20'),findsOneWidget);
    await mount(t,const VipBrainGame());await tap(t,'brain-answer-0');
    expect(find.textContaining('الأسئلة: 1/10'),findsOneWidget);
    await t.pumpWidget(const SizedBox());await t.pump(const Duration(seconds:2));
    expect(t.takeException(),isNull);
  });
}
