import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_pk_games.dart';

void main(){
  test('XO wins, ties, and illegal moves',(){
    expect(VipPkGames.xoResult(['X','X','X','O','O','','','','']),'X');
    expect(VipPkGames.xoResult(['X','O','X','O','O','X','X','X','O']),'draw');
    expect(VipPkGames.xoResult(['X','','','','O','','','','']),isNull);
    final b=List.filled(9,'');
    final move=VipPkGames.xoMove(b,'X',4);
    expect(move![4],'X');expect(b[4],'');
    expect(VipPkGames.xoMove(move,'O',4),isNull);
    expect(VipPkGames.xoMove(['X','X','X','O','O','','','',''],'O',5),isNull);
  });
  test('rock paper scissors, votes and countdown',(){
    expect(VipPkGames.rpsResult('rock','scissors'),'a');
    expect(VipPkGames.rpsResult('rock','paper'),'b');
    expect(VipPkGames.rpsResult('paper','paper'),'draw');
    expect(VipPkGames.rpsResult('paper',null),isNull);
    expect(VipPkGames.voteResult(2,3),'b');expect(VipPkGames.voteResult(0,0),'draw');
    final t=DateTime.utc(2026,1,1);
    expect(VipPkGames.secondsLeft(t,60,t.add(const Duration(milliseconds:59001))),1);
    expect(VipPkGames.secondsLeft(t,60,t.add(const Duration(seconds:61))),0);
  });
}
