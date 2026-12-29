// Local, bounded timeline rendering. All frames and audio stay in the browser.
import { Input, BufferSource, Output, BufferTarget, Mp4OutputFormat, CanvasSink, CanvasSource,
  AudioSampleSink, AudioSampleSource, AudioSample, Quality, MP4, QTFF, ALL_FORMATS, canEncodeAudio } from 'mediabunny';
import { registerAacEncoder } from '@mediabunny/aac-encoder';
import { MAX_INPUT, MAX_OUTPUT } from './convert.mjs';
import { parseTextStyle,createTextRenderer } from './text-style.mjs';

export const TRANSITIONS = ['none','fade','zoom','flash','spin','glitch','slide','blur'];
export const SOUNDS = ['none','whoosh','pop','spark'];
const FPS=24, RATE=48000, MAX_DURATION=60;
const fail=message=>{throw new Error(message);};
const clamp=(n,a=0,b=1)=>Math.max(a,Math.min(b,n));
const ease=p=>p*p*(3-2*p);

// These are original, non-musical notification/transition sound effects.
function soundAt(name,t,length,index) {
  if(name==='none'||t<0||t>=length)return 0;
  const p=t/length, e=Math.sin(Math.PI*p)**2;
  // Deterministic pseudorandom noise; no external audio assets.
  const n=Math.sin(index*127.1+311.7)*43758.5453;
  const noise=2*(n-Math.floor(n))-1;
  if(name==='whoosh')return .20*e*(.7*noise+.3*Math.sin(2*Math.PI*(140*t+450*t*t)));
  if(name==='pop')return .25*Math.sin(2*Math.PI*(230*t-125*t*t))*Math.exp(-12*t)*Math.min(1,t/.015);
  return .16*e*Math.sin(2*Math.PI*(1150*t+480*t*t))*Math.exp(-2*p);
}

export function drawTransition(ctx,a,b,w,h,id,p) {
  p=clamp(p); const q=ease(p);
  ctx.save();
  ctx.fillStyle='#000';ctx.fillRect(0,0,w,h);
  const draw=(image,alpha=1,x=0,y=0,dw=w,dh=h)=>{
    if(!image||alpha<=0)return;
    ctx.globalAlpha=clamp(alpha);ctx.drawImage(image,x,y,dw,dh);ctx.globalAlpha=1;
  };
  if(id==='none'){draw(b||a);ctx.restore();return;}
  if(id==='slide'){
    draw(a,1,-q*w,0);draw(b,1,(1-q)*w,0);
  } else if(id==='zoom'){
    const z=1+.24*q,z2=1+.24*(1-q);
    draw(a,1,(w-w*z)/2,(h-h*z)/2,w*z,h*z);
    draw(b,q,(w-w*z2)/2,(h-h*z2)/2,w*z2,h*z2);
  } else if(id==='spin'){
    const img=q<.5?a:b,k=Math.max(.015,Math.abs(Math.cos(Math.PI*q)));
    ctx.save();ctx.translate(w/2,h/2);ctx.rotate(Math.sin(Math.PI*q)*.14*(q<.5?1:-1));
    draw(img,1,-w*k/2,-h/2,w*k,h);ctx.restore();
  } else if(id==='glitch'){
    draw(a);draw(b,q);
    const shift=Math.sin(Math.PI*q)*w*.10;
    for(let i=0;i<7;i++){
      const y=Math.floor(i*h/7), sh=Math.ceil(h/7), image=(i%2===0&&q<.72)?a:b;
      if(image){ctx.globalAlpha=.7*Math.sin(Math.PI*q);ctx.drawImage(image,0,y,w,Math.min(sh,h-y),i%2?shift:-shift,y,w,Math.min(sh,h-y));}
    }
    ctx.globalAlpha=1;
  } else if(id==='blur'){
    const blur=Math.sin(Math.PI*q)*Math.max(2,w*.025);
    if('filter' in ctx){
      ctx.filter='blur('+blur+'px)';draw(a);draw(b,q);ctx.filter='none';
    } else {
      // Portable soft-focus fallback if canvas filter isn't supported.
      const dx=blur*.7;draw(a);draw(b,q);
      draw(b,.15*Math.sin(Math.PI*q),dx,0);
      draw(a,.15*Math.sin(Math.PI*q),-dx,0);
    }
  } else {
    draw(a);draw(b,q);
    if(id==='flash'){
      ctx.fillStyle='rgba(255,255,255,'+(.65*Math.sin(Math.PI*q)**8)+')';ctx.fillRect(0,0,w,h);
    }
  }
  ctx.restore();
}

async function describe(bytes,inputs) {
  if(!(bytes instanceof Uint8Array)||bytes.length<1||bytes.length>MAX_INPUT)fail('اختر فيديو MOV أو MP4 لا يزيد عن 50 MB.');
  const input=new Input({source:new BufferSource(bytes),formats:[MP4,QTFF]});inputs.push(input);
  const video=await input.getPrimaryVideoTrack(),audio=await input.getPrimaryAudioTrack();
  if(!video||!(await video.canDecode()))fail('تعذر قراءة أحد مقاطع الفيديو على هذا المتصفح.');
  const start=Math.max(0,await video.getFirstTimestamp()),end=await video.computeDuration();
  if(!Number.isFinite(end-start)||end<=start)fail('تعذر قراءة مدة الفيديو.');
  const frames=Math.max(1,Math.round((end-start)*FPS));
  return {video,audio,start,frames,duration:frames/FPS};
}

async function blendAudio(track,start,duration,offset,pcm,gain,speed=1) {
  if(!track)return;
  if(!(await track.canDecode()))fail('تعذر قراءة الصوت الأصلي. جرّب ملفاً صوتياً مدعوماً.');
  const sink=new AudioSampleSink(track);
  const end=start+duration;
  // Read from initial packet so that a sample spanning the clip start is not lost.
  for await(const sample of sink.samples(start>.3?start-.25:undefined,end)){
    try{
      const count=sample.numberOfFrames,rate=sample.sampleRate,channels=sample.numberOfChannels;
      const left=new Float32Array(count),right=channels>1?new Float32Array(count):left;
      sample.copyTo(left,{planeIndex:0,format:'f32-planar'});
      if(channels>1)sample.copyTo(right,{planeIndex:1,format:'f32-planar'});
      const at=sample.timestamp-start,first=Math.max(0,Math.round(at*RATE/speed));
      const last=Math.min(Math.round(duration*RATE/speed),Math.round((at+count/rate)*RATE/speed));
      const base=Math.round(offset*RATE);
      for(let i=first;i<last;i++){
        const pos=clamp((i/RATE*speed-at)*rate,0,count-1),j=Math.floor(pos),k=Math.min(count-1,j+1),f=pos-j;
        const dst=(base+i)*2;
        if(dst<0||dst+1>=pcm.length)continue;
        const g=gain(i/RATE);
        pcm[dst]+=(left[j]*(1-f)+left[k]*f)*g;
        pcm[dst+1]+=(right[j]*(1-f)+right[k]*f)*g;
      }
    }finally{sample.close();}
  }
}


// A short onset-energy analysis of the actual chosen music, rather than a
// guessed BPM. Pick a local percussive peak close to the center of the cut.
export function estimateCutBeat(pcm,min,max,preferred) {
  const hop=Math.round(RATE*.02),n=Math.floor(pcm.length/(2*hop));
  const energy=[];
  for(let j=0;j<n;j++){
    let e=0;for(let i=j*hop;i<(j+1)*hop;i++){const l=pcm[2*i],r=pcm[2*i+1];e+=(l*l+r*r)/2;}
    energy.push(Math.sqrt(e/hop));
  }
  const onset=energy.map((e,j)=>Math.max(0,e-(energy[Math.max(0,j-1)]*.65+energy[Math.max(0,j-4)]*.35)));
  const lo=Math.max(1,Math.ceil(min*RATE/hop)),hi=Math.min(n-2,Math.floor(max*RATE/hop));
  if(lo>hi)return clamp(preferred,min,max);
  const peak=Math.max(0,...onset.slice(lo,hi+1));
  if(peak<.001)return clamp(preferred,min,max);
  let best=-Infinity,at=preferred;
  for(let j=lo;j<=hi;j++){
    if(onset[j]<peak*.2||onset[j]<onset[j-1]||onset[j]<onset[j+1])continue;
    const time=j*hop/RATE,score=onset[j]/peak-.40*Math.abs(time-preferred)/Math.max(.2,max-min);
    if(score>best){best=score;at=time;}
  }
  return clamp(at,min,max);
}


// Plan a cut on each beat-like energy peak while honoring source lengths.
// Clip slots are bounded so there can never be three simultaneously active decoders.
export function planAutoCut(clips,musicFrames,seconds,transition,pcm){
  const shortest=Math.min(...clips.map(c=>c.frames));
  if(shortest<FPS/2)fail('كل مقطع AutoCut يجب أن يكون نصف ثانية على الأقل.');
  const overlap=transition==='none'?0:Math.max(0,Math.min(Math.round(seconds*FPS),Math.floor(shortest/3),Math.floor(musicFrames/(clips.length*3))));
  const half=Math.floor(overlap/2),tail=overlap-half;
  const caps=clips.map((c,i)=>c.frames-(i>0?half:0)-(i<clips.length-1?tail:0));
  const minimum=Math.max(1,overlap+1);
  const totalFrames=Math.min(musicFrames,caps.reduce((a,b)=>a+b,0));
  if(totalFrames<Math.max(FPS*2,minimum*clips.length)||caps.some(c=>c<minimum))
    fail('المقاطع أو الموسيقى قصيرة جداً. اختر مقاطع أطول أو انتقالاً أقصر.');
  let boundary=0;
  for(let i=0;i<clips.length;i++){
    const remaining=clips.length-i-1;
    const maxRest=caps.slice(i+1).reduce((a,b)=>a+b,0);
    const lo=Math.max(boundary+minimum,totalFrames-maxRest);
    const hi=Math.min(boundary+caps[i],totalFrames-minimum*remaining);
    const next=remaining===0?totalFrames:clamp(Math.round(estimateCutBeat(pcm,lo/FPS,hi/FPS,(boundary+(totalFrames-boundary)/(remaining+1))/FPS)*FPS),lo,hi);
    const head=i>0?half:0,end=i<clips.length-1?tail:0;
    clips[i].offset=boundary-head;clips[i].frames=next-boundary+head+end;clips[i].duration=clips[i].frames/FPS;
    boundary=next;
  }
  return {overlap,totalFrames};
}

export async function editReelTimeline(first,second,progress=()=>{},transition='fade',seconds=.6,sound='none',music=null,musicVolume=.3,autoCut=false,textStyle=null,extras=[],musicStart=0) {
  const text=parseTextStyle(textStyle);
  if(!Number.isFinite(musicStart)||musicStart<0||musicStart>900)fail('موضع بداية الصوت غير صالح.');
  if(!Array.isArray(extras)||extras.length>3||(!autoCut&&extras.length)||(!second&&extras.length))fail('AutoCut يدعم 2 إلى 5 مقاطع.');
  if(!TRANSITIONS.includes(transition)||!SOUNDS.includes(sound)||!Number.isFinite(seconds)||seconds<.3||seconds>1.5||!Number.isFinite(musicVolume)||musicVolume<0||musicVolume>1)fail('إعدادات الانتقال غير صالحة.');
  if(typeof OffscreenCanvas==='undefined'||typeof VideoEncoder==='undefined'||typeof VideoDecoder==='undefined')fail('هذا المتصفح لا يدعم تحرير الانتقالات. يمكنك نشر الفيديو الأصلي.');
  const inputs=[];
  let output;
  try {
    const a=await describe(first,inputs),b=second?await describe(second,inputs):null;
    const clips=b?[a,b]:[a];
    for(const raw of extras)clips.push(await describe(raw,inputs));
    let overlap=transition==='none'?0:Math.max(1,Math.min(Math.round(seconds*FPS),Math.floor(a.frames/2),b?Math.floor(b.frames/2):Infinity));
    a.offset=0;if(b)b.offset=a.frames-overlap;
    let totalFrames=b?b.offset+b.frames:a.frames,total=totalFrames/FPS;
    let additional=null, additionalStart=0, additionalRemaining=0;
    if(music){
      if(!(music instanceof Uint8Array)||music.length<1||music.length>20*1024*1024)fail('اختر ملفاً صوتياً حتى 20 MB.');
      const input=new Input({source:new BufferSource(music),formats:ALL_FORMATS});inputs.push(input);
      additional=await input.getPrimaryAudioTrack();
      if(!additional)fail('لم يتم العثور على صوت صالح في الملف.');
      additionalStart=Math.max(0,await additional.getFirstTimestamp())+musicStart;
      additionalRemaining=Math.max(0,await additional.computeDuration()-additionalStart);
      if(additionalRemaining<.05)fail('اختر بداية أقرب للصوت.');
    }
    if(autoCut){
      if(!b||!additional)fail('AutoCut يحتاج مقطعين على الأقل وملف موسيقى.');
      const mStart=additionalStart;
      const mDuration=Math.min(8,additionalRemaining);
      if(mDuration<2)fail('اختر موسيقى مدتها ثانيتان على الأقل.');
      const pcm=new Float32Array(Math.round(mDuration*RATE)*2);
      await blendAudio(additional,mStart,mDuration,0,pcm,()=>1);
      const plan=planAutoCut(clips,Math.floor(mDuration*FPS),seconds,transition,pcm);
      overlap=plan.overlap;totalFrames=plan.totalFrames;total=totalFrames/FPS;
    }
    if(total>MAX_DURATION)fail('الانتقالات تدعم مدة نهائية حتى دقيقة واحدة. اختر مقاطع أقصر.');
    const hasAudio=!!(clips.some(c=>c.audio)||additional||sound!=='none');
    if(hasAudio&&!(await canEncodeAudio('aac')))registerAacEncoder();
    const vw=await a.video.getDisplayWidth(),vh=await a.video.getDisplayHeight(),scale=Math.min(1,720/Math.max(vw,vh));
    const w=Math.max(2,2*Math.floor(vw*scale/2)),h=Math.max(2,2*Math.floor(vh*scale/2));
    const bitrate=Math.min(2500000,Math.floor(MAX_OUTPUT*8*.68/total)-(hasAudio?128000:0));
    if(bitrate<100000)fail('المدة طويلة بالنسبة لحد 6 MB. اختر مقاطع أقصر.');
    const canvas=new OffscreenCanvas(w,h),ctx=canvas.getContext('2d',{alpha:false});
    if(!ctx)fail('تعذر تشغيل محرّر الانتقالات في هذا المتصفح.');
    const renderText=createTextRenderer(ctx,w,h,text);
    const target=new BufferTarget();output=new Output({format:new Mp4OutputFormat(),target});
    const v=new CanvasSource(canvas,{codec:'avc',quality:new Quality({bitrate,bitrateMode:'constant'})});
    output.addVideoTrack(v,{frameRate:FPS});
    const audio=hasAudio?new AudioSampleSource({codec:'aac',quality:new Quality({bitrate:96000})}):null;
    if(audio)output.addAudioTrack(audio);
    await output.start();progress(.05);
    const iterator=c=>new CanvasSink(c.video,{width:w,height:h,fit:'contain',poolSize:2}).canvasesAtTimestamps(
      Array.from({length:c.frames},(_,i)=>c.start+Math.min(i/FPS, Math.max(0,(c.frames-1)/FPS))));
    const iterators=new Map();
    // Iterate a decoder only while its clip is active. Even with 5 clips,
    // at most two video decoders operate at a transition.
    try {
      for(let i=0;i<totalFrames;i++){
        const active=[];
        for(let j=0;j<clips.length;j++){
          const c=clips[j];
          if(i<c.offset)continue;
          if(i>=c.offset+c.frames){
            if(iterators.has(j)){await iterators.get(j).return();iterators.delete(j);}
            continue;
          }
          if(!iterators.has(j))iterators.set(j,iterator(c));
          const frame=(await iterators.get(j).next()).value?.canvas;
          if(!frame)fail('تعذر فك أحد إطارات المقطع '+(j+1)+'.');
          active.push({frame,clip:c});
        }
        if(active.length===2&&overlap>0){
          drawTransition(ctx,active[0].frame,active[1].frame,w,h,transition,(i-active[1].clip.offset)/Math.max(1,overlap-1));
        }else if(clips.length===1&&overlap>0&&i<overlap){
          drawTransition(ctx,null,active[0]?.frame,w,h,transition,i/Math.max(1,overlap-1));
        }else if(active.length===1)drawTransition(ctx,null,active[0].frame,w,h,'none',1);
        else fail('تعذر ترتيب إطارات المونتاج.');
        renderText(i/FPS,total);
        await v.add(i/FPS,1/FPS);
        if(i%8===0)progress(.05+.65*i/totalFrames);
      }
    } finally {for(const it of iterators.values())await it.return();}
    v.close();progress(.70);
    if(audio){
      const pcm=new Float32Array(Math.round(total*RATE)*2),fade=overlap/FPS;
      const originalGain=additional?1-musicVolume*.55:1;
      for(let i=0;i<clips.length;i++){
        const c=clips[i];
        await blendAudio(c.audio,c.start,c.duration,c.offset/FPS,pcm,t=>originalGain*
          (i>0&&fade>0?clamp(t/fade):1)*(i<clips.length-1&&fade>0?clamp((c.duration-t)/fade):1));
      }
      if(additional){
        await blendAudio(additional,additionalStart,Math.min(total,additionalRemaining),0,pcm,()=>musicVolume);
      }
      if(sound!=='none'){
        const points=clips.length>1?clips.slice(1).map(c=>c.offset/FPS):[0];
        const length=Math.max(.3,fade),count=Math.round(length*RATE);
        for(const at of points){
          const firstFrame=Math.round(at*RATE);
          for(let i=0;i<count&&2*(firstFrame+i)+1<pcm.length;i++){
            const x=soundAt(sound,i/RATE,length,i),dst=2*(firstFrame+i);
            pcm[dst]+=x;pcm[dst+1]+=x;
          }
        }
      }
      // Limit rather than wrapping clipped audio. Chunking ensures backpressure.
      for(let i=0;i<pcm.length;i+=RATE*2){
        const block=pcm.subarray(i,Math.min(i+RATE*2,pcm.length));
        for(let k=0;k<block.length;k++)block[k]=clamp(block[k],-1,1);
        const sample=new AudioSample({data:block,format:'f32',numberOfChannels:2,sampleRate:RATE,timestamp:i/(RATE*2)});
        try{await audio.add(sample);}finally{sample.close();}
        progress(.78+.18*i/pcm.length);
      }
      audio.close();
    }
    await output.finalize();
    const bytes=new Uint8Array(target.buffer);
    if(bytes.length<16||bytes.length>MAX_OUTPUT)fail('الناتج أكبر من 6 MB. اختر مقاطع أقصر.');
    const check=new Input({source:new BufferSource(bytes),formats:[MP4]});inputs.push(check);
    const cv=await check.getPrimaryVideoTrack(),ca=await check.getPrimaryAudioTrack();
    if(!cv||await cv.getCodec()!=='avc'||await cv.getDisplayWidth()!==w||await cv.getDisplayHeight()!==h||(hasAudio&&(!ca||await ca.getCodec()!=='aac'))||Math.abs(await check.computeDuration()-total)>.35)fail('تعذر حفظ الفيديو والصوت بشكل صالح.');
    progress(1);return bytes;
  }catch(e){
    if(output&&output.state!=='finalized'&&output.state!=='canceled'){try{await output.cancel();}catch(_){}}
    throw e;
  }finally{for(const input of inputs)input.dispose();}
}


// Convert a still into a silent, three-second MP4 so it can share the same
// validated AutoCut timeline, without a server upload.
export async function stillToReelVideo(bytes,progress=()=>{}){
  if(!(bytes instanceof Uint8Array)||bytes.length<1||bytes.length>8*1024*1024)
    fail('اختر صورة JPEG أو PNG أو WebP لا تتجاوز 8 MB.');
  if(typeof createImageBitmap==='undefined'||typeof OffscreenCanvas==='undefined'||typeof VideoEncoder==='undefined')
    fail('هذا المتصفح لا يدعم تحويل الصور إلى فيديو.');
  let bitmap,output;
  try{
    bitmap=await createImageBitmap(new Blob([bytes]));
    if(!bitmap.width||!bitmap.height)fail('تعذر قراءة الصورة.');
    const scale=Math.min(1,720/Math.max(bitmap.width,bitmap.height));
    const w=Math.max(2,2*Math.floor(bitmap.width*scale/2)),h=Math.max(2,2*Math.floor(bitmap.height*scale/2));
    const canvas=new OffscreenCanvas(w,h),ctx=canvas.getContext('2d',{alpha:false});
    if(!ctx)fail('تعذر تجهيز الصورة.');
    ctx.fillStyle='#000';ctx.fillRect(0,0,w,h);ctx.drawImage(bitmap,0,0,w,h);
    const target=new BufferTarget();output=new Output({format:new Mp4OutputFormat(),target});
    const video=new CanvasSource(canvas,{codec:'avc',quality:new Quality({bitrate:600000,bitrateMode:'constant'})});
    output.addVideoTrack(video,{frameRate:FPS});await output.start();
    for(let i=0;i<3*FPS;i++){
      await video.add(i/FPS,1/FPS);if(i%8===0)progress(i/(3*FPS));
    }
    video.close();await output.finalize();
    const result=new Uint8Array(target.buffer);
    if(result.length<16||result.length>MAX_OUTPUT)fail('تعذر تجهيز الصورة ضمن حد 6 MB.');
    progress(1);return result;
  }catch(e){
    if(output&&output.state!=='finalized'&&output.state!=='canceled'){try{await output.cancel();}catch(_){}}
    throw e;
  }finally{bitmap?.close();}
}


// Manual edits are baked into MP4 frames/audio rather than saved as a UI-only preset.
// The original clip remains intact until the user accepts the rendered result.
const EDIT_SPEEDS=[.5,.75,1,1.25,1.5,2], EDIT_STICKERS=['none','star','heart','crown','sparkles'];
function manualOptions(raw){
  let o;try{o=typeof raw==='string'?JSON.parse(raw):raw;}catch{fail('إعدادات تعديل الفيديو غير صالحة.');}
  if(!o||!Number.isFinite(o.start)||!Number.isFinite(o.end)||o.start<0||o.end<=o.start||
    o.end-o.start>120.1||!EDIT_SPEEDS.includes(o.speed)||![0,90,180,270].includes(o.rotation)||
    !Number.isFinite(o.zoom)||o.zoom<1||o.zoom>2||typeof o.mirror!=='boolean'||
    !Number.isFinite(o.volume)||o.volume<0||o.volume>1||!EDIT_STICKERS.includes(o.sticker)||
    !['top','center','bottom'].includes(o.position)||!['none','pulse','float'].includes(o.motion))
    fail('إعدادات تعديل الفيديو غير صالحة.');
  return o;
}
function drawStar(ctx,x,y,r,inner,points){
  ctx.beginPath();
  for(let i=0;i<points*2;i++){
    const a=-Math.PI/2+i*Math.PI/points,rr=i%2?inner:r,px=x+Math.cos(a)*rr,py=y+Math.sin(a)*rr;
    i===0?ctx.moveTo(px,py):ctx.lineTo(px,py);
  }
  ctx.closePath();ctx.fill();ctx.stroke();
}
function drawManualSticker(ctx,w,h,o,time){
  if(o.sticker==='none')return;
  const size=Math.min(w,h)*.18, cy=h*(o.position==='top'?.22:o.position==='bottom'?.78:.5);
  const offset=o.motion==='float'?Math.sin(time*2*Math.PI/1.7)*size*.22:0;
  const scale=o.motion==='pulse'?1+.18*Math.sin(time*2*Math.PI/.9):1;
  ctx.save();ctx.translate(w/2,cy+offset);ctx.scale(size*scale,size*scale);
  ctx.lineWidth=.035;ctx.strokeStyle='#fff1c4';ctx.shadowColor='rgba(0,0,0,.75)';ctx.shadowBlur=size*.14;
  if(o.sticker==='heart'){
    ctx.fillStyle='#ff3c78';ctx.beginPath();ctx.moveTo(0,.48);
    ctx.bezierCurveTo(-.9,-.05,-.67,-.82,0,-.37);ctx.bezierCurveTo(.67,-.82,.9,-.05,0,.48);
    ctx.closePath();ctx.fill();ctx.stroke();
  }else if(o.sticker==='crown'){
    ctx.fillStyle='#ffd45b';ctx.beginPath();ctx.moveTo(-.55,.25);ctx.lineTo(-.68,-.36);ctx.lineTo(-.23,-.05);
    ctx.lineTo(0,-.53);ctx.lineTo(.23,-.05);ctx.lineTo(.68,-.36);ctx.lineTo(.55,.25);ctx.closePath();ctx.fill();ctx.stroke();
    ctx.fillRect(-.55,.31,1.1,.12);
  }else if(o.sticker==='sparkles'){
    ctx.fillStyle='#ffe56d';drawStar(ctx,-.18,0,.50,.13,4);drawStar(ctx,.37,-.28,.27,.07,4);drawStar(ctx,.37,.33,.18,.05,4);
  }else{
    ctx.fillStyle='#ffc83d';drawStar(ctx,0,0,.57,.25,5);
  }
  ctx.restore();
}
export async function editManualVideo(first,raw,progress=()=>{}){
  const o=manualOptions(raw);
  if(typeof OffscreenCanvas==='undefined'||typeof VideoEncoder==='undefined'||typeof VideoDecoder==='undefined')
    fail('هذا المتصفح لا يدعم محرّر الفيديو. حدّث المتصفح أو اختر جهازاً آخر.');
  const inputs=[];let output;
  try{
    const c=await describe(first,inputs);
    const sourceDuration=Math.max(0,await c.video.computeDuration()-c.start);
    const end=Math.min(o.end,sourceDuration),length=end-o.start;
    if(length<.24||o.end>sourceDuration+.4)fail('حدد جزءاً صالحاً من الفيديو.');
    const frames=Math.max(1,Math.round(length/o.speed*FPS)),total=frames/FPS;
    if(total<.12||total>MAX_DURATION)fail('اختر جزءاً يعطي فيديو نهائياً لا يتجاوز دقيقة واحدة.');
    const vw=await c.video.getDisplayWidth(),vh=await c.video.getDisplayHeight(),scale=Math.min(1,720/Math.max(vw,vh));
    const sw=Math.max(2,2*Math.floor(vw*scale/2)),sh=Math.max(2,2*Math.floor(vh*scale/2));
    const quarter=o.rotation===90||o.rotation===270,w=quarter?sh:sw,h=quarter?sw:sh;
    const hasAudio=!!c.audio;
    if(hasAudio&&!(await canEncodeAudio('aac')))registerAacEncoder();
    const bitrate=Math.min(2500000,Math.floor(MAX_OUTPUT*8*.68/total)-(hasAudio?128000:0));
    if(bitrate<100000)fail('المدة طويلة بالنسبة إلى حد 6 MB.');
    const canvas=new OffscreenCanvas(w,h),ctx=canvas.getContext('2d',{alpha:false});
    if(!ctx)fail('تعذر تشغيل محرّر الفيديو.');
    const target=new BufferTarget();output=new Output({format:new Mp4OutputFormat(),target});
    const video=new CanvasSource(canvas,{codec:'avc',quality:new Quality({bitrate,bitrateMode:'constant'})});
    output.addVideoTrack(video,{frameRate:FPS});
    const audio=hasAudio?new AudioSampleSource({codec:'aac',quality:new Quality({bitrate:96000})}):null;
    if(audio)output.addAudioTrack(audio);
    await output.start();progress(.05);
    const start=c.start+o.start;
    const timestamps=Array.from({length:frames},(_,i)=>start+Math.min(i*o.speed/FPS,Math.max(0,length-.004)));
    const iterator=new CanvasSink(c.video,{width:sw,height:sh,fit:'contain',poolSize:2}).canvasesAtTimestamps(timestamps);
    try{
      for(let i=0;i<frames;i++){
        const frame=(await iterator.next()).value?.canvas;
        if(!frame)fail('تعذر قراءة إطار الفيديو المختار.');
        ctx.save();ctx.fillStyle='#000';ctx.fillRect(0,0,w,h);
        ctx.translate(w/2,h/2);ctx.rotate(o.rotation*Math.PI/180);ctx.scale(o.zoom*(o.mirror?-1:1),o.zoom);
        ctx.drawImage(frame,-sw/2,-sh/2,sw,sh);ctx.restore();
        drawManualSticker(ctx,w,h,o,i/FPS);
        await video.add(i/FPS,1/FPS);
        if(i%8===0)progress(.05+.65*i/frames);
      }
    }finally{await iterator.return();}
    video.close();progress(.70);
    if(audio){
      const pcm=new Float32Array(Math.round(total*RATE)*2);
      if(o.volume>0)await blendAudio(c.audio,start,length,0,pcm,()=>o.volume,o.speed);
      for(let i=0;i<pcm.length;i+=RATE*2){
        const block=pcm.subarray(i,Math.min(i+RATE*2,pcm.length));
        for(let k=0;k<block.length;k++)block[k]=clamp(block[k],-1,1);
        const sample=new AudioSample({data:block,format:'f32',numberOfChannels:2,sampleRate:RATE,timestamp:i/(RATE*2)});
        try{await audio.add(sample);}finally{sample.close();}
        progress(.78+.18*i/pcm.length);
      }
      audio.close();
    }
    await output.finalize();
    const bytes=new Uint8Array(target.buffer);
    if(bytes.length<16||bytes.length>MAX_OUTPUT)fail('الناتج أكبر من 6 MB. اختر جزءاً أقصر.');
    const check=new Input({source:new BufferSource(bytes),formats:[MP4]});inputs.push(check);
    const cv=await check.getPrimaryVideoTrack(),ca=await check.getPrimaryAudioTrack();
    if(!cv||await cv.getCodec()!=='avc'||(hasAudio&&(!ca||await ca.getCodec()!=='aac'))||Math.abs(await check.computeDuration()-total)>.35)
      fail('تعذر حفظ تعديل الفيديو والصوت.');
    progress(1);return bytes;
  }catch(e){
    if(output&&output.state!=='finalized'&&output.state!=='canceled'){try{await output.cancel();}catch(_){}}
    throw e;
  }finally{for(const input of inputs)input.dispose();}
}
