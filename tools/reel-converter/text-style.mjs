// Local video text rendering, with Arabic/English shaping via Canvas 2D.
const clamp=(n,a=0,b=1)=>Math.max(a,Math.min(b,n));
const styleIds=['classic','gold','outline','neon','box','shadow'];
const fonts={sans:'Arial, "Noto Sans Arabic", sans-serif',serif:'Georgia, "Noto Naskh Arabic", serif',mono:'monospace, sans-serif'};
const positions=['top','center','bottom'];
const animations=['none','fade','slide','pop'];
const colors=['#ffffff','#e5c477','#ff638f','#6ef2ff','#101010'];
export function parseTextStyle(value){
  if(value==null||value==='')return null;
  if(typeof value!=='string'||value.length>2000)throw new Error('إعدادات النص غير صالحة.');
  let o;try{o=JSON.parse(value);}catch(_){throw new Error('إعدادات النص غير صالحة.');}
  if(!o||typeof o.text!=='string'||o.text.length>120||
    !styleIds.includes(o.style)||!Object.prototype.hasOwnProperty.call(fonts,o.font)||!positions.includes(o.position)||
    !animations.includes(o.animation)||!colors.includes(o.color)||!Number.isFinite(o.size)||o.size<.045||o.size>.12)
    throw new Error('إعدادات النص غير صالحة.');
  const text=o.text.replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g,'').trim();
  return text?{...o,text}:null;
}
function linesFor(ctx,text,maxWidth){
  const lines=[];
  for(const para of text.split(/\r?\n/)){
    let line='';
    for(const word of para.split(/\s+/).filter(Boolean)){
      const candidate=line?line+' '+word:word;
      if(ctx.measureText(candidate).width<=maxWidth){line=candidate;continue;}
      if(line){lines.push(line);line='';}
      // A single long word can still wrap without exceeding the safe area.
      for(const ch of Array.from(word)){
        if(line&&ctx.measureText(line+ch).width>maxWidth){lines.push(line);line=ch;}
        else line+=ch;
      }
    }
    lines.push(line||' ');
  }
  if(lines.length>4){
    const cropped=lines.slice(0,4);let last=cropped[3];
    while(last.length&&ctx.measureText(last+'…').width>maxWidth)last=last.slice(0,-1);
    cropped[3]=last+'…';return cropped;
  }
  return lines;
}
export function createTextRenderer(ctx,w,h,text){
  if(!text)return()=>{};
  const px=Math.max(12,Math.round(Math.min(w,h)*text.size)),lineH=px*1.28,
    font='700 '+px+'px '+fonts[text.font];
  ctx.save();ctx.font=font;const lines=linesFor(ctx,text.text,w*.84);ctx.restore();
  const bh=lines.length*lineH,maxW=w*.88;
  const y0=text.position==='top'?h*.11+bh/2:text.position==='bottom'?h*.89-bh/2:h*.5;
  return (t,total)=>{
    const intro=clamp(t/Math.min(.38,total*.3)),outro=clamp((total-t)/Math.min(.3,total*.2));
    let opacity=1,scale=1,dy=0;
    if(text.animation==='fade')opacity=Math.min(intro,outro);
    if(text.animation==='slide'){opacity=intro;dy=(1-intro)*h*.09;}
    if(text.animation==='pop'){opacity=intro;scale=.75+.25*intro+.10*Math.sin(Math.PI*intro);}
    ctx.save();ctx.translate(w/2,clamp(y0,bh/2+8,h-bh/2-8)+dy);ctx.scale(scale,scale);
    ctx.globalAlpha=opacity;ctx.font=font;ctx.textAlign='center';ctx.textBaseline='middle';
    ctx.lineJoin='round';ctx.miterLimit=2;
    if(text.style==='box'){
      ctx.fillStyle='rgba(9,5,12,.78)';
      ctx.fillRect(-maxW/2,-bh/2-px*.22,maxW,bh+px*.44);
    }
    for(let i=0;i<lines.length;i++){
      const line=lines[i],y=(i-(lines.length-1)/2)*lineH;
      if('direction' in ctx)ctx.direction=/[\u0590-\u08ff]/.test(line)?'rtl':'ltr';
      ctx.fillStyle=text.color;
      ctx.shadowColor='rgba(0,0,0,.85)';ctx.shadowBlur=text.style==='shadow'?px*.28:px*.10;
      ctx.shadowOffsetY=text.style==='shadow'?px*.12:1;
      if(text.style==='gold'){
        const gradient=ctx.createLinearGradient(0,y-px/2,0,y+px/2);gradient.addColorStop(0,'#fff4c6');gradient.addColorStop(.48,text.color);gradient.addColorStop(1,'#9c6a15');ctx.fillStyle=gradient;
      }
      if(text.style==='outline'||text.style==='gold'){
        ctx.strokeStyle=text.color==='#101010'?'#ffffff':'#160b11';ctx.lineWidth=Math.max(2,px*.12);ctx.strokeText(line,0,y,maxW);
      }
      if(text.style==='neon'){ctx.shadowColor=text.color;ctx.shadowBlur=px*.45;ctx.shadowOffsetY=0;}
      ctx.fillText(line,0,y,maxW);
    }
    ctx.restore();
  };
}
