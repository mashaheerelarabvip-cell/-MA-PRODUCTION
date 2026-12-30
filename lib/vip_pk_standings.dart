import 'vip_pk_games.dart';

/// A single immutable, rules-validated result. Never accepts client points.
class VipPkResult {
  final String session,mode,aUid,bUid,aName,bName,outcome;
  final DateTime startedAt;
  const VipPkResult({required this.session,required this.mode,required this.aUid,required this.bUid,
    required this.aName,required this.bName,required this.outcome,required this.startedAt});
  static String? outcomeFor({required String mode,required String state,required List<String> board,
    required int aScore,required int bScore,required bool timeFinished,required bool aReady,required bool bReady,
    String? aChoice,String? bChoice}){
    if(state!='running')return null;
    switch(mode){
      case 'vote':
        if(aScore+bScore<=0||(!timeFinished&&aScore+bScore<500))return null;
        return VipPkGames.voteResult(aScore,bScore);
      case 'xo':
        final result=VipPkGames.xoResult(board);
        return result=='X'?'a':result=='O'?'b':result=='draw'?'draw':null;
      case 'rps':
        if(!aReady||!bReady)return null;
        return VipPkGames.rpsResult(aChoice,bChoice);
      default:return null;
    }
  }
  bool get valid=>session.isNotEmpty&&aUid.isNotEmpty&&bUid.isNotEmpty&&aUid!=bUid
    &&['vote','xo','rps'].contains(mode)&&['a','b','draw'].contains(outcome);
}

class VipPkStanding {
  final String uid;
  String name;
  int wins=0,draws=0,losses=0,rank=0;
  VipPkStanding(this.uid,this.name);
  int get points=>wins*3+draws;
  int get played=>wins+draws+losses;
  String get medal=>switch(rank){1=>'🥇',2=>'🥈',3=>'🥉',_=>''};
}

class VipPkStandings {
  /// UTC Monday, independent of the device's local timezone or daylight saving.
  static DateTime weekStart(DateTime at){
    final u=at.toUtc();
    return DateTime.utc(u.year,u.month,u.day).subtract(Duration(days:u.weekday-1));
  }
  static List<VipPkStanding> rank(Iterable<VipPkResult> results,DateTime week){
    final start=weekStart(week), end=start.add(const Duration(days:7));
    final players=<String,VipPkStanding>{},sessions=<String>{};
    final sorted=results.where((r)=>r.valid&&!r.startedAt.isBefore(start)&&r.startedAt.isBefore(end)).toList()
      ..sort((a,b){final t=b.startedAt.compareTo(a.startedAt);return t!=0?t:a.session.compareTo(b.session);});
    for(final r in sorted){
      if(!sessions.add(r.session))continue;
      final a=players.putIfAbsent(r.aUid,()=>VipPkStanding(r.aUid,r.aName));
      final b=players.putIfAbsent(r.bUid,()=>VipPkStanding(r.bUid,r.bName));
      if(r.outcome=='draw'){a.draws++;b.draws++;}
      else if(r.outcome=='a'){a.wins++;b.losses++;}
      else{b.wins++;a.losses++;}
    }
    final rows=players.values.toList()..sort((a,b){
      final p=b.points.compareTo(a.points);if(p!=0)return p;
      final w=b.wins.compareTo(a.wins);if(w!=0)return w;
      return a.uid.compareTo(b.uid);
    });
    for(int i=0;i<rows.length;i++){
      rows[i].rank=i>0&&rows[i].points==rows[i-1].points&&rows[i].wins==rows[i-1].wins?rows[i-1].rank:i+1;
    }
    return rows;
  }
}
