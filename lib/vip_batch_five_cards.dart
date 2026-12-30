import 'dart:math';

class SoloCard {
  final int suit,rank;
  bool up;
  SoloCard(this.suit,this.rank,{this.up=false});
  bool get red=>suit==1||suit==2;
  String get id=>'$suit-$rank';
  String get label=>'${rank==1?'A':rank==11?'J':rank==12?'Q':rank==13?'K':rank.toString()}${['♠','♥','♦','♣'][suit]}';
}

/// Single-card draw Klondike; unlimited stock recycling, no wagering.
class VipSolitaire {
  final List<List<SoloCard>> columns;
  final List<SoloCard> stock,waste;
  final List<List<SoloCard>> foundations;
  int moves=0;
  VipSolitaire({required this.columns,required this.stock,List<SoloCard>? waste,List<List<SoloCard>>? foundations}):
    waste=waste??[],foundations=foundations??List.generate(4,(_)=><SoloCard>[]);
  factory VipSolitaire.start(Random rng){
    final deck=[for(int s=0;s<4;s++)for(int r=1;r<=13;r++)SoloCard(s,r)]..shuffle(rng);
    final cols=<List<SoloCard>>[];
    for(int n=1;n<=7;n++){
      final col=[for(int k=0;k<n;k++)deck.removeLast()];
      col.last.up=true;cols.add(col);
    }
    return VipSolitaire(columns:cols,stock:deck);
  }
  int get completed=>foundations.fold(0,(sum,f)=>sum+f.length);
  bool get won=>completed==52;
  void draw(){
    if(won)return;
    if(stock.isNotEmpty){final c=stock.removeLast();c.up=true;waste.add(c);moves++;}
    else if(waste.isNotEmpty){
      for(final c in waste.reversed){c.up=false;stock.add(c);}
      waste.clear();moves++;
    }
  }
  List<SoloCard> run(int source,int index){
    if(source==-1)return waste.isEmpty?[]:[waste.last];
    if(source<0||source>=7||index<0||index>=columns[source].length)return [];
    final r=columns[source].sublist(index);
    if(r.any((c)=>!c.up))return [];
    for(int k=1;k<r.length;k++){if(r[k-1].red==r[k].red||r[k-1].rank!=r[k].rank+1)return [];}
    return r;
  }
  void _remove(int source,int index){
    if(source==-1){waste.removeLast();}
    else{
      final col=columns[source];col.removeRange(index,col.length);if(col.isNotEmpty)col.last.up=true;
    }
  }
  bool toColumn(int source,int index,int target){
    if(won||target<0||target>=7||target==source)return false;
    final r=run(source,index);if(r.isEmpty)return false;
    final dest=columns[target],first=r.first;
    if(dest.isEmpty){if(first.rank!=13)return false;}
    else if(!dest.last.up||dest.last.red==first.red||dest.last.rank!=first.rank+1){return false;}
    _remove(source,index);dest.addAll(r);moves++;return true;
  }
  bool toFoundation(int source,int index,int suit){
    if(won||suit<0||suit>3)return false;
    final r=run(source,index);
    if(r.length!=1||r.first.suit!=suit||r.first.rank!=foundations[suit].length+1)return false;
    _remove(source,index);foundations[suit].add(r.first);moves++;return true;
  }
}

class WordPath {
  final String word;
  final List<int> cells;
  const WordPath(this.word,this.cells);
}

/// Arabic word hunt. Select the two endpoints in either order.
class VipWords {
  static const side=8;
  static const vocabulary=['موسيقى','سينما','لبنان','نجمة','سلام','فنان'];
  static const letters='ابتثجحخدذرزسشصضطظعغفقكلمنهويى';
  final List<String> board;
  final List<WordPath> paths;
  final Set<String> found={};
  final Map<String,List<int>> foundCells={};
  VipWords({required this.board,required this.paths});
  factory VipWords.start(Random rng){
    // Try randomized placement, with a guaranteed row-by-row fallback.
    for(int attempt=0;attempt<25;attempt++){
      final grid=List.filled(64,'');
      final paths=<WordPath>[];
      for(final word in vocabulary){
        final candidates=<List<int>>[];
        for(int i=0;i<64;i++){for(final d in const [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(1,-1),(-1,-1)]){
          final pos=<int>[];bool valid=true;
          for(int k=0;k<word.length;k++){
            final x=i%8+k*d.$1,y=i~/8+k*d.$2;
            if(x<0||x>=8||y<0||y>=8){valid=false;break;}
            final j=y*8+x;
            if(grid[j].isNotEmpty&&grid[j]!=word[k]){valid=false;break;}
            pos.add(j);
          }
          if(valid)candidates.add(pos);
        }}
        if(candidates.isEmpty)break;
        final cells=candidates[rng.nextInt(candidates.length)];
        for(int j=0;j<cells.length;j++)grid[cells[j]]=word[j];
        paths.add(WordPath(word,cells));
      }
      if(paths.length==vocabulary.length){
        for(int i=0;i<64;i++)if(grid[i].isEmpty)grid[i]=letters[rng.nextInt(letters.length)];
        return VipWords(board:grid,paths:paths);
      }
    }
    final grid=List.generate(64,(_)=>letters[rng.nextInt(letters.length)]),paths=<WordPath>[];
    for(int r=0;r<vocabulary.length;r++){
      final word=vocabulary[r],cells=[for(int c=0;c<word.length;c++)r*8+c];
      for(int c=0;c<cells.length;c++)grid[cells[c]]=word[c];
      paths.add(WordPath(word,cells));
    }
    return VipWords(board:grid,paths:paths);
  }
  bool get won=>found.length==paths.length;
  Set<int> get marked=>{for(final cells in foundCells.values)...cells};
  bool choose(int a,int b){
    if(won||a<0||a>=64||b<0||b>=64||a==b)return false;
    final dx=b%8-a%8,dy=b~/8-a~/8;
    if(dx!=0&&dy!=0&&dx.abs()!=dy.abs())return false;
    final length=max(dx.abs(),dy.abs())+1;
    final selected=[for(int k=0;k<length;k++)a+k*(dx.sign+dy.sign*8)];
    final word=selected.map((i)=>board[i]).join();
    final reversed=selected.reversed.map((i)=>board[i]).join();
    for(final p in paths){
      if(!found.contains(p.word)&&(p.word==word||p.word==reversed)){found.add(p.word);foundCells[p.word]=selected;return true;}
    }
    return false;
  }
}
