import 'dart:math';

/// Local air hockey against a simple computer defender. Original board,
/// mallet collision physics, goal detection and a first-to-five match.
class VipHockey {
  static const width=300.0,height=350.0,puckRadius=7.0,malletRadius=19.0;
  double x=150,y=175,vx=2.1,vy=3.3;
  double px=150,py=310,bx=150,by=45,targetX=150,targetY=310;
  int player=0,computer=0;
  bool get ended=>player>=5||computer>=5;
  bool get won=>player>=5;
  void aim(double a,double b){
    if(!a.isFinite||!b.isFinite||ended)return;
    targetX=a.clamp(malletRadius,width-malletRadius).toDouble();
    targetY=b.clamp(height/2+malletRadius,height-malletRadius).toDouble();
  }
  double _toward(double a,double b,double speed)=>a+(b-a).clamp(-speed,speed).toDouble();
  void _bounce(double mx,double my,double mxv,double myv){
    final dx=x-mx,dy=y-my,d=sqrt(dx*dx+dy*dy),gap=puckRadius+malletRadius;
    if(d>=gap)return;
    final nx=d<.001?0.0:dx/d,ny=d<.001?1.0:dy/d;
    x=mx+nx*(gap+.15);y=my+ny*(gap+.15);
    final rel=(vx-mxv)*nx+(vy-myv)*ny;
    if(rel<0){vx-=1.9*rel*nx;vy-=1.9*rel*ny;}
    final speed=sqrt(vx*vx+vy*vy);
    if(speed>11){vx=vx/speed*11;vy=vy/speed*11;}
  }
  void _serve(bool playerGoal){
    x=150;y=175;vx=playerGoal?-2.4:2.4;vy=playerGoal?3.4:-3.4;
    px=150;py=310;bx=150;by=45;targetX=150;targetY=310;
  }
  void step(){
    if(ended)return;
    final nextPx=_toward(px,targetX,12),nextPy=_toward(py,targetY,12);
    // Opponent stays on its own half and intentionally reacts more slowly.
    final nextBx=_toward(bx,x.clamp(malletRadius,width-malletRadius).toDouble(),5);
    final nextBy=_toward(by,y<height/2?y.clamp(25.0,135.0).toDouble():57,3.7);
    final pvx=nextPx-px,pvy=nextPy-py,bvx=nextBx-bx,bvy=nextBy-by;
    for(int i=0;i<4;i++){
      px+=pvx/4;py+=pvy/4;bx+=bvx/4;by+=bvy/4;
      x+=vx/4;y+=vy/4;
      _bounce(px,py,pvx,pvy);_bounce(bx,by,bvx,bvy);
      if(x<puckRadius){x=puckRadius;vx=vx.abs();}
      if(x>width-puckRadius){x=width-puckRadius;vx=-vx.abs();}
      final mouth=x>105+puckRadius&&x<195-puckRadius;
      if(y<0&&mouth){player++;_serve(true);return;}
      if(y>height&&mouth){computer++;_serve(false);return;}
      if(!mouth&&y<puckRadius){y=puckRadius;vy=vy.abs();}
      if(!mouth&&y>height-puckRadius){y=height-puckRadius;vy=-vy.abs();}
    }
    vx*=.997;vy*=.997;
    final speed=sqrt(vx*vx+vy*vy);
    if(speed<.7){vx=1.1;vy=y<height/2?1.6:-1.6;}
  }
}
