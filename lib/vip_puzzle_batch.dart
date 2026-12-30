import 'dart:math';

/// 9×9 Sudoku, a unique puzzle transformed by random digit permutations and
/// legal row/column permutations. Transformations preserve the solution.
class VipSudoku {
  static const _start='530070000600195000098000060800060003400803001700020006060000280000419005000080079';
  static const _answer='534678912672195348198342567859761423426853791713924856961537284287419635345286179';
  final List<int> givens, solution, cells;
  VipSudoku._(this.givens,this.solution,this.cells);
  factory VipSudoku.start(Random rng){
    final digits=[1,2,3,4,5,6,7,8,9]..shuffle(rng);
    List<int> order(){
      final bands=[0,1,2]..shuffle(rng);
      final result=<int>[];
      for(final b in bands){final rows=[0,1,2]..shuffle(rng);result.addAll(rows.map((r)=>b*3+r));}
      return result;
    }
    final rows=order(),cols=order();
    List<int> transform(String s)=>[
      for(final r in rows)for(final c in cols)
        if(s[r*9+c]=='0')0 else digits[int.parse(s[r*9+c])-1]
    ];
    final g=transform(_start),a=transform(_answer);
    return VipSudoku._(g,a,List.of(g));
  }
  bool get won=>List.generate(81,(i)=>i).every((i)=>cells[i]==solution[i]);
  bool wrong(int i)=>cells[i]!=0&&cells[i]!=solution[i];
  int get remaining=>cells.where((v)=>v==0).length;
  bool put(int index,int value){
    if(index<0||index>=81||givens[index]!=0||value<0||value>9||won)return false;
    cells[index]=value;return true;
  }
  void reset(){cells.setAll(0,givens);}
}

/// Classic hidden-grid logic, with safe first reveal, flags and flood fill.
class VipMines {
  static const side=8,total=64,mineCount=10;
  final Random rng;
  Set<int>? mines;
  final opened=<int>{},flags=<int>{};
  int? exploded;
  VipMines(this.rng);
  bool get lost=>exploded!=null;
  bool get won=>opened.length==total-mineCount&&!lost;
  bool get ended=>lost||won;
  Iterable<int> neighbors(int i) sync*{
    final x=i%side,y=i~/side;
    for(int dy=-1;dy<=1;dy++){for(int dx=-1;dx<=1;dx++){
      final nx=x+dx,ny=y+dy;if((dx!=0||dy!=0)&&nx>=0&&nx<side&&ny>=0&&ny<side)yield ny*side+nx;
    }}
  }
  int near(int i)=>neighbors(i).where((j)=>mines?.contains(j)??false).length;
  void flag(int i){
    if(ended||i<0||i>=total||opened.contains(i))return;
    if(flags.remove(i))return;
    if(flags.length<mineCount)flags.add(i);
  }
  void reveal(int i){
    if(ended||i<0||i>=total||flags.contains(i)||opened.contains(i))return;
    if(mines==null){
      final excluded={i,...neighbors(i)};
      final choices=[for(int j=0;j<total;j++)if(!excluded.contains(j))j]..shuffle(rng);
      mines=choices.take(mineCount).toSet();
    }
    if(mines!.contains(i)){exploded=i;return;}
    final queue=[i];
    while(queue.isNotEmpty){
      final j=queue.removeLast();
      if(flags.contains(j)||mines!.contains(j)||!opened.add(j))continue;
      if(near(j)==0)queue.addAll(neighbors(j).where((k)=>!opened.contains(k)));
    }
  }
}

class DominoTile {
  final int a,b;
  const DominoTile(this.a,this.b);
  int get pips=>a+b;
  bool fits(int end)=>a==end||b==end;
  DominoTile reversed()=>DominoTile(b,a);
  @override bool operator==(Object o)=>o is DominoTile&&o.a==a&&o.b==b;
  @override int get hashCode=>Object.hash(a,b);
}
enum DominoSide { left,right }

/// Double-six draw dominoes. Match end values; empty hand wins, or fewest
/// remaining pips when both players pass with an empty stock.
class VipDomino {
  final List<DominoTile> human,bot,stock,chain;
  bool humanTurn=true;
  int passes=0;
  int? result; // 1 human, -1 bot, 0 draw
  VipDomino({required this.human,required this.bot,required this.stock,List<DominoTile>? chain}):chain=chain??[];
  factory VipDomino.start(Random rng){
    final tiles=[for(int i=0;i<=6;i++)for(int j=i;j<=6;j++)DominoTile(i,j)]..shuffle(rng);
    return VipDomino(human:tiles.sublist(0,7),bot:tiles.sublist(7,14),stock:tiles.sublist(14));
  }
  List<DominoTile> get hand=>humanTurn?human:bot;
  int? get left=>chain.isEmpty?null:chain.first.a;
  int? get right=>chain.isEmpty?null:chain.last.b;
  List<DominoSide> sides(DominoTile t){
    if(result!=null||!hand.contains(t))return [];
    if(chain.isEmpty)return [DominoSide.right];
    return [if(t.fits(left!))DominoSide.left,if(t.fits(right!))DominoSide.right];
  }
  bool get canPlay=>hand.any((t)=>sides(t).isNotEmpty);
  bool play(DominoTile t,DominoSide side){
    if(!sides(t).contains(side))return false;
    hand.remove(t);
    if(chain.isEmpty){chain.add(t);}
    else if(side==DominoSide.left){chain.insert(0,t.b==left?t:t.reversed());}
    else{chain.add(t.a==right?t:t.reversed());}
    passes=0;
    if(hand.isEmpty){result=humanTurn?1:-1;}
    else{humanTurn=!humanTurn;}
    return true;
  }
  bool draw(){
    if(result!=null||canPlay||stock.isEmpty)return false;
    hand.add(stock.removeLast());return true;
  }
  int points(List<DominoTile> h)=>h.fold(0,(n,t)=>n+t.pips);
  bool pass(){
    if(result!=null||canPlay||stock.isNotEmpty)return false;
    passes++;
    if(passes==2){result=points(human)<points(bot)?1:points(human)>points(bot)?-1:0;}
    else{humanTurn=!humanTurn;}
    return true;
  }
  String computer(){
    if(result!=null||humanTurn)return '';
    int drawn=0;
    while(!canPlay&&stock.isNotEmpty){draw();drawn++;}
    final options=bot.where((t)=>sides(t).isNotEmpty).toList()..sort((a,b)=>b.pips.compareTo(a.pips));
    if(options.isEmpty){pass();return 'الكمبيوتر مرّر دوره';}
    final t=options.first;
    play(t,sides(t).first);
    return 'الكمبيوتر لعب ${t.a}|${t.b}${drawn>0?" بعد سحب $drawn":""}';
  }
}
