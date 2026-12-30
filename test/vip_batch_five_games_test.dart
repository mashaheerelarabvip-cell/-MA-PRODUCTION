import 'dart:math';
import 'package:arab_vip/vip_batch_five_cards.dart';
import 'package:arab_vip/vip_batch_five_puzzles.dart';
import 'package:arab_vip/vip_hockey.dart';
import 'package:arab_vip/vip_batch_five_games.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('solitaire complete deck, tableau, stock recycle and matching rules',(){
    final g=VipSolitaire.start(Random(17));
    expect(g.columns.map((c)=>c.length),[1,2,3,4,5,6,7]);
    expect({for(final c in g.columns.expand((c)=>c))c.id,for(final c in g.stock)c.id},hasLength(52));
    expect(g.columns.every((c)=>c.last.up&&c.take(c.length-1).every((v)=>!v.up)),true);
    g.draw();final first=g.waste.last.id;
    for(int i=1;i<24;i++)g.draw();
    expect(g.stock,isEmpty);expect(g.waste,hasLength(24));
    g.draw();expect(g.waste,isEmpty);expect(g.stock,hasLength(24));g.draw();
    expect(g.waste.last.id,first);
    final k=SoloCard(0,13,up:true),q=SoloCard(1,12,up:true),a=SoloCard(2,1,up:true);
    final x=VipSolitaire(columns:[ [a,k,q],[],[],[],[],[],[] ],stock:[]);
    a.up=false;
    expect(x.toColumn(0,2,1),false);
    expect(x.toColumn(0,1,1),true);expect(x.columns[0].last.up,true);
    expect(x.toFoundation(0,0,2),true);expect(x.completed,1);
    expect(x.toFoundation(1,0,0),false);
  });
  test('word grid has each Arabic word; selecting either direction wins',(){
    for(int seed=0;seed<15;seed++){
      final g=VipWords.start(Random(seed));
      expect(g.board,hasLength(64));
      expect(g.paths,hasLength(VipWords.vocabulary.length));
      expect(g.choose(-1,2),false);
      for(final p in g.paths){
        expect(p.cells.map((i)=>g.board[i]).join(),p.word);
        expect(g.choose(p.cells.last,p.cells.first),true);
        expect(g.marked.containsAll(p.cells),true);
      }
      expect(g.won,true);
    }
  });
  test('color matching has a playable board, invalid swaps cost no move, combos score',(){
    for(int seed=0;seed<20;seed++){
      final g=VipMatch(Random(seed));
      expect(VipMatch.matches(g.board),isEmpty);
      final before=List<int>.of(g.board);
      expect(g.play(0,35),false);expect(g.board,before);expect(g.moves,15);
      final m=VipMatch.hint(g.board)!;
      expect(g.play(m.$1,m.$2),true);expect(g.moves,14);
      expect(g.score,greaterThanOrEqualTo(30));expect(g.lastCombo,greaterThan(0));
      expect(VipMatch.matches(g.board),isEmpty);
    }
  });
  test('pipe rotations preserve connections, scramble unsolved, intended route solves',(){
    expect(VipPipes.rotated(3),6);
    for(int seed=0;seed<30;seed++){
      final g=VipPipes.start(Random(seed));expect(g.won,false);
      final before=g.masks[5];g.turn(5);expect(g.masks[5],VipPipes.rotated(before));expect(g.moves,1);
      g.masks.setAll(0,g.solution);expect(g.won,true);expect(g.connected,contains(24));
    }
  });
  test('hockey goals count, bounds hold and match ends at five',(){
    final g=VipHockey();g.aim(-500,0);g.step();
    expect(g.targetX,VipHockey.malletRadius);expect(g.targetY,greaterThan(175));
    g.x=150;g.y=349;g.vx=0;g.vy=8;g.step();expect(g.computer,1);
    for(int n=0;n<5;n++){
      g.x=150;g.y=1;g.vx=0;g.vy=-8;g.step();
    }
    expect(g.player,5);expect(g.ended,true);expect(g.won,true);
    g.step();expect(g.player,5);
  });
  Future<void> mount(WidgetTester tester,Widget widget) async{
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),home:Scaffold(
      body:Center(child:SizedBox(width:318,child:SingleChildScrollView(child:widget))))));
    await tester.pumpAndSettle();
  }
  Future<void> tap(WidgetTester tester,String key) async{
    final f=find.byKey(ValueKey(key));await tester.ensureVisible(f);await tester.tap(f);await tester.pumpAndSettle();
  }
  testWidgets('solitaire draws, word selection, colors hint and pipes turn',(tester) async{
    await mount(tester,const VipSolitaireGame());
    await tap(tester,'solitaire-draw');expect(find.textContaining('الحركات: 1'),findsOneWidget);
    await tap(tester,'solitaire-waste');
    await mount(tester,const VipWordsGame());await tap(tester,'word-cell-0');
    expect(find.text('اختر آخر حرف من الكلمة.'),findsOneWidget);
    await tap(tester,'word-cell-1');
    await mount(tester,const VipMatchGame());await tap(tester,'match-hint');
    expect(find.text('بدّل القطعتين المحدّدتين.'),findsOneWidget);
    await mount(tester,const VipPipesGame());await tap(tester,'pipe-cell-0');
    expect(find.textContaining('الحركات: 1').evaluate().isNotEmpty||find.text('🏆 وصل الماء!').evaluate().isNotEmpty,true);
    expect(tester.takeException(),isNull);
  });
  testWidgets('hockey starts, pauses and cancels timer on navigation',(tester) async{
    await mount(tester,const VipHockeyGame());
    final b=find.byKey(const ValueKey('hockey-start'));await tester.ensureVisible(b);
    await tester.tap(b);await tester.pump(const Duration(milliseconds:72));
    expect(find.text('إيقاف مؤقت'),findsOneWidget);
    await tester.tap(b);await tester.pump();
    expect(find.text('ابدأ اللعب'),findsOneWidget);
    await tester.tap(b);await tester.pump(const Duration(milliseconds:72));
    await tester.pumpWidget(const SizedBox());await tester.pump();
    expect(tester.takeException(),isNull);
  });
}
