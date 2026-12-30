import 'dart:math';

/// Original, local-only games. The models never use network or payment APIs.
class VipPaddle {
  double ballX=.5, ballY=.5, vx=.009, vy=.012, paddle=.5, cpu=.5;
  int player=0, opponent=0;
  bool get ended=>player>=7||opponent>=7;
  void aim(double x){if(x.isFinite)paddle=x.clamp(.13,.87).toDouble();}
  void move(int direction)=>aim(paddle+direction*.09);
  void _serve(bool up){ballX=.5;ballY=.5;vx=up?-.009:.009;vy=up?-.012:.012;}
  void step(){
    if(ended)return;
    final target=ballY<.6?ballX:.5;
    cpu=(cpu+(target-cpu).clamp(-.009,.009)).clamp(.13,.87).toDouble();
    final oldY=ballY;
    ballX+=vx;ballY+=vy;
    if(ballX<.025){ballX=.025;vx=vx.abs();}
    if(ballX>.975){ballX=.975;vx=-vx.abs();}
    if(vy>0&&oldY<=.9&&ballY>=.9&&(ballX-paddle).abs()<=.15){
      ballY=.9;vy=-min(.024,vy.abs()+.0006);
      vx=((ballX-paddle)*.09).clamp(-.022,.022).toDouble();
    }
    if(vy<0&&oldY>=.1&&ballY<=.1&&(ballX-cpu).abs()<=.15){
      ballY=.1;vy=min(.024,vy.abs()+.0006);
      vx=((ballX-cpu)*.09).clamp(-.022,.022).toDouble();
    }
    if(ballY<0){player++;_serve(false);}
    else if(ballY>1){opponent++;_serve(true);}
  }
}

class VipSpace {
  VipSpace(this.random);
  final Random random;
  int lane=2,tick=0,score=0,health=3;
  List<({int lane,int row,bool fuel})> items=[];
  bool get ended=>health<=0||tick>=45;
  bool get won=>health>0&&tick>=45;
  void move(int d){if(!ended)lane=(lane+d).clamp(0,4).toInt();}
  void step(){
    if(ended)return;
    tick++;
    final next=<({int lane,int row,bool fuel})>[];
    for(final item in items){
      final row=item.row+1;
      if(row==5){
        if(item.lane==lane){
          if(item.fuel){score+=5;health=min(3,health+1);}
          else{health=max(0,health-1);}
        }
      }else if(row<5){next.add((lane:item.lane,row:row,fuel:item.fuel));}
    }
    if(tick%2==1&&tick<41){
      final obstacle=random.nextInt(5);
      next.add((lane:obstacle,row:0,fuel:false));
      if(tick%4==1){next.add((lane:(obstacle+1+random.nextInt(4))%5,row:0,fuel:true));}
    }
    items=next;
    if(health>0)score++;
  }
}

class VipBlocks {
  VipBlocks(this.random){_refill();}
  final Random random;
  static const n=6;
  static const shapes=<List<(int,int)>>[
    [(0,0)],[(0,0),(0,1)],[(0,0),(1,0)],
    [(0,0),(0,1),(1,0)],[(0,0),(0,1),(1,1)],
    [(0,0),(0,1),(0,2)],[(0,0),(1,0),(2,0)],
    [(0,0),(0,1),(1,0),(1,1)],
  ];
  final board=List<int>.filled(n*n,0);
  List<int?> tray=[];
  int score=0,lines=0;
  void _refill(){tray=[for(int i=0;i<3;i++)random.nextInt(shapes.length)];}
  bool fits(int slot,int r,int c){
    if(slot<0||slot>=tray.length||tray[slot]==null||r<0||c<0)return false;
    return shapes[tray[slot]!].every((p)=>r+p.$1<n&&c+p.$2<n&&board[(r+p.$1)*n+c+p.$2]==0);
  }
  bool get ended=>!List.generate(3,(i)=>i).any((s)=>List.generate(n*n,(i)=>i).any((i)=>fits(s,i~/n,i%n)));
  bool place(int slot,int r,int c){
    if(!fits(slot,r,c))return false;
    final shape=shapes[tray[slot]!];
    for(final p in shape){board[(r+p.$1)*n+c+p.$2]=tray[slot]!+1;}
    score+=shape.length;
    tray[slot]=null;
    final cleared=<int>{};int count=0;
    for(int i=0;i<n;i++){
      if(List.generate(n,(j)=>board[i*n+j]).every((v)=>v!=0)){count++;for(int j=0;j<n;j++)cleared.add(i*n+j);}
      if(List.generate(n,(j)=>board[j*n+i]).every((v)=>v!=0)){count++;for(int j=0;j<n;j++)cleared.add(j*n+i);}
    }
    for(final i in cleared){board[i]=0;}
    score+=count*10;lines+=count;
    if(tray.every((s)=>s==null))_refill();
    return true;
  }
}

class VipBike {
  VipBike(this.random);
  final Random random;
  int lane=1,round=0,energy=3,score=0,target=1;
  bool get ended=>energy<=0||round>=20;
  bool get won=>round>=20&&energy>0;
  void steer(int d){if(!ended)lane=(lane+d).clamp(0,2).toInt();}
  void step(){
    if(ended)return;
    if(lane==target){score+=10;}
    else{energy--;}
    round++;
    if(!ended){target=(target+random.nextInt(3))%3;}
  }
}

class VipBrain {
  VipBrain(Random random):questions=List.generate(10,(i){
    final a=2+random.nextInt(12),b=2+random.nextInt(9);
    final op=i%3;
    final answer=op==0?a+b:op==1?a*b:a+b-b;
    final label=op==0?'$a + $b = ؟':op==1?'$a × $b = ؟':'${a+b} − $b = ؟';
    final options=<int>{answer};
    while(options.length<4){options.add(max(0,answer+random.nextInt(15)-7));}
    return (label:label,answer:answer,options:options.toList()..shuffle(random));
  });
  final List<({String label,int answer,List<int> options})> questions;
  int index=0,score=0;
  bool get ended=>index>=questions.length;
  bool? answer(int value){
    if(ended||!questions[index].options.contains(value))return null;
    final correct=value==questions[index].answer;
    if(correct)score++;
    index++;
    return correct;
  }
}
