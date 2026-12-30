import 'dart:math';
import 'package:arab_vip/vip_puzzle_batch.dart';
import 'package:arab_vip/vip_sport_batch.dart';
import 'package:arab_vip/vip_batch_four_games.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('sudoku transformed puzzles, fixed clues and full valid solution',(){
    for(int seed=0;seed<12;seed++){
      final s=VipSudoku.start(Random(seed));
      expect(s.cells,hasLength(81));expect(s.remaining,51);
      for(int r=0;r<9;r++){
        expect(s.solution.sublist(r*9,r*9+9).toSet(),{1,2,3,4,5,6,7,8,9});
        expect([for(int c=0;c<9;c++)s.solution[c*9+r]].toSet(),{1,2,3,4,5,6,7,8,9});
      }
      for(int br=0;br<3;br++){for(int bc=0;bc<3;bc++){
        expect([for(int r=0;r<3;r++)for(int c=0;c<3;c++)s.solution[(br*3+r)*9+bc*3+c]].toSet().length,9);
      }}
      for(int i=0;i<81;i++){
        if(s.givens[i]!=0){expect(s.givens[i],s.solution[i]);expect(s.put(i,0),false);}
        else{expect(s.put(i,s.solution[i]),true);}
      }
      expect(s.won,true);s.reset();expect(s.won,false);
    }
  });
  test('mines safe first click, flags, flood fill, win and loss',(){
    final p=VipMines(Random(8));p.flag(63);p.reveal(0);
    expect(p.mines,hasLength(10));
    expect(p.opened,contains(0));expect(p.near(0),0);
    expect(p.opened.contains(63),false);p.flag(63);
    for(int i=0;i<64;i++){if(!p.mines!.contains(i))p.reveal(i);}
    expect(p.won,true);expect(p.lost,false);
    final q=VipMines(Random(8));q.reveal(7);
    q.reveal(q.mines!.first);expect(q.lost,true);
  });
  test('domino set, legal ends, draw and blocked scoring',(){
    final start=VipDomino.start(Random(2));
    expect({...start.human,...start.bot,...start.stock},hasLength(28));
    final g=VipDomino(human:[const DominoTile(1,3)],bot:[const DominoTile(2,5)],
      stock:[],chain:[const DominoTile(3,2)]);
    expect(g.sides(g.human.first),[DominoSide.left]);
    expect(g.play(g.human.first,DominoSide.right),false);
    expect(g.play(g.human.first,DominoSide.left),true);expect(g.left,1);expect(g.result,1);
    final b=VipDomino(human:[const DominoTile(1,1)],bot:[const DominoTile(6,6)],
      stock:[],chain:[const DominoTile(2,3)]);
    expect(b.pass(),true);expect(b.pass(),true);expect(b.result,1);
    for(int k=0;k<100&&start.result==null;k++){
      if(!start.humanTurn){start.computer();continue;}
      if(start.canPlay){final t=start.human.firstWhere((t)=>start.sides(t).isNotEmpty);start.play(t,start.sides(t).first);}
      else if(start.stock.isNotEmpty){start.draw();}
      else{start.pass();}
    }
    expect(start.result,isNotNull);
    expect(start.chain.length<2||List.generate(start.chain.length-1,(i)=>start.chain[i].b==start.chain[i+1].a).every((v)=>v),true);
  });
  test('brick collision, victory, paddle bounds, and lives',(){
    final g=VipBricks();g.move(-100);expect(g.paddle,VipBricks.paddleWidth/2);
    expect(g.launch(),true);expect(g.launch(),false);
    g.bricks..clear()..add(0);g.x=25;g.y=51;g.vx=0;g.vy=-5;
    for(int i=0;i<10;i++){g.step();}
    expect(g.won,true);expect(g.score,10);expect(g.active,false);
    final miss=VipBricks();miss.launch();miss.y=330;miss.vy=4;miss.step();
    expect(miss.lives,2);expect(miss.active,false);expect(miss.launch(),true);
  });
  test('bowling perfect score, spare bonuses, gutters and valid hits',(){
    final perfect=VipBowling();
    for(int i=0;i<12;i++){expect(perfect.roll(10),true);}
    expect(perfect.ended,true);expect(perfect.score,300);expect(perfect.roll(1),false);
    final spare=VipBowling();
    for(int i=0;i<21;i++){expect(spare.roll(5),true);}
    expect(spare.score,150);expect(spare.ended,true);
    final gutter=VipBowling();for(int i=0;i<20;i++){gutter.roll(0);}
    expect(gutter.ended,true);expect(gutter.score,0);
    final partial=VipBowling();expect(partial.roll(8),true);expect(partial.roll(3),false);
    final pins={for(int i=0;i<10;i++)i};
    expect(VipBowling.hits(pins,.15,.82),hasLength(10));
    expect(VipBowling.hits(pins,1,.82),isEmpty);
    expect(VipBowling.hits({8,9},-.80,.8),isEmpty);
  });
  Future<void> mount(WidgetTester tester,Widget game) async{
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),home:Scaffold(
      body:Center(child:SizedBox(width:318,child:SingleChildScrollView(child:game))))));
    await tester.pumpAndSettle();
  }
  Future<void> tap(WidgetTester tester,String key) async{
    final f=find.byKey(ValueKey(key));await tester.ensureVisible(f);await tester.tap(f);await tester.pumpAndSettle();
  }
  testWidgets('sudoku entry and mine flag controls work',(tester) async{
    await mount(tester,const VipSudokuGame());
    final n=find.byKey(const ValueKey('sudoku-number-1'));
    for(int i=0;i<81;i++){
      await tap(tester,'sudoku-cell-$i');
      if(tester.widget<OutlinedButton>(n).onPressed!=null)break;
    }
    expect(tester.widget<OutlinedButton>(n).onPressed,isNotNull);
    await tap(tester,'sudoku-number-1');
    await mount(tester,const VipMinesGame());
    await tap(tester,'mines-cell-0');
    await tap(tester,'mines-flag-mode');await tap(tester,'mines-cell-63');
    expect(tester.takeException(),isNull);
  });
  testWidgets('domino plays and the two arcade timers dispose cleanly',(tester) async{
    await mount(tester,const VipDominoGame());await tap(tester,'domino-tile-0');await tap(tester,'domino-right');
    expect(find.byKey(const ValueKey('domino-tile-6')),findsNothing);
    await mount(tester,const VipBricksGame());
    final b=find.byKey(const ValueKey('bricks-action'));await tester.ensureVisible(b);
    await tester.tap(b);await tester.pump(const Duration(milliseconds:76));
    await tester.pumpWidget(const SizedBox());await tester.pump();
    await mount(tester,const VipBowlingGame());
    final a=find.byKey(const ValueKey('bowling-action'));await tester.ensureVisible(a);
    await tester.tap(a);await tester.pump(const Duration(milliseconds:600));
    await tester.tap(a);await tester.pump();
    expect(find.textContaining('آخر رمية:'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());await tester.pump();
    expect(tester.takeException(),isNull);
  });
}
