import 'dart:math';
import 'package:arab_vip/vip_pk_games.dart';
import 'package:arab_vip/vip_solo_logic.dart';
import 'package:arab_vip/vip_solo_games.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('XO opponent wins, blocks, picks legal moves and leaves input untouched', () {
    final random = Random(23);
    expect(VipSoloLogic.xoComputerMove(['O','O','','X','X','','X','',''], random), 2);
    final block = ['X','X','','','O','','','',''];
    expect(VipSoloLogic.xoComputerMove(block, random), 2);
    expect(block[2], '');
    expect(VipSoloLogic.xoComputerMove(List.filled(9, ''), random), 4);
    expect(VipSoloLogic.xoComputerMove(['X','X','X','O','O','','','',''], random), isNull);
    expect(VipSoloLogic.xoComputerMove(['X'], random), isNull);
    for (var i=0; i<100; i++) {
      var board=List.filled(9,'');
      while (VipPkGames.xoResult(board)==null) {
        final free=[for (var j=0;j<9;j++) if(board[j]=='') j];
        board=VipPkGames.xoMove(board,'X',free[random.nextInt(free.length)])!;
        if (VipPkGames.xoResult(board)!=null) break;
        final move=VipSoloLogic.xoComputerMove(board,random)!;
        expect(board[move],'');
        board=VipPkGames.xoMove(board,'O',move)!;
      }
      expect(['X','O','draw'],contains(VipPkGames.xoResult(board)));
    }
  });

  test('RPS computer produces legal outcomes; fish always relocates', () {
    final random=Random(55);
    final choices={for (var i=0;i<100;i++) VipSoloLogic.rpsComputer(random)};
    expect(choices,unorderedEquals(VipSoloLogic.rpsChoices));
    for (final mine in VipSoloLogic.rpsChoices) {
      for (final other in VipSoloLogic.rpsChoices) {
        expect(['a','b','draw'],contains(VipPkGames.rpsResult(mine,other)));
      }
    }
    for(var old=0;old<9;old++) {
      for(var i=0;i<50;i++) {
        final next=VipSoloLogic.nextFish(old,random);
        expect(next,inInclusiveRange(0,8));
        expect(next,isNot(old));
      }
    }
  });

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),
      home:const Scaffold(body:VipSoloGames())));
    await tester.pumpAndSettle();
  }

  testWidgets('solo XO plays immediately, occupied squares disable, reset works', (tester) async {
    await mount(tester);
    await tester.tap(find.byKey(const ValueKey('solo-tab-xo')));
    await tester.pumpAndSettle();
    final first=find.byKey(const ValueKey('solo-xo-cell-0'));
    await tester.ensureVisible(first);
    await tester.tap(first);
    await tester.pump();
    expect(find.text('X'),findsOneWidget);
    expect(find.text('O'),findsOneWidget);
    expect(tester.widget<OutlinedButton>(first).onPressed,isNull);
    final reset=find.byKey(const ValueKey('solo-xo-reset'));
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
    expect(find.text('X'),findsNothing);
    expect(find.text('O'),findsNothing);
    expect(tester.widget<OutlinedButton>(first).onPressed,isNotNull);
  });

  testWidgets('solo RPS shows both choices on first tap', (tester) async {
    await mount(tester);
    await tester.tap(find.byKey(const ValueKey('solo-tab-rps')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('solo-rps-rock')));
    await tester.pump();
    expect(find.byKey(const ValueKey('solo-rps-player')),findsOneWidget);
    expect(find.byKey(const ValueKey('solo-rps-opponent')),findsOneWidget);
    expect(find.text('اختر حركتك لبدء اللعب.'),findsNothing);
  });

  testWidgets('fish starts, catches, expires and restarts, timer stops on exit', (tester) async {
    await mount(tester);
    await tester.tap(find.byKey(const ValueKey('solo-tab-fish')));
    await tester.pumpAndSettle();
    final start=find.byKey(const ValueKey('solo-fish-start'));
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    expect(find.text('🐟'),findsOneWidget);
    await tester.ensureVisible(find.text('🐟'));
    await tester.tap(find.text('🐟'));
    await tester.pump();
    expect(find.text('الصيد: 1'),findsOneWidget);
    expect(find.text('🐟'),findsOneWidget);
    await tester.pump(const Duration(seconds:20));
    expect(find.byKey(const ValueKey('solo-fish-finished')),findsOneWidget);
    expect(find.text('🐟'),findsNothing);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    expect(find.text('الصيد: 0'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds:2));
    expect(tester.takeException(),isNull);
  });
}
