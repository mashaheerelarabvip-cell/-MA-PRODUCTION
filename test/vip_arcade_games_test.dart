import 'dart:math';
import 'package:arab_vip/vip_arcade_logic.dart';
import 'package:arab_vip/vip_arcade_games.dart';
import 'package:arab_vip/vip_solo_games.dart';
import 'package:flutter/material.dart';
import 'package:arab_vip/vip_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('memory deck contains exactly six pairs and rejects the same card', () {
    final deck=ArcadeMemory.deck(Random(4));
    expect(deck.length,12);
    for (var i=0; i<6; i++) {
      final pair=[for(var j=0;j<12;j++) if(deck[j]==i) j];
      expect(pair.length,2);
      expect(ArcadeMemory.match(deck,pair[0],pair[1]),isTrue);
      expect(ArcadeMemory.match(deck,pair[0],pair[0]),isFalse);
    }
  });

  test('sliding puzzle is solvable, legal and immutable', () {
    final random=Random(82);
    for (var j=0;j<100;j++) {
      final tiles=ArcadePuzzle.shuffle(random);
      expect(tiles,unorderedEquals(ArcadePuzzle.goal));
      expect(ArcadePuzzle.solved(tiles),isFalse);
      final numbers=tiles.where((x)=>x!=0).toList();
      var inversions=0;
      for(var i=0;i<numbers.length;i++) {
        for(var k=i+1;k<numbers.length;k++) {
          if(numbers[i]>numbers[k]) inversions++;
        }
      }
      expect(inversions.isEven,isTrue);
    }
    final old=[1,2,3,4,5,6,7,0,8];
    expect(ArcadePuzzle.move(old,0),isNull);
    expect(ArcadePuzzle.solved(ArcadePuzzle.move(old,8)!),isTrue);
    expect(old[7],0);
  });

  test('snake grows on food, refuses reversal and detects collision', () {
    const start=ArcadeSnake(body:[54,53,52],food:55,direction:ArcadeDirection.right);
    final grown=start.step(ArcadeDirection.left,Random(2));
    expect(grown.body.first,55);
    expect(grown.body.length,4);
    expect(grown.score,1);
    expect(grown.body.contains(grown.food),isFalse);
    const wall=ArcadeSnake(body:[59,58,57],food:10,direction:ArcadeDirection.right);
    expect(wall.step(ArcadeDirection.right,Random(2)).ended,isTrue);
    const self=ArcadeSnake(body:[54,55,45,44,34],food:0,direction:ArcadeDirection.left);
    expect(self.step(ArcadeDirection.up,Random(2)).ended,isTrue);
  });

  test('race advances, restricts lanes, detects collision and has a finish', () {
    final random=Random(2);
    expect(const ArcadeRace(lane:0).steer(-1).lane,0);
    expect(const ArcadeRace(lane:2).steer(1).lane,2);
    expect(const ArcadeRace(lane:1,obstacles:[16]).step(random).crashed,isTrue);
    expect(const ArcadeRace(lane:0,obstacles:[19]).steer(1).crashed,isTrue);
    expect(const ArcadeRace(ticks:27).step(random).ended,isTrue);
  });

  test('sports scores require correct timing or a missed goalkeeper', () {
    expect(ArcadeSports.basketHit(.51,.5),isTrue);
    expect(ArcadeSports.basketHit(.1,.5),isFalse);
    expect(ArcadeSports.basketHit(-1,.5),isFalse);
    expect(ArcadeSports.penaltyGoal(0,2),isTrue);
    expect(ArcadeSports.penaltyGoal(1,1),isFalse);
    expect(ArcadeSports.penaltyGoal(4,1),isFalse);
  });

  test('adventure can be won; walls, jump, and collected treasures work', () {
    var game=const ArcadeAdventure();
    game=game.move(ArcadeDirection.up);
    expect(game.position,15);
    expect(game.move(ArcadeDirection.right).position,15);
    game=game.move(ArcadeDirection.up);
    expect(game.collected,contains(10));
    game=game.move(ArcadeDirection.right,jump:true);
    expect(game.position,12);
    game=game.move(ArcadeDirection.right,jump:true);
    expect(game.position,14);
    game=game.move(ArcadeDirection.down);
    expect(game.collected.length,3);
    game=game.move(ArcadeDirection.up).move(ArcadeDirection.up).move(ArcadeDirection.up);
    expect(game.won,isTrue);
    expect(game.ended,isTrue);
  });

  Future<void> mount(WidgetTester tester, Widget widget) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),
      home:Scaffold(body:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(20),child:widget)))));
    await tester.pumpAndSettle();
  }

  testWidgets('all thirty-five library cards open a real game and return', (tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),scrollBehavior:const VipScrollBehavior(),home:const Scaffold(body:VipSoloGames())));
    for(final id in ['xo','rps','fish','memory','puzzle','snake','race','basket','penalty','adventure','chess','table','pool','draughts','four','domino','sudoku','mines','bricks','bowling','solitaire','hockey','words','match','pipes','paddle','space','blocks','bike','brain','mini-golf','light-maze','ring-toss','word-build','sequence']) {
      final tile=find.byKey(ValueKey('solo-tab-$id'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('solo-library')),findsOneWidget);
      final back=find.byKey(const ValueKey('solo-library'));
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('🎮 مكتبة الألعاب الفردية'),findsOneWidget);
      expect(tester.takeException(),isNull);
    }
  });

  testWidgets('memory flips cards, puzzle accepts only adjacent move', (tester) async {
    await mount(tester,const ArcadeMemoryGame());
    await tester.tap(find.byKey(const ValueKey('memory-cell-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('memory-cell-1')));
    await tester.pump(const Duration(milliseconds:800));
    expect(find.textContaining('المحاولات: 1'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home:const Scaffold(body:ArcadePuzzleGame())));
    await tester.pump();
    final tiles=[for(var i=0;i<9;i++) find.descendant(of:find.byKey(ValueKey('puzzle-cell-$i')),matching:find.byType(Text)).evaluate().single.widget as Text];
    final blank=tiles.indexWhere((t)=>t.data=='');
    final neighbor=[for(var i=0;i<9;i++) if(ArcadePuzzle.adjacent(i,blank)) i].first;
    await tester.tap(find.byKey(ValueKey('puzzle-cell-$neighbor')));
    await tester.pump();
    expect(find.text('الحركات: 1'),findsOneWidget);
  });

  testWidgets('snake begins and timer is disposed; race starts and steers', (tester) async {
    await mount(tester,const ArcadeSnakeGame());
    await tester.ensureVisible(find.byKey(const ValueKey('snake-start')));
    await tester.tap(find.byKey(const ValueKey('snake-start')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('arcade-dir-up')));
    await tester.pump(const Duration(milliseconds:420));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home:const Scaffold(body:ArcadeRaceGame())));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('race-start')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('race-left')));
    await tester.pump(const Duration(milliseconds:600));
    expect(find.text('الطريق: 1/28'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds:1));
    expect(tester.takeException(),isNull);
  });

  testWidgets('basket and penalty count shots, adventure moves', (tester) async {
    await mount(tester,const ArcadeBasketGame());
    await tester.tap(find.byKey(const ValueKey('basket-start')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('basket-shoot')));
    await tester.pump();
    expect(find.textContaining('الرميات: 1/10'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home:const Scaffold(body:ArcadePenaltyGame())));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('penalty-shot-0')));
    await tester.pump();
    expect(find.textContaining('التسديدات: 1/5'),findsOneWidget);
    await tester.pumpWidget(MaterialApp(home:const Scaffold(body:ArcadeAdventureGame())));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('arcade-dir-up')));
    await tester.pump();
    expect(find.textContaining('الحركات: 1/40'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}


