import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_pk_standings.dart';

void main(){
  final monday=DateTime.utc(2026,12,28);
  VipPkResult result(String id,String a,String b,String outcome,{DateTime? at,String? aName})=>VipPkResult(
    session:id,mode:'xo',aUid:a,bUid:b,aName:aName??a,bName:b,outcome:outcome,startedAt:at??monday);
  test('UTC weeks across the new year',(){
    expect(VipPkStandings.weekStart(DateTime.utc(2027,1,3,23,59)),monday);
    expect(VipPkStandings.weekStart(DateTime.utc(2027,1,4)),DateTime.utc(2027,1,4));
  });
  test('3/1/0, no duplicate sessions, dates and invalid players excluded',(){
    final games=[result('one','a','b','a'),result('two','a','c','draw'),
      result('three','b','c','a'),result('one','a','b','a'),
      result('old','c','a','a',at:monday.subtract(const Duration(seconds:1))),
      result('future','c','a','a',at:monday.add(const Duration(days:7))),
      result('invalid','a','a','a')];
    final rows=VipPkStandings.rank(games,monday);
    expect(rows.map((r)=>r.uid),['a','b','c']);
    expect(rows.map((r)=>r.points),[4,3,1]);
    expect(rows.map((r)=>r.played),[2,2,2]);
    expect(rows.map((r)=>r.medal),['🥇','🥈','🥉']);
  });
  test('same points and wins share rank, latest name shown',(){
    final rows=VipPkStandings.rank([result('one','a','b','a',aName:'Old'),
      result('two','c','d','a'),result('three','a','b','draw',at:monday.add(const Duration(hours:1)),aName:'New'),
      result('four','c','d','draw')],monday);
    expect(rows.map((r)=>r.rank),[1,1,3,3]);
    expect(rows.first.name,'New');
  });
  test('only actual completed games produce standings outcomes',(){
    String? outcome(String mode,{String state='running',List<String>? board,int a=0,int b=0,bool time=false,
      bool ar=false,bool br=false,String? ac,String? bc})=>VipPkResult.outcomeFor(mode:mode,state:state,
      board:board??List.filled(9,''),aScore:a,bScore:b,timeFinished:time,aReady:ar,bReady:br,aChoice:ac,bChoice:bc);
    expect(outcome('vote',a:1,b:1,time:true),'draw');
    expect(outcome('vote',a:1),isNull);
    expect(outcome('vote',time:true),isNull);
    expect(outcome('vote',a:300,b:200),'a');
    expect(outcome('xo',board:['X','X','X','O','O','','','','']),'a');
    expect(outcome('xo',time:true),isNull);
    expect(outcome('rps',ar:true,br:false,ac:'paper',bc:'rock'),isNull);
    expect(outcome('rps',ar:true,br:true,ac:'paper',bc:'rock'),'a');
    expect(outcome('vote',state:'cancelled',a:2,time:true),isNull);
  });
}
