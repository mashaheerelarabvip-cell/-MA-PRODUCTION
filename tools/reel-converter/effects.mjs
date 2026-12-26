// Original animated effects, rendered into the exported video locally.
// Meshes are rotated and perspective-projected in three dimensions.
export const EFFECT_IDS = ['none','gold','diamond','crown','neon'];
const TAU = Math.PI * 2;
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo,v));

function rotate([x,y,z], yaw, pitch) {
  const cy=Math.cos(yaw), sy=Math.sin(yaw), cp=Math.cos(pitch), sp=Math.sin(pitch);
  const a=x*cy+z*sy, b=-x*sy+z*cy;
  return [a,y*cp-b*sp,y*sp+b*cp];
}
function project(p, cx, cy, size) {
  const k=3.4/(3.4-p[2]);
  return [cx+p[0]*size*k,cy+p[1]*size*k,p[2]];
}
function face(ctx, pts, fill, stroke) {
  ctx.beginPath(); ctx.moveTo(pts[0][0],pts[0][1]);
  for (const p of pts.slice(1)) ctx.lineTo(p[0],p[1]);
  ctx.closePath(); ctx.fillStyle=fill; ctx.fill();
  if(stroke) {ctx.strokeStyle=stroke;ctx.stroke();}
}
function mesh(ctx, vertices, faces, colors, cx, cy, size, yaw, pitch) {
  const points=vertices.map(p=>project(rotate(p,yaw,pitch),cx,cy,size));
  const sorted=faces.map((ids,i)=>({ids,i,z:ids.reduce((sum,id)=>sum+points[id][2],0)/ids.length}))
    .sort((a,b)=>a.z-b.z);
  for(const {ids,i} of sorted) {
    face(ctx, ids.map(id=>points[id]), colors[i%colors.length], 'rgba(255,255,255,.19)');
  }
}
function gem(ctx,cx,cy,size,yaw,pitch) {
  const vertices=[[0,-1,0],[0,1,0]];
  for(let i=0;i<6;i++) vertices.push([Math.cos(i*TAU/6)*.83,0,Math.sin(i*TAU/6)*.83]);
  const faces=[];
  for(let i=0;i<6;i++){const a=2+i,b=2+(i+1)%6;faces.push([0,a,b],[1,b,a]);}
  mesh(ctx,vertices,faces,['#d5fdff','#6cd5fc','#238fc5','#dff9ff','#99b7ff','#496bc8'],
    cx,cy,size,yaw,pitch);
}
function crown(ctx,cx,cy,size,yaw,pitch) {
  const vertices=[], faces=[], n=12;
  for(let i=0;i<n;i++){
    const a=i*TAU/n;
    vertices.push([Math.cos(a)*.90,.42,Math.sin(a)*.55]);
    vertices.push([Math.cos(a)*1.05,i%2===0?-.92:-.25,Math.sin(a)*.65]);
  }
  for(let i=0;i<n;i++) {
    const j=(i+1)%n;faces.push([2*i,2*j,2*j+1,2*i+1]);
  }
  mesh(ctx,vertices,faces,['#c68520','#ffd579','#f4b844','#fff2b4','#ad6514','#ffe78c'],
    cx,cy,size,yaw,pitch);
  const stone=project(rotate([0,-.15,.66],yaw,pitch),cx,cy,size);
  gem(ctx,stone[0],stone[1],size*.17,yaw,0);
}
function sparkle(ctx,x,y,r,phase,alpha) {
  ctx.save();ctx.globalAlpha*=alpha;ctx.translate(x,y);ctx.rotate(phase*.3);
  ctx.fillStyle='#fff5cf';ctx.shadowColor='#ffc95c';ctx.shadowBlur=Math.max(2,r*.8);
  ctx.beginPath();
  for(let i=0;i<8;i++){
    const a=i*Math.PI/4, radius=i%2?r*.23:r;
    const px=Math.cos(a)*radius,py=Math.sin(a)*radius;
    if(i===0)ctx.moveTo(px,py);else ctx.lineTo(px,py);
  }
  ctx.closePath();ctx.fill();ctx.restore();
}
function gold(ctx,w,h,t,power,small=false) {
  const n=small?12:25, size=Math.min(w,h);
  for(let i=0;i<n;i++){
    const a=(i/n)*TAU+t*(i%2?.22:-.15);
    const z=Math.sin(a*2+i*.7)*.9;
    const k=3.4/(3.4-z);
    const x=w/2+Math.cos(a)*w*.455*k;
    const y=h/2+Math.sin(a)*h*.445*k;
    const r=size*(.009+(i%4)*.0035)*k;
    const light=.55+.4*Math.sin(t*2+i*.9);
    sparkle(ctx,x,y,r,a,clamp(light,.15,.95)*power);
  }
}
function diamonds(ctx,w,h,t,power) {
  const size=Math.min(w,h);
  for(let i=0;i<9;i++){
    const side=i%2===0?-1:1;
    const depth=Math.sin(i*1.64+t*.55)*.8;
    const k=3.4/(3.4-depth);
    const y=((i*.229+t*(.105+(i%3)*.018))%1.18-.09)*h;
    const x=w*(.5+side*(.36+.045*Math.sin(t*.73+i)));
    ctx.save();ctx.globalAlpha*=power*(.72+.15*k);
    gem(ctx,x,y,size*(.043+.012*(i%3))*k,t*.9+i*.56,Math.sin(t*.47+i)*.45);
    ctx.restore();
  }
}
function neon(ctx,w,h,t,power) {
  const colors=['#70e8ff','#dc76ff','#ffb84d'];
  for(let ring=0;ring<3;ring++){
    ctx.save();ctx.globalAlpha*=power*.72;
    ctx.strokeStyle=colors[ring];ctx.lineWidth=Math.max(2,Math.min(w,h)*.005);
    ctx.shadowColor=colors[ring];ctx.shadowBlur=Math.min(w,h)*.014;
    ctx.beginPath();
    for(let i=0;i<=96;i++){
      const a=i*TAU/96, tilt=t*.17+ring*.7;
      const z=Math.sin(a+tilt)*.62;
      const k=3.4/(3.4-z);
      const x=w*.5+Math.cos(a+ring*.13)*w*(.43+ring*.022)*k;
      const y=h*.5+Math.sin(a)*h*(.43+ring*.018)*Math.cos(tilt*.45)*k;
      if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);
    }
    ctx.stroke();ctx.restore();
  }
}

// Called for each decoded/geometry-corrected frame by Mediabunny.
export function makeEffectProcessor(id,strength,w,h) {
  if(!EFFECT_IDS.includes(id)||id==='none') throw new Error('تأثير فيديو غير صالح.');
  if(typeof OffscreenCanvas==='undefined') throw new Error('التأثيرات ثلاثية الأبعاد غير مدعومة في هذا المتصفح.');
  const canvas=new OffscreenCanvas(w,h);
  const ctx=canvas.getContext('2d',{alpha:false});
  if(!ctx) throw new Error('تعذر تشغيل مؤثرات الفيديو على هذا الجهاز.');
  const power=clamp(strength,.1,1);
  return sample=>{
    ctx.setTransform(1,0,0,1,0,0);ctx.globalAlpha=1;
    ctx.fillStyle='#000';ctx.fillRect(0,0,w,h);
    sample.draw(ctx,0,0,w,h);
    const t=Number.isFinite(sample.timestamp)?sample.timestamp:0;
    if(id==='gold') gold(ctx,w,h,t,power);
    else if(id==='diamond') diamonds(ctx,w,h,t,power);
    else if(id==='crown'){
      ctx.save();ctx.globalAlpha=power;
      const s=Math.min(w,h)*.125;
      crown(ctx,w*.22,h*.14+Math.sin(t*.7)*s*.09,s,Math.sin(t*.75)*.7,-.16);
      ctx.restore(); gold(ctx,w,h,t,power*.72,true);
    } else if(id==='neon') neon(ctx,w,h,t,power);
    return canvas;
  };
}
