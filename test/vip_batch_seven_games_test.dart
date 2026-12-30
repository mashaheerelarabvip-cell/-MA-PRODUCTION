import 'dart:math';
import 'package:arab_vip/vip_batch_seven_logic.dart';
import 'package:arab_vip/vip_batch_seven_games.dart';
import 'package:arab_vip/vip_scroll_behavior.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('golf scores a hole, advances through courses and bounds rebounds',(){
    final g=VipMiniGolf();
    for(int i=0;i<3;i++){
      g.x=g.hole.$1-20;g.y=g.hole.$2;
      g.aim(g.hole.$1,g.hole.$2);g.power=.5;
      g.shoot();expect(g.sunk,true);expect(g.strokes,1);
      expect(g.x,g.hole.$1);expect(g.y,g.hole.$2);
      g.next();
    }
    expect(g.ended,true);expect(g.total,3);
    final h=VipMiniGolf();h.aim(-100,-100);h.power=1;
    for(int i=0;i<8;i++){
      h.shoot();
      expect(h.x,inInclusiveRange(7.0,293.0));expect(h.y,inInclusiveRange(7.0,263.0));
    }
    expect(h.sunk||h.failed,true);
  });

  test('mazes reciprocal walls, every cell reachable and exit can be solved',(){
    for(int seed=0;seed<20;seed++){
      final g=VipLightMaze(Random(seed));
      final paths=<int,List<int>>{0:[]},queue=<int>[0];
      for(int q=0;q<queue.length;q++){
        final u=queue[q];
        for(int d=0;d<4;d++){
          final v=VipLightMaze.neighbor(u,d);
          final wall=(g.walls[u]&(1<<d))!=0;
          if(v==null){expect(wall,true);continue;}
          expect(wall,(g.walls[v]&(1<<((d+2)%4)))!=0);
          if(!wall&&!paths.containsKey(v)){paths[v]=[...paths[u]!,d];queue.add(v);}
        }
      }
      expect(paths.length,49);
      expect(g.move(-1),false);
      for(final d in paths[48]!){expect(g.move(d),true);}
      expect(g.won,true);expect(g.moves,paths[48]!.length);
    }
  });

  test('rings count ten attempts, accurate centers earn 20 and misses zero',(){
    final g=VipRingToss(Random(1));
    for(int i=0;i<10;i++){
      g.marker=i.isEven?g.target:0;
      expect(g.toss(),i.isEven);
    }
    expect(g.ended,true);expect(g.score,100);expect(g.hits,5);expect(g.toss(),isNull);
    final h=VipRingToss(Random(2));
    for(int i=0;i<200;i++){h.step();expect(h.marker,inInclusiveRange(0.0,1.0));}
  });

  test('Arabic words preserve every letter; no repeated selections and score once',(){
    final g=VipWordBuild(Random(4));
    for(int n=0;n<8;n++){
      expect((g.letters.toList()..sort()),(g.word.split('')..sort()));
      expect(g.check(),false);expect(g.choose(-1),false);
      for(final c in g.word.split('')){
        final i=List.generate(g.letters.length,(i)=>i).firstWhere((i)=>g.letters[i]==c&&!g.selected.contains(i));
        expect(g.choose(i),true);expect(g.choose(i),false);
      }
      expect(g.check(),true);expect(g.check(),false);expect(g.score,n+1);g.next();
    }
    expect(g.ended,true);
  });

  test('sequence grows from two to ten symbols, wins or loses correctly',(){
    final g=VipSequence(Random(8));
    for(int n=0;n<9;n++){
      expect(g.sequence.length,n+2);
      for(final i in g.sequence){expect(g.choose(i),true);}
      expect(g.roundComplete,true);g.next();
    }
    expect(g.won,true);
    final h=VipSequence(Random(9));expect(h.choose((h.sequence.first+1)%6),false);expect(h.lost,true);
  });

  Future<void> mount(WidgetTester t,Widget w)async{
    t.view.physicalSize=const Size(360,640);t.view.devicePixelRatio=1;
    addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(theme:ThemeData.dark(),scrollBehavior:const VipScrollBehavior(),
      home:Scaffold(body:Directionality(textDirection:TextDirection.rtl,child:SingleChildScrollView(
        padding:const EdgeInsets.all(16),child:SizedBox(width:double.infinity,child:w))))));
    await t.pumpAndSettle();
  }
  Future<void> tap(WidgetTester t,String id)async{
    final f=find.byKey(ValueKey(id));await t.ensureVisible(f);await t.pump();
    await t.tap(f);await t.pump();
  }
  testWidgets('golf shot and maze controls work on a narrow phone',(t)async{
    await mount(t,const VipMiniGolfGame());
    await tap(t,'mini-golf-board');await tap(t,'mini-golf-shot');
    expect(find.textContaining('الضربات: 1/8'),findsOneWidget);
    await mount(t,const VipLightMazeGame());
    await tap(t,'maze-arrow-1');await tap(t,'maze-arrow-2');
    expect(t.takeException(),isNull);
  });
  testWidgets('ring toss timer, word input and sequence display respond; timers dispose',(t)async{
    await mount(t,const VipRingTossGame());
    await tap(t,'ring-toss-start');await t.pump(const Duration(milliseconds:360));await tap(t,'ring-toss-shot');
    expect(find.textContaining('الرميات: 1/10'),findsOneWidget);
    await mount(t,const VipWordBuildGame());
    await tap(t,'word-build-letter-0');await tap(t,'word-build-undo');
    expect(find.text('اختر الحروف'),findsOneWidget);
    await mount(t,const VipSequenceGame());
    await tap(t,'sequence-start');
    for(int i=0;i<5;i++){await t.pump(const Duration(milliseconds:460));}
    expect(find.text('دورك: كرّر التسلسل'),findsOneWidget);
    await tap(t,'sequence-cell-0');
    await t.pumpWidget(const SizedBox());await t.pump(const Duration(seconds:2));
    expect(t.takeException(),isNull);
  });
}
