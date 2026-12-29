import 'dart:math';

class PoolBall {
  final int id;
  double x,y,vx=0,vy=0;
  PoolBall(this.id,this.x,this.y);
}

/// Small original solo pool table. Coordinates use a fixed 300 × 160 surface.
class VipPool {
  static const width=300.0,height=160.0,radius=6.0;
  final List<PoolBall> balls;
  int shots=0,potted=0,scratches=0;
  bool cueMissing=false;
  VipPool(this.balls);
  factory VipPool.start()=>VipPool([
    PoolBall(0,65,80),PoolBall(1,192,80),PoolBall(2,204,73),
    PoolBall(3,204,87),PoolBall(4,216,66),PoolBall(5,216,80),PoolBall(6,216,94)
  ]);
  PoolBall? get cue { for(final b in balls){if(b.id==0)return b;} return null; }
  bool get moving=>balls.any((b)=>b.vx!=0||b.vy!=0);
  bool get won=>!moving&&balls.every((b)=>b.id==0);
  bool shoot(double x,double y,double power){
    final b=cue;if(b==null||moving||won||!x.isFinite||!y.isFinite||!power.isFinite||power<=0)return false;
    final dx=x-b.x,dy=y-b.y,d=sqrt(dx*dx+dy*dy);
    if(d<1)return false;
    final speed=power.clamp(.1,1.0)*8;
    b.vx=dx/d*speed;b.vy=dy/d*speed;shots++;
    return true;
  }
  void step(){
    for(int sub=0;sub<3;sub++){
      for(final b in balls){b.x+=b.vx/3;b.y+=b.vy/3;}
      for(final b in List<PoolBall>.of(balls)){
        bool pocket=false;
        for(final x in [0.0,width/2,width]){
          for(final y in [0.0,height]){
            final dx=b.x-x,dy=b.y-y;
            if(dx*dx+dy*dy<144)pocket=true;
          }
        }
        if(pocket){
          balls.remove(b);if(b.id==0){cueMissing=true;scratches++;}else{potted++;}continue;
        }
        if(b.x<radius){b.x=radius;b.vx=b.vx.abs()*.83;}
        if(b.x>width-radius){b.x=width-radius;b.vx=-b.vx.abs()*.83;}
        if(b.y<radius){b.y=radius;b.vy=b.vy.abs()*.83;}
        if(b.y>height-radius){b.y=height-radius;b.vy=-b.vy.abs()*.83;}
      }
      for(int i=0;i<balls.length;i++){for(int j=i+1;j<balls.length;j++){
        final a=balls[i],b=balls[j],dx=b.x-a.x,dy=b.y-a.y;
        final d=sqrt(dx*dx+dy*dy);if(d>=radius*2)continue;
        final nx=d<.001?1.0:dx/d,ny=d<.001?0.0:dy/d;
        final overlap=(radius*2-d)/2+.01;
        a.x-=nx*overlap;a.y-=ny*overlap;b.x+=nx*overlap;b.y+=ny*overlap;
        final speed=(a.vx-b.vx)*nx+(a.vy-b.vy)*ny;
        if(speed>0){final imp=speed*.98;a.vx-=imp*nx;a.vy-=imp*ny;b.vx+=imp*nx;b.vy+=imp*ny;}
      }}
    }
    for(final b in balls){
      b.vx*=.982;b.vy*=.982;
      if(b.vx*b.vx+b.vy*b.vy<.0144){b.vx=0;b.vy=0;}
    }
    if(cueMissing&&!moving){
      for(int i=0;i<20;i++){
        final x=45.0+(i%5)*13,y=40.0+(i~/5)*25;
        if(balls.every((b)=>pow(b.x-x,2)+pow(b.y-y,2)>169)){
          balls.add(PoolBall(0,x,y));cueMissing=false;break;
        }
      }
    }
  }
}
