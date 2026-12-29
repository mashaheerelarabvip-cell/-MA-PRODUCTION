import 'dart:math';

class TableMove {
  final int from,to,die; // -1 bar, -2 borne off
  const TableMove(this.from,this.to,this.die);
  @override bool operator ==(Object o)=>o is TableMove&&from==o.from&&to==o.to&&die==o.die;
  @override int get hashCode=>Object.hash(from,to,die);
}

/// Backgammon, one point per game; no wager/doubling cube.
class VipTable {
  final List<int> points,dice;
  final bool white;
  final int whiteBar,blackBar,whiteOff,blackOff;
  const VipTable({required this.points,this.dice=const [],this.white=true,
    this.whiteBar=0,this.blackBar=0,this.whiteOff=0,this.blackOff=0});
  factory VipTable.start(){
    final p=List.filled(24,0);
    p[23]=2;p[12]=5;p[7]=3;p[5]=5;
    p[0]=-2;p[11]=-5;p[16]=-3;p[18]=-5;
    return VipTable(points:p);
  }
  int get bar=>white?whiteBar:blackBar;
  int get sign=>white?1:-1;
  String? get result=>whiteOff==15?'white':blackOff==15?'black':null;
  bool owns(int p)=>p>=0&&p<24&&points[p]*sign>0;
  bool home(int i)=>white?i<=5:i>=18;
  bool get allHome=>bar==0&&List.generate(24,(i)=>i).every((i)=>!owns(i)||home(i));
  VipTable roll(int a,int b){
    if(dice.isNotEmpty||result!=null||a<1||a>6||b<1||b>6)return this;
    return VipTable(points:points,dice:a==b?List.filled(4,a):[a,b],white:white,
      whiteBar:whiteBar,blackBar:blackBar,whiteOff:whiteOff,blackOff:blackOff);
  }
  VipTable nextTurn()=>VipTable(points:points,white:!white,whiteBar:whiteBar,blackBar:blackBar,whiteOff:whiteOff,blackOff:blackOff);
  List<TableMove> _raw(){
    final moves=<TableMove>[];
    if(result!=null)return moves;
    for(final die in dice.toSet()){
      if(bar>0){final dest=white?24-die:die-1;if(points[dest]*sign>=-1)moves.add(TableMove(-1,dest,die));continue;}
      for(int i=0;i<24;i++){
        if(!owns(i))continue;
        final to=i+(white?-die:die);
        if(to>=0&&to<24){if(points[to]*sign>=-1)moves.add(TableMove(i,to,die));}
        else if(allHome){
          final distance=white?i+1:24-i;
          final farther=List.generate(24,(j)=>j).any((j)=>owns(j)&&(white?j>i:j<i));
          if(die==distance||(die>distance&&!farther))moves.add(TableMove(i,-2,die));
        }
      }
    }
    return moves;
  }
  VipTable _apply(TableMove m){
    final p=List<int>.of(points),remaining=List<int>.of(dice)..remove(m.die);
    int wb=whiteBar,bb=blackBar,wo=whiteOff,bo=blackOff;
    if(m.from==-1){if(white){wb--;}else{bb--;}}
    else{p[m.from]-=sign;}
    if(m.to==-2){if(white){wo++;}else{bo++;}}
    else{
      if(p[m.to]*sign==-1){p[m.to]=0;if(white){bb++;}else{wb++;}}
      p[m.to]+=sign;
    }
    return VipTable(points:p,dice:remaining,white:white,whiteBar:wb,blackBar:bb,whiteOff:wo,blackOff:bo);
  }
  int _maxPlayable(Map<String,int> memo){
    if(dice.isEmpty||result!=null)return 0;
    final k='${points.join(",")}|$whiteBar|$blackBar|$whiteOff|$blackOff|${dice.join(",")}';
    final cached=memo[k];if(cached!=null)return cached;
    int best=0;
    for(final m in _raw()){
      final n=1+_apply(m)._maxPlayable(memo);if(n>best)best=n;
      if(best==dice.length)break;
    }
    memo[k]=best;
    return best;
  }
  /// Require using as many dice as possible; if only one of two may be used,
  /// require the larger die when it is legally playable.
  List<TableMove> legal(){
    final raw=_raw();if(raw.isEmpty)return [];
    final memo=<String,int>{},scores=<TableMove,int>{};
    int best=0;
    for(final m in raw){final v=1+_apply(m)._maxPlayable(memo);scores[m]=v;if(v>best)best=v;}
    var out=raw.where((m)=>scores[m]==best).toList();
    if(best==1&&dice.toSet().length>1){final high=out.map((m)=>m.die).reduce(max);out=out.where((m)=>m.die==high).toList();}
    return out;
  }
  VipTable? play(TableMove m)=>legal().contains(m)?_apply(m):null;
  TableMove? computer(Random random){
    final moves=legal()..shuffle(random);if(moves.isEmpty)return null;
    int rating(TableMove m)=>m.to==-2?20:m.from==-1?12:
      (points[m.to]*sign==-1?10:0)+(points[m.to]*sign>0?3:0)+m.die;
    moves.sort((a,b)=>rating(b).compareTo(rating(a)));return moves.first;
  }
}

class VipFour {
  static const rows=6,cols=7;
  final List<int> board;
  final int turn;
  const VipFour({required this.board,this.turn=1});
  factory VipFour.start()=>VipFour(board:List.filled(42,0));
  int? get result{
    for(int r=0;r<rows;r++){for(int c=0;c<cols;c++){
      final v=board[r*cols+c];if(v==0)continue;
      for(final d in const [(1,0),(0,1),(1,1),(1,-1)]){
        final er=r+d.$1*3,ec=c+d.$2*3;
        if(er<0||er>=rows||ec<0||ec>=cols)continue;
        if([1,2,3].every((n)=>board[(r+d.$1*n)*cols+c+d.$2*n]==v))return v;
      }
    }}
    return board.every((v)=>v!=0)?0:null;
  }
  List<int> get columns=>[for(int c=0;c<cols;c++)if(board[c]==0)c];
  VipFour? drop(int col,{int? color}){
    if(col<0||col>=cols||result!=null)return null;
    for(int r=rows-1;r>=0;r--){final i=r*cols+col;if(board[i]==0){
      final b=List<int>.of(board);b[i]=color??turn;return VipFour(board:b,turn:-(color??turn));
    }}
    return null;
  }
  int? computer(Random random){
    if(result!=null)return null;
    final opts=columns..shuffle(random);
    for(final side in [turn,-turn]){for(final c in opts){if(drop(c,color:side)?.result==side)return c;}}
    if(opts.contains(3))return 3;
    return opts.isEmpty?null:opts.first;
  }
}

class DraughtMove {
  final int from,to;
  final int? captured;
  const DraughtMove(this.from,this.to,[this.captured]);
  @override bool operator ==(Object o)=>o is DraughtMove&&from==o.from&&to==o.to&&captured==o.captured;
  @override int get hashCode=>Object.hash(from,to,captured);
}

/// English draughts: forced captures, multi-jumps, forward-moving men,
/// short-range kings. Promotion ends the current turn.
class VipDraughts {
  final List<int> board;
  final int turn,quiet;
  final int? chain;
  const VipDraughts({required this.board,this.turn=1,this.chain,this.quiet=0});
  factory VipDraughts.start(){
    final b=List.filled(64,0);
    for(int r=0;r<8;r++){for(int c=0;c<8;c++){
      if((r+c).isOdd)b[r*8+c]=r<3?-1:r>4?1:0;
    }}
    return VipDraughts(board:b);
  }
  bool _inside(int x,int y)=>x>=0&&x<8&&y>=0&&y<8;
  List<DraughtMove> _from(int i,{required bool captures}){
    if(i<0||i>=64||board[i]*turn<=0)return [];
    final v=board[i],x=i%8,y=i~/8,out=<DraughtMove>[];
    for(final dy in v.abs()==2?[-1,1]:[turn==1?-1:1]){
      for(final dx in [-1,1]){
        final nx=x+dx,ny=y+dy;if(!_inside(nx,ny))continue;
        final adj=ny*8+nx;
        if(!captures&&board[adj]==0)out.add(DraughtMove(i,adj));
        if(captures&&board[adj]*turn<0&&_inside(x+dx*2,y+dy*2)&&board[(y+dy*2)*8+x+dx*2]==0)out.add(DraughtMove(i,(y+dy*2)*8+x+dx*2,adj));
      }
    }
    return out;
  }
  List<DraughtMove> legal(){
    if(chain!=null)return _from(chain!,captures:true);
    final caps=[for(int i=0;i<64;i++)..._from(i,captures:true)];
    return caps.isNotEmpty?caps:[for(int i=0;i<64;i++)..._from(i,captures:false)];
  }
  int? get result=>legal().isEmpty?-turn:quiet>=80?0:null;
  VipDraughts? play(DraughtMove m){
    if(result!=null||!legal().contains(m))return null;
    final b=List<int>.of(board),v=b[m.from];
    b[m.from]=0;b[m.to]=v;if(m.captured!=null)b[m.captured!]=0;
    final promote=v.abs()==1&&(turn==1?m.to~/8==0:m.to~/8==7);
    if(promote)b[m.to]=turn*2;
    final n=VipDraughts(board:b,turn:turn,quiet:m.captured!=null||promote?0:quiet+1);
    if(m.captured!=null&&!promote&&n._from(m.to,captures:true).isNotEmpty){
      return VipDraughts(board:b,turn:turn,chain:m.to,quiet:0);
    }
    return VipDraughts(board:b,turn:-turn,quiet:n.quiet);
  }
  DraughtMove? computer(Random random){
    if(result!=null)return null;
    final opts=legal()..shuffle(random);if(opts.isEmpty)return null;
    int rating(DraughtMove m)=>(m.captured!=null?10:0)+(board[m.from].abs()==1&&(turn==1?m.to~/8==0:m.to~/8==7)?5:0);
    opts.sort((a,b)=>rating(b).compareTo(rating(a)));return opts.first;
  }
}
