import 'dart:math';

/// Original six-by-six color matching puzzle, with gravity and combo scoring.
class VipMatch {
  static const side=6,total=36,colors=5,target=600;
  final Random rng;
  List<int> board;
  int moves=15,score=0,lastCombo=0;
  bool reshuffled=false;
  VipMatch(this.rng,{List<int>? initial}):board=initial==null?[]:List.of(initial){
    if(initial==null)board=_fresh();
  }
  bool get won=>score>=target;
  bool get ended=>won||moves<=0;
  static bool adjacent(int a,int b)=>a>=0&&a<total&&b>=0&&b<total&&((a~/side-b~/side).abs()+(a%side-b%side).abs())==1;
  static Set<int> matches(List<int> b){
    final hits=<int>{};
    for(int r=0;r<side;r++){for(int c=0;c<side-2;c++){
      final i=r*side+c;if(b[i]==b[i+1]&&b[i]==b[i+2])hits.addAll([i,i+1,i+2]);
    }}
    for(int c=0;c<side;c++){for(int r=0;r<side-2;r++){
      final i=r*side+c;if(b[i]==b[i+side]&&b[i]==b[i+side*2])hits.addAll([i,i+side,i+side*2]);
    }}
    return hits;
  }
  static void _swap(List<int> b,int a,int c){final v=b[a];b[a]=b[c];b[c]=v;}
  static (int,int)? hint(List<int> board){
    final b=List<int>.of(board);
    for(int a=0;a<total;a++){for(final c in [if(a%side!=side-1)a+1,if(a~/side!=side-1)a+side]){
      if(b[a]==b[c])continue;
      _swap(b,a,c);final ok=matches(b).isNotEmpty;_swap(b,a,c);
      if(ok)return (a,c);
    }}
    return null;
  }
  List<int> _fresh(){
    for(int tries=0;tries<100;tries++){
      final b=<int>[];
      for(int i=0;i<total;i++){
        final options=[for(int c=0;c<colors;c++)if(!(i%side>=2&&b[i-1]==c&&b[i-2]==c)&&!(i~/side>=2&&b[i-side]==c&&b[i-side*2]==c))c];
        b.add(options[rng.nextInt(options.length)]);
      }
      if(hint(b)!=null)return b;
    }
    return [0,1,0,2,3,4,2,0,3,4,0,1,3,4,1,0,2,3,4,0,2,1,3,4,1,2,3,4,0,1,2,3,4,0,1,2];
  }
  bool play(int a,int b){
    if(ended||!adjacent(a,b)||board[a]==board[b])return false;
    _swap(board,a,b);var hits=matches(board);
    if(hits.isEmpty){_swap(board,a,b);return false;}
    moves--;lastCombo=0;reshuffled=false;
    while(hits.isNotEmpty&&lastCombo<40){
      lastCombo++;score+=hits.length*10*lastCombo;
      for(int c=0;c<side;c++){
        final kept=[for(int r=side-1;r>=0;r--)if(!hits.contains(r*side+c))board[r*side+c]];
        for(int r=side-1;r>=0;r--){
          final k=side-1-r;board[r*side+c]=k<kept.length?kept[k]:rng.nextInt(colors);
        }
      }
      hits=matches(board);
    }
    if(hits.isNotEmpty||(!ended&&hint(board)==null)){board=_fresh();reshuffled=true;}
    return true;
  }
}

/// Connect the left inlet at cell 0 to the right outlet at cell 24.
/// Bits: north=1, east=2, south=4, west=8.
class VipPipes {
  static const side=5,total=25;
  static const north=1,east=2,south=4,west=8;
  final List<int> masks,solution;
  int moves=0;
  VipPipes({required this.masks,required this.solution});
  static int rotated(int m)=>((m<<1)&15)|((m>>3)&1);
  factory VipPipes.start(Random rng){
    final solved=List.generate(total,(_)=>[3,6,12,9,5,10][rng.nextInt(6)]);
    int i=0,entry=west;
    while(i!=24){
      final chooseRight=i~/side==side-1||(i%side<side-1&&rng.nextBool());
      final exit=chooseRight?east:south;
      solved[i]=entry|exit;i+=chooseRight?1:side;entry=chooseRight?west:north;
    }
    solved[24]=entry|east;
    final scrambled=List<int>.of(solved);
    for(int j=0;j<total;j++)for(int n=rng.nextInt(4);n>0;n--)scrambled[j]=rotated(scrambled[j]);
    final p=VipPipes(masks:scrambled,solution:solved);
    if(p.won){
      // Disconnect the inlet; no route can bypass it.
      while((p.masks[0]&west)!=0)p.masks[0]=rotated(p.masks[0]);
    }
    return p;
  }
  Set<int> get connected{
    if((masks[0]&west)==0)return {};
    final seen=<int>{0},queue=[0];
    while(queue.isNotEmpty){
      final i=queue.removeLast(),m=masks[i];
      void add(int bit,int j,int opposite){if((m&bit)!=0&&(masks[j]&opposite)!=0&&seen.add(j))queue.add(j);}
      if(i>=side)add(north,i-side,south);
      if(i%side<side-1)add(east,i+1,west);
      if(i<total-side)add(south,i+side,north);
      if(i%side>0)add(west,i-1,east);
    }
    return seen;
  }
  bool get won=>connected.contains(24)&&(masks[24]&east)!=0;
  void turn(int i){if(i<0||i>=total||won)return;masks[i]=rotated(masks[i]);moves++;}
}
