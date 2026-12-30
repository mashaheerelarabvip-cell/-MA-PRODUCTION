import 'dart:math';

/// Original offline miniature golf: three courses, bounce rails and aim/power.
class VipMiniGolf {
  static const width=300.0,height=270.0;
  static const holes=[(245.0,50.0),(55.0,45.0),(240.0,220.0)];
  static const starts=[(55.0,220.0),(245.0,220.0),(55.0,55.0)];
  // Axis-aligned obstacles, (left, top, right, bottom).
  static const barriers=[[(120.0,105.0,180.0,145.0)],[(105.0,60.0,140.0,195.0)],[(145.0,25.0,185.0,142.0)]];
  int course=0,strokes=0,total=0;
  double x=55,y=220,angle=-40,power=.65;
  bool sunk=false,failed=false;
  List<(double,double)> trail=[];
  bool get ended=>(sunk||failed)&&course==2;
  (double,double) get hole=>holes[course];
  void aim(double ax,double ay){
    if(sunk||failed||!ax.isFinite||!ay.isFinite)return;
    angle=atan2(ay-y,ax-x)*180/pi;
  }
  void shoot(){
    if(sunk||failed)return;
    strokes++;total++;
    final rad=angle*pi/180;
    double vx=cos(rad)*7*power.clamp(.1,1),vy=sin(rad)*7*power.clamp(.1,1);
    trail=[(x,y)];
    for(int i=0;i<160;i++){
      double nx=x+vx,ny=y+vy;
      if(nx<7||nx>width-7){vx=-vx*.8;nx=nx.clamp(7,width-7).toDouble();}
      if(ny<7||ny>height-7){vy=-vy*.8;ny=ny.clamp(7,height-7).toDouble();}
      for(final b in barriers[course]){
        if(nx>b.$1-5&&nx<b.$3+5&&ny>b.$2-5&&ny<b.$4+5){
          if(x<=b.$1-5||x>=b.$3+5){vx=-vx*.75;nx=x;}
          else{vy=-vy*.75;ny=y;}
        }
      }
      x=nx;y=ny;
      if(i%4==0)trail.add((x,y));
      if(pow(x-hole.$1,2)+pow(y-hole.$2,2)<=100){x=hole.$1;y=hole.$2;sunk=true;break;}
      vx*=.982;vy*=.982;
      if(vx*vx+vy*vy<.04)break;
    }
    trail.add((x,y));
    if(strokes>=8&&!sunk)failed=true;
  }
  void next(){
    if((!sunk&&!failed)||course>=2)return;
    course++;strokes=0;sunk=false;failed=false;
    x=starts[course].$1;y=starts[course].$2;trail=[];aim(hole.$1,hole.$2);
  }
}

/// A freshly generated connected maze with a guaranteed route to the exit.
/// Walls use bits N,E,S,W. Opposite walls are removed together.
class VipLightMaze {
  static const size=7;
  static const dr=[-1,0,1,0],dc=[0,1,0,-1];
  final walls=List<int>.filled(size*size,15);
  final visited=<int>{0};
  int position=0,moves=0;
  bool get won=>position==size*size-1;
  VipLightMaze(Random random){
    final seen=<int>{0},stack=<int>[0];
    while(stack.isNotEmpty){
      final cell=stack.last,choices=<int>[];
      for(int d=0;d<4;d++){final n=neighbor(cell,d);if(n!=null&&!seen.contains(n))choices.add(d);}
      if(choices.isEmpty){stack.removeLast();continue;}
      final d=choices[random.nextInt(choices.length)],n=neighbor(cell,d)!;
      walls[cell]&=~(1<<d);walls[n]&=~(1<<((d+2)%4));seen.add(n);stack.add(n);
    }
  }
  static int? neighbor(int cell,int d){
    if(cell<0||cell>=size*size||d<0||d>3)return null;
    final r=cell~/size+dr[d],c=cell%size+dc[d];
    return r>=0&&r<size&&c>=0&&c<size?r*size+c:null;
  }
  bool move(int d){
    if(won||d<0||d>3||(walls[position]&(1<<d))!=0)return false;
    final n=neighbor(position,d);
    if(n==null)return false;
    position=n;moves++;visited.add(n);return true;
  }
}

/// Ring toss timing: land a ring in a moving target, with shrinking margin.
class VipRingToss {
  final Random random;
  VipRingToss(this.random);
  double marker=0,target=.5,direction=1;
  int attempts=0,score=0,hits=0;
  bool? lastHit;
  bool get ended=>attempts>=10;
  double get tolerance=>max(.045,.13-attempts*.008);
  void step(){
    if(ended)return;
    marker+=direction*(.022+attempts*.001);
    if(marker>=1){marker=1;direction=-1;}
    if(marker<=0){marker=0;direction=1;}
  }
  bool? toss(){
    if(ended)return null;
    final distance=(marker-target).abs();
    lastHit=distance<=tolerance;
    if(lastHit!){hits++;score+=distance<=tolerance/3?20:10;}
    attempts++;
    if(!ended)target=.16+random.nextDouble()*.68;
    return lastHit;
  }
}

/// Arabic word assembly without relying on a dictionary service.
class VipWordBuild {
  static const vocabulary=[
    ('لبنان','بلد الأرز'),('موسيقى','فن الألحان'),('نجمة','تضيء في السماء'),
    ('كتاب','نقرأ فيه'),('بحر','مياه واسعة مالحة'),('قمر','يضيء الليل'),
    ('مدرسة','مكان التعلّم'),('حديقة','مكان فيه أشجار وأزهار'),
    ('صديق','رفيق مقرّب'),('رسالة','نرسلها إلى شخص'),
    ('مسرح','مكان العروض الفنية'),('صباح','بداية النهار'),
  ];
  final Random random;
  late final List<(String,String)> puzzles;
  int index=0,score=0;
  List<String> letters=[];
  final selected=<int>[];
  bool solved=false;
  VipWordBuild(this.random){
    puzzles=vocabulary.toList()..shuffle(random);
    _load();
  }
  String get word=>puzzles[index].$1;
  String get clue=>puzzles[index].$2;
  String get entry=>selected.map((i)=>letters[i]).join();
  bool get ended=>index==7&&solved;
  void _load(){
    letters=word.split('')..shuffle(random);
    if(letters.join()==word)letters=letters.reversed.toList();
    selected.clear();solved=false;
  }
  bool choose(int i){
    if(solved||i<0||i>=letters.length||selected.contains(i))return false;
    selected.add(i);return true;
  }
  void undo(){if(!solved&&selected.isNotEmpty)selected.removeLast();}
  bool check(){
    if(solved||entry!=word)return false;
    solved=true;score++;return true;
  }
  void next(){if(solved&&!ended){index++;_load();}}
}

/// Six-symbol sequence recall, length grows from 2 to 10.
class VipSequence {
  final Random random;
  final sequence=<int>[];
  int input=0,completed=0;
  bool lost=false;
  VipSequence(this.random){sequence.addAll([random.nextInt(6),random.nextInt(6)]);}
  bool get won=>completed>=9;
  bool get ended=>lost||won;
  bool choose(int cell){
    if(ended||input>=sequence.length||cell<0||cell>=6)return false;
    if(sequence[input]!=cell){lost=true;return false;}
    input++;
    if(input==sequence.length)completed++;
    return true;
  }
  bool get roundComplete=>input==sequence.length&&!lost;
  void next(){
    if(!roundComplete||ended)return;
    sequence.add(random.nextInt(6));input=0;
  }
}
