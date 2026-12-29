/// Pure game logic. The database separately enforces legal moves and scores.
class VipPkGames {
  static const lines=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
  static String? xoResult(List<String> board){
    if(board.length!=9)return null;
    for(final l in lines){
      final v=board[l[0]];
      if((v=='X'||v=='O')&&v==board[l[1]]&&v==board[l[2]])return v;
    }
    return board.every((v)=>v=='X'||v=='O')?'draw':null;
  }
  static List<String>? xoMove(List<String> board,String turn,int index){
    if(board.length!=9||index<0||index>8||!['X','O'].contains(turn)||
       board[index]!=''||xoResult(board)!=null)return null;
    return List<String>.of(board)..[index]=turn;
  }
  static String? rpsResult(String? a,String? b){
    if(!['rock','paper','scissors'].contains(a)||!['rock','paper','scissors'].contains(b))return null;
    if(a==b)return 'draw';
    return (a=='rock'&&b=='scissors'||a=='paper'&&b=='rock'||a=='scissors'&&b=='paper')?'a':'b';
  }
  static String voteResult(int a,int b)=>a==b?'draw':a>b?'a':'b';
  static int secondsLeft(DateTime? base,int duration,DateTime now){
    if(base==null)return 0;
    final ms=base.add(Duration(seconds:duration)).difference(now).inMilliseconds;
    return ms<=0?0:((ms+999)~/1000).clamp(0,duration).toInt();
  }
}
