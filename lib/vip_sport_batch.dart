import 'dart:math';

/// Local arcade table. Tap or drag to move the paddle; three lives.
class VipBricks {
  static const width=300.0,height=320.0,rows=5,cols=7;
  static const radius=5.0,paddleY=299.0,paddleWidth=66.0;
  final Set<int> bricks={for(int i=0;i<rows*cols;i++)i};
  double paddle=150,x=150,y=287,vx=0,vy=0;
  int lives=3,score=0;
  bool active=false;
  bool get won=>bricks.isEmpty;
  bool get lost=>lives<=0;
  bool get ended=>won||lost;
  void move(double position){
    if(ended||!position.isFinite)return;
    paddle=position.clamp(paddleWidth/2,width-paddleWidth/2).toDouble();
    if(!active){x=paddle;y=287;}
  }
  bool launch(){
    if(active||ended)return false;
    x=paddle;y=287;vx=2.4;vy=-4.6;active=true;return true;
  }
  static double left(int index)=>10+(index%cols)*40.0;
  static double top(int index)=>28+(index~/cols)*18.0;
  void step(){
    if(!active||ended)return;
    for(int sub=0;sub<3;sub++){
      final oldX=x,oldY=y;
      x+=vx/3;y+=vy/3;
      if(x<radius){x=radius;vx=vx.abs();}
      if(x>width-radius){x=width-radius;vx=-vx.abs();}
      if(y<radius){y=radius;vy=vy.abs();}
      if(vy>0&&oldY+radius<=paddleY&&y+radius>=paddleY&&(x-paddle).abs()<=paddleWidth/2+radius){
        y=paddleY-radius;
        final angle=((x-paddle)/(paddleWidth/2)).clamp(-1.0,1.0)*1.05;
        vx=sin(angle)*5.5;vy=-cos(angle)*5.5;
      }
      int? collision;
      for(final i in bricks){
        final l=left(i),t=top(i);
        if(x+radius>=l&&x-radius<=l+36&&y+radius>=t&&y-radius<=t+14){collision=i;break;}
      }
      if(collision!=null){
        final l=left(collision),t=top(collision);
        if(oldY+radius<=t||oldY-radius>=t+14){vy=-vy;y=oldY;}
        else if(oldX+radius<=l||oldX-radius>=l+36){vx=-vx;x=oldX;}
        else{vy=-vy;y=oldY;}
        bricks.remove(collision);score+=10;
        if(won){active=false;return;}
      }
      if(y-radius>height){
        lives--;active=false;x=paddle;y=287;vx=0;vy=0;return;
      }
    }
  }
}

/// Ten-pin scoring, including strike and spare bonus rolls in frame ten.
class VipBowling {
  final List<List<int>> frames=List.generate(10,(_)=><int>[]);
  int frame=0;
  bool get ended=>frame==10;
  List<int> get current=>ended?const []:frames[frame];
  int get maxPins{
    if(ended)return 0;
    final r=current;
    if(r.isEmpty)return 10;
    if(frame<9)return 10-r[0];
    if(r.length==1)return r[0]==10?10:10-r[0];
    if(r[0]==10)return r[1]==10?10:10-r[1];
    return r[0]+r[1]==10?10:0;
  }
  bool roll(int n){
    if(ended||n<0||n>maxPins)return false;
    final r=current;r.add(n);
    if(frame<9){
      if(r[0]==10||r.length==2)frame++;
    }else if(r.length==3||(r.length==2&&r[0]!=10&&r[0]+r[1]<10)){frame++;}
    return true;
  }
  /// Returns null while a strike/spare is still awaiting bonus rolls.
  int? frameScore(int f){
    if(f<0||f>=10)return null;
    final r=frames[f];
    if(r.isEmpty)return null;
    if(f==9)return ended?r.fold<int>(0,(sum,p)=>sum+p):null;
    final following=[for(int j=f+1;j<10;j++)...frames[j]];
    if(r[0]==10)return following.length>=2?10+following[0]+following[1]:null;
    if(r.length<2)return null;
    if(r[0]+r[1]==10)return following.isEmpty?null:10+following[0];
    return r[0]+r[1];
  }
  int get score=>List.generate(10,frameScore).whereType<int>().fold(0,(s,v)=>s+v);
  static const pinX=[0.0,-.20,.20,-.40,0.0,.40,-.60,-.20,.20,.60];

  /// A timing-and-aim mini-game: best contact near the right/left pocket,
  /// strong but controlled release, with remaining pins kept between throws.
  static Set<int> hits(Set<int> standing,double aim,double power){
    if(standing.isEmpty||!aim.isFinite||!power.isFinite||power<.2||aim.abs()>.94)return {};
    final pocket=(aim.abs()-.15).abs();
    final quality=(1-pocket*1.25-(power-.82).abs()*1.6).clamp(0.0,1.0);
    final count=(quality*10).round().clamp(0,standing.length).toInt();
    final order=standing.toList()..sort((a,b)=>(pinX[a]-aim).abs().compareTo((pinX[b]-aim).abs()));
    // If only a few pins remain, a distant aim cannot knock them down.
    final reachable=order.where((i)=>(pinX[i]-aim).abs()<=.24+power*.72).toList();
    return reachable.take(count).toSet();
  }
}
