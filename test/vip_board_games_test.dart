import 'dart:math';
import 'package:arab_vip/vip_chess.dart';
import 'package:arab_vip/vip_board_logic.dart';
import 'package:arab_vip/vip_pool.dart';
import 'package:arab_vip/vip_board_games.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('chess legal moves, checkmate, castle, promotion and en passant',(){
    var p=VipChess.start();
    expect(p.legal(),hasLength(20));
    expect(p.play(const ChessMove(52,28)),isNull);
    for(final m in const [ChessMove(53,45),ChessMove(12,28),ChessMove(54,38),ChessMove(3,39)]){p=p.play(m)!;}
    expect(p.result,'black');
    final b=List.filled(64,'');b[60]='K';b[63]='R';b[4]='k';
    final castle=VipChess(board:b,castle:1).play(const ChessMove(60,62))!;
    expect(castle.board[62],'K');expect(castle.board[61],'R');
    final promo=List.filled(64,'');promo[60]='K';promo[4]='k';promo[8]='P';
    expect(VipChess(board:promo).play(const ChessMove(8,0,'q'))!.board[0],'Q');
    p=VipChess.start();
    for(final m in const [ChessMove(52,36),ChessMove(8,16),ChessMove(36,28),ChessMove(11,27)]){p=p.play(m)!;}
    p=p.play(const ChessMove(28,19))!;
    expect(p.board[27],'');expect(p.board[19],'P');
    expect(p.legal(),contains(p.computer(Random(3))));
  });
  test('table dice, captures, forced bar, bearing off and legal AI',(){
    final start=VipTable.start();
    expect(start.points.where((v)=>v>0).reduce((a,b)=>a+b),15);
    expect(start.roll(4,4).dice,[4,4,4,4]);
    final p=List.filled(24,0);p[10]=1;p[8]=-1;
    final capture=VipTable(points:p,dice:[2]).play(const TableMove(10,8,2))!;
    expect(capture.blackBar,1);expect(capture.points[8],1);
    final blocked=List.filled(24,0);blocked[23]=-2;blocked[20]=2;
    final bar=VipTable(points:blocked,dice:[1,2],whiteBar:1);
    expect(bar.legal().every((m)=>m.from==-1&&m.die==2),isTrue);
    final home=List.filled(24,0);home[0]=1;
    expect(VipTable(points:home,dice:[1],whiteOff:14).play(const TableMove(0,-2,1))!.result,'white');
    final turn=start.roll(2,5);expect(turn.legal(),contains(turn.computer(Random(7))));
  });
  test('four detects wins, blocks threat and rejects full columns',(){
    var p=VipFour.start();
    for(final c in [0,0,1,1,2,2,3]){p=p.drop(c)!;}
    expect(p.result,1);expect(p.drop(4),isNull);
    p=VipFour.start();
    for(final c in [0,6,1,6,2]){p=p.drop(c)!;}
    expect(p.computer(Random(5)),3);
    p=VipFour.start();for(int i=0;i<6;i++){p=p.drop(0)!;}
    expect(p.drop(0),isNull);
  });
  test('draughts mandatory capture and chained jump',(){
    final b=List.filled(64,0);b[42]=1;b[35]=-1;b[19]=-1;
    var p=VipDraughts(board:b);
    expect(p.legal(),[const DraughtMove(42,28,35)]);
    p=p.play(const DraughtMove(42,28,35))!;
    expect(p.chain,28);expect(p.turn,1);
    p=p.play(const DraughtMove(28,10,19))!;
    expect(p.result,1);
    final start=VipDraughts.start();expect(start.legal(),contains(start.computer(Random(2))));
  });
  test('pool pocket, shot lock, scratch respot and finite motion',(){
    final p=VipPool([PoolBall(0,150,65),PoolBall(1,150,22)]);
    expect(p.shoot(150,0,1),isTrue);
    expect(p.shoot(100,10,.5),isFalse);
    for(int i=0;i<480;i++){p.step();}
    expect(p.potted,1);expect(p.won,isTrue);expect(p.shots,1);
    final q=VipPool([PoolBall(0,150,24),PoolBall(1,240,80)]);
    expect(q.shoot(150,0,.8),isTrue);
    for(int i=0;i<480;i++){q.step();}
    expect(q.scratches,1);expect(q.cue,isNotNull);
    expect(q.balls.every((b)=>b.x.isFinite&&b.y.isFinite),isTrue);
  });
  Future<void> mount(WidgetTester tester,Widget game) async{
    await tester.pumpWidget(MaterialApp(theme:ThemeData.dark(),home:Scaffold(
      body:Center(child:SizedBox(width:310,child:SingleChildScrollView(child:game))))));
    await tester.pumpAndSettle();
  }
  testWidgets('chess and draughts accept move and reset',(tester) async{
    await mount(tester,const VipChessGame());
    Future<void> tap(String key) async{
      final f=find.byKey(ValueKey(key));await tester.ensureVisible(f);await tester.tap(f);await tester.pumpAndSettle();
    }
    await tap('chess-52');await tap('chess-36');
    expect(tester.takeException(),isNull);
    await mount(tester,const VipDraughtsGame());
    await tap('draughts-40');await tap('draughts-33');
    expect(tester.takeException(),isNull);
  });
  testWidgets('table rolls and four responds, pool starts and cancels timer',(tester) async{
    await mount(tester,const VipTableGame());
    await tester.tap(find.byKey(const ValueKey('table-roll')));await tester.pumpAndSettle();
    expect(find.textContaining('النرد:'),findsWidgets);
    await mount(tester,const VipFourGame());
    await tester.tap(find.byKey(const ValueKey('four-3')));await tester.pumpAndSettle();
    await mount(tester,const VipPoolGame());
    final shoot=find.byKey(const ValueKey('pool-shoot'));await tester.ensureVisible(shoot);
    await tester.tap(shoot);await tester.pump(const Duration(milliseconds:60));
    expect(find.textContaining('الضربات 1'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());await tester.pump();
    expect(tester.takeException(),isNull);
  });
}
