import 'dart:math';

class ChessMove {
  final int from, to;
  final String? promotion;
  const ChessMove(this.from,this.to,[this.promotion]);
  @override bool operator ==(Object other)=>other is ChessMove&&from==other.from&&to==other.to&&promotion==other.promotion;
  @override int get hashCode=>Object.hash(from,to,promotion);
}

/// Standard chess position. White is uppercase and starts at rows 6–7.
class VipChess {
  final List<String> board;
  final bool white;
  final int castle, halfmoves; // white K/Q bits 1/2; black K/Q bits 4/8
  final int? ep;
  final Map<String,int> repetitions;
  const VipChess({required this.board,this.white=true,this.castle=0,this.ep,this.halfmoves=0,this.repetitions=const {}});
  factory VipChess.start(){
    final b=<String>[...'rnbqkbnr'.split(''),...List.filled(8,'p'),...List.filled(32,''),...List.filled(8,'P'),...'RNBQKBNR'.split('')];
    final p=VipChess(board:b,castle:15);
    return VipChess(board:b,castle:15,repetitions:{p.key:1});
  }
  static bool isWhite(String p)=>p.isNotEmpty&&p==p.toUpperCase();
  static bool inside(int x,int y)=>x>=0&&x<8&&y>=0&&y<8;
  String get key=>'${board.map((p)=>p.isEmpty?'.':p).join()}|$white|$castle|${ep??'-'}';
  bool attacked(int cell,bool attackerWhite){
    final x=cell%8,y=cell~/8;
    final pawn=attackerWhite?'P':'p';
    final py=y+(attackerWhite?1:-1);
    for(final dx in [-1,1]){if(inside(x+dx,py)&&board[py*8+x+dx]==pawn)return true;}
    for(final d in const [(1,2),(2,1),(-1,2),(-2,1),(1,-2),(2,-1),(-1,-2),(-2,-1)]){
      final nx=x+d.$1,ny=y+d.$2;
      if(inside(nx,ny)&&board[ny*8+nx]==(attackerWhite?'N':'n'))return true;
    }
    for(final d in const [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]){
      for(int step=1;step<8;step++){
        final nx=x+d.$1*step,ny=y+d.$2*step;
        if(!inside(nx,ny))break;
        final p=board[ny*8+nx];if(p.isEmpty)continue;
        if(isWhite(p)==attackerWhite){
          final t=p.toLowerCase(), diagonal=d.$1!=0&&d.$2!=0;
          if(t=='q'||(diagonal?t=='b':t=='r')||(step==1&&t=='k'))return true;
        }
        break;
      }
    }
    return false;
  }
  bool inCheck(bool side){
    final i=board.indexOf(side?'K':'k');
    return i<0||attacked(i,!side);
  }

  List<ChessMove> pseudo(int from){
    if(from<0||from>=64)return [];
    final piece=board[from];if(piece.isEmpty||isWhite(piece)!=white)return [];
    final x=from%8,y=from~/8,p=piece.toLowerCase(),out=<ChessMove>[];
    bool canTake(int i)=>board[i].isNotEmpty&&isWhite(board[i])!=white&&board[i].toLowerCase()!='k';
    void add(int to){
      if(p=='p'&&(to~/8==0||to~/8==7)){
        for(final promo in ['q','r','b','n']){out.add(ChessMove(from,to,promo));}
      }else{out.add(ChessMove(from,to));}
    }
    if(p=='p'){
      final dy=white?-1:1,ny=y+dy;
      if(inside(x,ny)){
        final f=ny*8+x;if(board[f].isEmpty){
          add(f);if(y==(white?6:1)&&board[(y+2*dy)*8+x].isEmpty)add((y+2*dy)*8+x);
        }
        for(final dx in [-1,1]){
          if(!inside(x+dx,ny))continue;
          final to=ny*8+x+dx;
          if(canTake(to)||(to==ep&&board[to].isEmpty&&board[to-dy*8]==(white?'p':'P')))add(to);
        }
      }
    }else if(p=='n'||p=='k'){
      final ds=p=='n'?const [(1,2),(2,1),(-1,2),(-2,1),(1,-2),(2,-1),(-1,-2),(-2,-1)]:
        const [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)];
      for(final d in ds){final nx=x+d.$1,ny=y+d.$2;if(inside(nx,ny)){final i=ny*8+nx;if(board[i].isEmpty||canTake(i))add(i);}}
      if(p=='k'&&from==(white?60:4)&&!inCheck(white)){
        final bit=white?1:4,rook=white?'R':'r';
        if((castle&bit)!=0&&board[from+3]==rook&&board[from+1].isEmpty&&board[from+2].isEmpty&&!attacked(from+1,!white)&&!attacked(from+2,!white))add(from+2);
        if((castle&(bit*2))!=0&&board[from-4]==rook&&board[from-1].isEmpty&&board[from-2].isEmpty&&board[from-3].isEmpty&&!attacked(from-1,!white)&&!attacked(from-2,!white))add(from-2);
      }
    }else{
      final ds=<(int,int)>[
        if(p=='q'||p=='r')...const [(1,0),(-1,0),(0,1),(0,-1)],
        if(p=='q'||p=='b')...const [(1,1),(1,-1),(-1,1),(-1,-1)],
      ];
      for(final d in ds){for(int s=1;s<8;s++){final nx=x+d.$1*s,ny=y+d.$2*s;if(!inside(nx,ny))break;final i=ny*8+nx;if(board[i].isEmpty){add(i);}else{if(canTake(i))add(i);break;}}}
    }
    return out;
  }

  VipChess _apply(ChessMove m,{bool track=false}){
    final b=List<String>.of(board),piece=b[m.from],capture=b[m.to],p=piece.toLowerCase();
    int rights=castle;
    if(p=='k'){rights&=(white?12:3);}
    for(final entry in const {63:1,56:2,7:4,0:8}.entries){
      if(m.from==entry.key||m.to==entry.key)rights&=~entry.value;
    }
    b[m.from]='';
    if(p=='p'&&m.to==ep&&capture.isEmpty&&m.from%8!=m.to%8)b[m.to+(white?8:-8)]='';
    if(p=='k'&&(m.to-m.from).abs()==2){
      final rookFrom=m.to>m.from?m.from+3:m.from-4,rookTo=m.to>m.from?m.from+1:m.from-1;
      b[rookTo]=b[rookFrom];b[rookFrom]='';
    }
    b[m.to]=m.promotion==null?piece:white?m.promotion!.toUpperCase():m.promotion!;
    final next=VipChess(board:b,white:!white,castle:rights,
      ep:p=='p'&&(m.to-m.from).abs()==16?(m.to+m.from)~/2:null,
      halfmoves:p=='p'||capture.isNotEmpty?0:halfmoves+1,repetitions:repetitions);
    if(!track)return next;
    return VipChess(board:b,white:next.white,castle:rights,ep:next.ep,halfmoves:next.halfmoves,
      repetitions:{...repetitions,next.key:(repetitions[next.key]??0)+1});
  }
  List<ChessMove> legal([int? from]){
    final out=<ChessMove>[];
    for(final i in from==null?List.generate(64,(i)=>i):[from]){
      for(final m in pseudo(i)){if(!_apply(m).inCheck(white))out.add(m);}
    }
    return out;
  }
  bool get insufficient{
    final pieces=board.map((p)=>p.toLowerCase()).where((p)=>p.isNotEmpty&&p!='k').toList();
    if(pieces.isEmpty)return true;
    if(pieces.length==1&&['b','n'].contains(pieces.first))return true;
    if(pieces.every((p)=>p=='b')){
      final colors={for(int i=0;i<64;i++)if(board[i].toLowerCase()=='b')((i%8+i~/8)%2)};
      return colors.length==1;
    }
    return false;
  }
  String? get result{
    if(legal().isEmpty)return inCheck(white)?(white?'black':'white'):'draw';
    if(halfmoves>=100||insufficient||(repetitions[key]??0)>=3)return 'draw';
    return null;
  }
  VipChess? play(ChessMove move){
    if(result!=null||!legal(move.from).contains(move))return null;
    return _apply(move,track:true);
  }
  ChessMove? computer(Random random){
    if(result!=null)return null;
    const values={'p':1,'n':3,'b':3,'r':5,'q':9,'k':100};
    final moves=legal()..shuffle(random);
    ChessMove? best;double bestValue=-1e9;
    for(final m in moves){
      final next=_apply(m);
      final captured=board[m.to].toLowerCase();
      double score=(values[captured]??0)*3.0;
      if(m.promotion!=null)score+=(values[m.promotion]??0)*2;
      if(next.inCheck(!white))score+=1.5;
      if(next.legal().isEmpty&&next.inCheck(!white))score+=1000;
      if(next.attacked(m.to,!white))score-=(values[board[m.from].toLowerCase()]??0)*1.6;
      final cx=m.to%8,cy=m.to~/8;
      score+=(7-(3.5-cx).abs()-(3.5-cy).abs())*.2;
      if(score>bestValue){best=m;bestValue=score;}
    }
    return best;
  }
}
