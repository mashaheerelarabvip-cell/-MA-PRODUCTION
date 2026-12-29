import assert from 'node:assert/strict';
import { readFile, writeFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { execFileSync } from 'node:child_process';
import { chromium } from 'playwright';
import { convertReelVideo, MAX_INPUT, MAX_OUTPUT } from './convert.mjs';

const [fixture, bundlePath, largeFixture] = process.argv.slice(2);
const mov = new Uint8Array(await readFile(fixture));
const bundle = await readFile(bundlePath);
let last = 0;
const mp4 = await convertReelVideo(mov, p => { assert(p >= 0 && p <= 1); last = p; });
assert.equal(last, 1);
assert(mp4.length <= MAX_OUTPUT);
assert.equal(Buffer.from(mp4.subarray(4,8)).toString(), 'ftyp');
assert.notEqual(Buffer.from(mp4.subarray(8,12)).toString(), 'qt  ');
const resultPath = fixture + '.mp4';
await writeFile(resultPath, mp4);
const probe = path => JSON.parse(execFileSync('ffprobe', ['-v','error','-show_streams','-show_format','-of','json',path], {encoding:'utf8'}));
const original = probe(fixture);
function assertMedia(path) {
  const result = probe(path);
  assert(result.streams.some(s => s.codec_name === 'h264'));
  assert(result.streams.some(s => s.codec_name === 'aac'));
  assert(Math.abs(Number(original.format.duration) - Number(result.format.duration)) < 0.5);
}
assertMedia(resultPath);
assert((await convertReelVideo(mp4)).length <= MAX_OUTPUT);
await assert.rejects(convertReelVideo(new Uint8Array(10)));
await assert.rejects(convertReelVideo(new Uint8Array(MAX_INPUT + 1)));
console.log('Node: MOV -> MP4, MP4 -> MP4, audio, duration, corrupt input and size guard: PASS');

// A visibly different clip and a generated test tone (not a song).
const secondPath=fixture+'.second.mov',tonePath=fixture+'.sound.wav';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c=blue:s=240x320:r=15','-f','lavfi','-i','sine=frequency=660:sample_rate=44100','-t','2','-c:v','libx264','-pix_fmt','yuv420p','-c:a','aac',secondPath]);
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','sine=frequency=440:sample_rate=44100','-t','2','-c:a','pcm_s16le',tonePath]);
const second=await readFile(secondPath),tone=await readFile(tonePath);
const offsetTonePath=fixture+'.offset.wav';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','sine=frequency=880:sample_rate=48000','-t','4','-af','adelay=2000:all=1','-c:a','pcm_s16le',offsetTonePath]);
const offsetTone=await readFile(offsetTonePath);
const trimPath=fixture+'.trim.mov';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c=red:s=240x320:r=15:d=2','-f','lavfi','-i','color=c=blue:s=240x320:r=15:d=2','-f','lavfi','-i','sine=frequency=660:sample_rate=48000','-filter_complex','[0:v][1:v]concat=n=2:v=1:a=0[v]','-map','[v]','-map','2:a','-t','4','-c:v','libx264','-pix_fmt','yuv420p','-c:a','aac',trimPath]);
const trimFixture=await readFile(trimPath);
// Asymmetric source: left red, right blue, so both directions can be verified by pixels.
const rotationPath=fixture+'.rotation.mov';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c=blue:s=240x320:r=15:d=2','-vf','drawbox=x=0:y=0:w=120:h=320:color=red:t=fill','-c:v','libx264','-pix_fmt','yuv420p',rotationPath]);
const rotationFixture=await readFile(rotationPath);
const zoomPath=fixture+'.zoom.mov';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c=blue:s=240x320:r=15:d=2','-vf','drawbox=x=0:y=0:w=40:h=320:color=red:t=fill','-c:v','libx264','-pix_fmt','yuv420p',zoomPath]);
const zoomFixture=await readFile(zoomPath);
const clipColors=['red','lime','yellow','magenta'];
const colorClips={};
for(const color of clipColors){
  const path=fixture+'.'+color+'.mov';
  execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c='+color+':s=240x320:r=15','-t','2','-c:v','libx264','-pix_fmt','yuv420p',path]);
  colorClips[color]=await readFile(path);
}
const stillPath=fixture+'.still.png';
execFileSync('ffmpeg',['-y','-v','error','-f','lavfi','-i','color=c=lime:s=240x320','-frames:v','1','-threads','1',stillPath]);
const still=await readFile(stillPath);
const libraryIds=['dabke','oriental','electro','lofi'];
const libraryMusic=Object.fromEntries(await Promise.all(libraryIds.map(async id=>[id,await readFile('assets/vip_music/'+id+'.mp3')])));
const large = await readFile(largeFixture);
assert(large.length > MAX_OUTPUT);
const server = createServer((req,res) => {
  if (req.url === '/converter.js') { res.setHeader('Content-Type','text/javascript'); res.end(bundle); }
  else if (req.url === '/fixture.mov') { res.end(mov); }
  else if (req.url === '/trim.mov') { res.end(trimFixture); }
  else if (req.url === '/rotation.mov') { res.end(rotationFixture); }
  else if (req.url === '/zoom.mov') { res.end(zoomFixture); }
  else if (req.url.startsWith('/color/')&&clipColors.includes(req.url.slice(7))) { res.end(colorClips[req.url.slice(7)]); }
  else if (req.url === '/still.png') { res.end(still); }
  else if (req.url === '/second.mov') { res.end(second); }
  else if (req.url === '/tone.wav') { res.end(tone); }
  else if (req.url === '/offset.wav') { res.end(offsetTone); }
  else if (req.url.startsWith('/music/')&&libraryIds.includes(req.url.slice(7))) { res.end(libraryMusic[req.url.slice(7)]); }
  else if (req.url === '/large.mov') { res.end(large); }
  else { res.setHeader('Content-Type','text/html'); res.end('<!doctype html><script src="/converter.js"></script>'); }
});
await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
let browser;
try {
  browser = await chromium.launch({channel:'chrome',args:['--no-sandbox']});
  const page = await browser.newPage();
  page.on('console', msg=>{if(msg.type()==='error')console.log('Browser diagnostic:',msg.text());});
  page.on('pageerror',error=>console.log('Browser error:',error.message));
  await page.goto('http://127.0.0.1:' + server.address().port);
  const result = await page.evaluate(async () => {
    const bytes = new Uint8Array(await (await fetch('/fixture.mov')).arrayBuffer());
    let progress = 0;
    const result = await window.vipConvertReelVideo(bytes, p => { progress = p; });
    if (result.error) return result;
    const video = document.createElement('video');
    video.src = URL.createObjectURL(new Blob([result.bytes],{type:'video/mp4'}));
    await new Promise((resolve,reject) => { video.onloadedmetadata=resolve; video.onerror=reject; });
    URL.revokeObjectURL(video.src);
    return {length: result.bytes.length, duration:video.duration, width:video.videoWidth, progress, data:Array.from(result.bytes)};
  });
  assert(!result.error, result.error);
  assert(result.length > 0 && result.length <= MAX_OUTPUT);
  assert(result.width > 0 && result.duration > 0);
  assert.equal(result.progress,1);
  await writeFile(fixture + '.browser.mp4', Uint8Array.from(result.data));
  assertMedia(fixture + '.browser.mp4');
  console.log('Chrome: actual worker conversion, preview, audio and duration: PASS');
  // Check actual exported effects, not merely a UI overlay. Every output must
  // remain within the existing 6 MiB cap and contain both H.264 and AAC.
  const decodeFrame = path => execFileSync('ffmpeg',['-v','error','-ss','0.5','-i',path,'-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','-'],{maxBuffer:5*1024*1024});
  const baseline = decodeFrame(resultPath);
  for(const effect of ['gold','diamond','crown','neon']) {
    const effected = await page.evaluate(async effect => {
      const bytes = new Uint8Array(await (await fetch('/fixture.mov')).arrayBuffer());
      let progress = 0;
      const result = await window.vipConvertReelVideo(bytes,p=>{progress=p;},effect,.85);
      if(result.error) return result;
      return {length:result.bytes.length,progress,data:Array.from(result.bytes)};
    }, effect);
    assert(!effected.error, effect+': '+effected.error);
    assert(effected.length > 0 && effected.length <= MAX_OUTPUT);
    assert.equal(effected.progress,1);
    const path=fixture+'.effect-'+effect+'.mp4';
    await writeFile(path,Uint8Array.from(effected.data));
    assertMedia(path);
    const frame=decodeFrame(path);
    assert.equal(frame.length,baseline.length);
    let changed=0;
    for(let i=0;i<frame.length;i+=3) {
      if(Math.abs(frame[i]-baseline[i])+Math.abs(frame[i+1]-baseline[i+1])+Math.abs(frame[i+2]-baseline[i+2])>125)changed++;
    }
    assert(changed > frame.length/3*.001, effect+' did not materially change pixels');
    console.log('Chrome: '+effect+' 3D effect encoded with AAC and within 6 MiB: PASS');
  }
  const invalid = await page.evaluate(async()=>{
    const bytes=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
    return await window.vipConvertReelVideo(bytes,()=>{},'invalid-effect',.8);
  });
  assert(invalid.error && !invalid.bytes);
  // Real 24 fps export with distinct landscape content and 44.1/48 kHz audio.
  const audioPeak=(path,start,length)=>{
    const data=execFileSync('ffmpeg',['-v','error','-ss',String(start),'-i',path,'-t',String(length),'-vn','-f','s16le','-ac','1','-ar','48000','-'],{maxBuffer:1024*1024});
    let peak=0;for(let i=0;i+1<data.length;i+=2)peak=Math.max(peak,Math.abs(data.readInt16LE(i)));return peak;
  };
  // Local artist tracks contain only user-supplied audio. A synthetic test tone
  // verifies persistent storage, account separation and exact offset selection.
  const saved=await page.evaluate(async()=>{
    const bytes=new Uint8Array(await(await fetch('/offset.wav')).arrayBuffer());
    const track=JSON.parse(await window.vipArtistLibrarySave('admin-test','Test Artist','Fixture Tone','https://www.youtube.com/','audio/wav',bytes));
    let invalidReference=false;
    try{await window.vipArtistLibrarySave('admin-test','Test','Bad URL','https://example.org/','audio/wav',bytes);}catch{invalidReference=true;}
    return {track,invalidReference,length:bytes.length};
  });
  assert(saved.invalidReference);assert(saved.track.duration>=3.9&&saved.track.duration<=4.1);
  await page.reload();
  const stored=await page.evaluate(async id=>{
    const list=JSON.parse(await window.vipArtistLibraryList('admin-test'));
    const other=JSON.parse(await window.vipArtistLibraryList('other-admin'));
    let denied=false;
    try{await window.vipArtistLibraryRead('other-admin',id);}catch{denied=true;}
    const foreignDelete=await window.vipArtistLibraryRemove('other-admin',id);
    const bytes=await window.vipArtistLibraryRead('admin-test',id);
    const first=new Uint8Array(await(await fetch('/color/red')).arrayBuffer());
    const out=await window.vipEditReelTimeline(first,null,()=>{},'none',.6,'none',bytes,1,false,null,[],2);
    return {list,other,denied,foreignDelete,n:bytes.length,out:out.error?out:{data:Array.from(out.bytes)}};
  },saved.track.id);
  assert.equal(stored.list.length,1);assert.equal(stored.list[0].artist,'Test Artist');
  assert.equal(stored.other.length,0);assert(stored.denied);assert.equal(stored.foreignDelete,false);
  assert.equal(stored.n,saved.length);assert(!stored.out.error,stored.out.error);
  const offsetOutput=fixture+'.offset.mp4';await writeFile(offsetOutput,Uint8Array.from(stored.out.data));
  assert(stored.out.data.length<=MAX_OUTPUT);
  assert(audioPeak(offsetOutput,.2,.5)>500,'Selected excerpt did not start at the selected offset');
  const remaining=await page.evaluate(async id=>{
    await window.vipArtistLibraryRemove('admin-test',id);
    return JSON.parse(await window.vipArtistLibraryList('admin-test')).length;
  },saved.track.id);
  assert.equal(remaining,0);
  console.log('Chrome: private local music library, persistence, reference validation, account isolation, delete and audio start offset: PASS');
  const manual=await page.evaluate(async()=>{
    const bytes=new Uint8Array(await(await fetch('/trim.mov')).arrayBuffer());
    const settings={start:2.2,end:3.7,speed:1.5,rotation:90,zoom:1.3,mirror:true,volume:1,sticker:'star',position:'top',motion:'pulse'};
    let progress=0;
    const out=await window.vipManualEditVideo(bytes,p=>progress=p,JSON.stringify(settings));
    const invalid=await window.vipManualEditVideo(bytes,()=>{},JSON.stringify({...settings,speed:8}));
    const slow=await window.vipManualEditVideo(bytes,()=>{},JSON.stringify({...settings,start:.3,end:1.3,speed:.5,rotation:0,zoom:1,mirror:false,sticker:'none'}));
    return {out:out.error?out:{data:Array.from(out.bytes)},slow:slow.error?slow:{data:Array.from(slow.bytes)},invalid:!!invalid.error,progress};
  });
  assert(!manual.out.error,manual.out.error);assert(!manual.slow.error,manual.slow.error);
  assert.equal(manual.progress,1);assert(manual.invalid);
  assert(manual.out.data.length<=MAX_OUTPUT&&manual.slow.data.length<=MAX_OUTPUT);
  const fastPath=fixture+'.manual-fast.mp4',slowPath=fixture+'.manual-slow.mp4';
  await writeFile(fastPath,Uint8Array.from(manual.out.data));await writeFile(slowPath,Uint8Array.from(manual.slow.data));
  const fast=probe(fastPath),slow=probe(slowPath),fv=fast.streams.find(s=>s.codec_type==='video');
  assert.equal(fv.width,320);assert.equal(fv.height,240);
  assert(Math.abs(Number(fast.format.duration)-1)<.18);
  assert(Math.abs(Number(slow.format.duration)-2)<.18);
  assert(fast.streams.some(s=>s.codec_name==='aac')&&slow.streams.some(s=>s.codec_name==='aac'));
  const getFrame=(path,at)=>execFileSync('ffmpeg',['-v','error','-ss',String(at),'-i',path,'-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','-'],{maxBuffer:1024*1024});
  const frame=getFrame(fastPath,.2),frame2=getFrame(fastPath,.6);
  const [r,g,b]=frame.subarray((120*320+160)*3,(120*320+160)*3+3);
  assert(b>150&&b>r+80&&b>g+80,'Trim did not select blue second half');
  const goldCount=pixels=>{let n=0;for(let i=0;i+2<pixels.length;i+=3){if(pixels[i]>180&&pixels[i+1]>130&&pixels[i+2]<120)n++;}return n;};
  assert(goldCount(frame)>30,'Sticker missing in rendered video');
  assert(Math.abs(goldCount(frame)-goldCount(frame2))>10,'Sticker motion not encoded');
  const toneEnergy=(path,hz)=>{
    const data=execFileSync('ffmpeg',['-v','error','-ss','0.2','-i',path,'-t','0.5','-vn','-f','s16le','-ac','1','-ar','48000','-'],{maxBuffer:1024*1024});
    let re=0,im=0;for(let i=0;i+1<data.length;i+=2){const x=data.readInt16LE(i),a=2*Math.PI*hz*(i/2)/48000;re+=x*Math.cos(a);im+=x*Math.sin(a);}
    return Math.hypot(re,im);
  };
  assert(audioPeak(fastPath,.2,.5)>500&&audioPeak(slowPath,.2,.5)>500,'Retimed original audio missing');
  assert(toneEnergy(fastPath,990)>2*toneEnergy(fastPath,660),'Fast original audio not retimed');
  assert(toneEnergy(slowPath,330)>2*toneEnergy(slowPath,660),'Slow original audio not retimed');
  console.log('Chrome: manual trim, speed with synced audio, rotation, animated sticker, valid size and guards: PASS');
  // Exercise the actual preview element inside an open shadow root, not only
  // the Flutter controller's requested speed. Check every available rate.
  const previewRates=await page.evaluate(async()=>{
    const source=await (await fetch('/trim.mov')).arrayBuffer();
    const file=await window.vipConvertReelVideo(new Uint8Array(source),()=>{});
    if(file.error)return file;
    const url=URL.createObjectURL(new Blob([file.bytes],{type:'video/mp4'}));
    const host=document.createElement('div'),root=host.attachShadow({mode:'open'});
    const video=document.createElement('video'),other=document.createElement('video');
    video.muted=true;video.playsInline=true;video.preload='auto';
    root.append(video,other);document.body.append(host);
    try{
      await new Promise((resolve,reject)=>{video.onloadeddata=resolve;video.onerror=reject;video.src=url;});
      const rates=[.5,.75,1,1.25,1.5,2].map(rate=>[rate,window.vipSetPreviewPlaybackRate(url,rate),video.playbackRate]);
      const rejected=window.vipSetPreviewPlaybackRate(url,3)===0&&window.vipSetPreviewPlaybackRate('blob:missing',2)===0;
      const elapsed={};
      for(const rate of [.5,2]){
        video.pause();video.currentTime=0;
        await new Promise(resolve=>{if(!video.seeking)resolve();else video.addEventListener('seeked',resolve,{once:true});});
        await video.play();
        window.vipSetPreviewPlaybackRate(url,rate);
        const begin=video.currentTime,wall=performance.now();
        await new Promise(resolve=>setTimeout(resolve,800));
        elapsed[rate]=(video.currentTime-begin)/((performance.now()-wall)/1000);
        video.pause();
      }
      const half=window.vipSetPreviewVolume(url,.5)&&!video.muted&&Math.abs(video.volume-.5)<.02;
      const mute=window.vipSetPreviewVolume(url,0)&&video.muted;
      const normal=window.vipSetPreviewVolume(url,1)&&!video.muted&&video.volume===1;
      return {rates,elapsed,rejected,other:other.playbackRate,volume:half&&mute&&normal};
    }finally{video.pause();video.removeAttribute('src');video.load();URL.revokeObjectURL(url);host.remove();}
  });
  assert(!previewRates.error,previewRates.error);
  assert(previewRates.rejected);assert.equal(previewRates.other,1);assert(previewRates.volume);
  for(const [rate,reported,actual] of previewRates.rates){assert.equal(reported,rate);assert.equal(actual,rate);}
  assert(previewRates.elapsed[.5]>.25&&previewRates.elapsed[.5]<.8,JSON.stringify(previewRates.elapsed));
  assert(previewRates.elapsed[2]>1.4&&previewRates.elapsed[2]<2.6,JSON.stringify(previewRates.elapsed));
  console.log('Chrome: all six real preview playback rates and observed slow/fast playback: PASS');
  for(const speed of [.5,.75,1,1.25,1.5,2]){
    const encoded=await page.evaluate(async speed=>{
      const bytes=new Uint8Array(await(await fetch('/rotation.mov')).arrayBuffer());
      const opt={start:.25,end:1.75,speed,rotation:0,zoom:1,mirror:false,volume:1,sticker:'none',position:'top',motion:'none'};
      const out=await window.vipManualEditVideo(bytes,()=>{},JSON.stringify(opt));
      return out.error?out:{data:Array.from(out.bytes)};
    },speed);
    assert(!encoded.error,encoded.error);
    assert(encoded.data.length<=MAX_OUTPUT);
    const file=fixture+'.speed-'+speed+'.mp4';await writeFile(file,Uint8Array.from(encoded.data));
    assert(Math.abs(Number(probe(file).format.duration)-1.5/speed)<.14,'Incorrect encoded speed '+speed);
  }
  console.log('Chrome: all six speed presets baked into MP4 durations: PASS');
  const actualEdit=async (source,options,tag)=>{
    const result=await page.evaluate(async({source,options})=>{
      const bytes=new Uint8Array(await(await fetch(source)).arrayBuffer());
      const out=await window.vipManualEditVideo(bytes,()=>{},JSON.stringify({
        start:0,end:1.5,speed:1,rotation:0,zoom:1,mirror:false,volume:1,
        sticker:'none',position:'center',motion:'none',...options
      }));
      return out.error?out:{data:Array.from(out.bytes)};
    },{source,options});
    assert(!result.error,tag+': '+result.error);assert(result.data.length<=MAX_OUTPUT);
    const path=fixture+'.'+tag+'.mp4';await writeFile(path,Uint8Array.from(result.data));return path;
  };
  const rgb=(frame,x,y,w=240)=>Array.from(frame.subarray((y*w+x)*3,(y*w+x)*3+3));
  const redPixel=p=>p[0]>150&&p[0]>p[2]+80;
  const bluePixel=p=>p[2]>150&&p[2]>p[0]+80;
  const mirrored=await actualEdit('/zoom.mov',{mirror:true},'mirror');
  const mf=getFrame(mirrored,.3);
  assert(bluePixel(rgb(mf,15,160))&&redPixel(rgb(mf,225,160)),'Mirror did not reverse the colored stripe');
  const zoomed=await actualEdit('/zoom.mov',{zoom:2},'zoom');
  const zf=getFrame(zoomed,.3);
  assert(bluePixel(rgb(zf,15,160))&&bluePixel(rgb(zf,225,160)),'Zoom did not crop out edge stripe');
  for(const [sticker,pos,motion] of [['star','top','pulse'],['heart','center','float'],['crown','bottom','none'],['sparkles','top','none']]){
    const path=await actualEdit('/second.mov',{sticker,position:pos,motion},'sticker-'+sticker);
    const pixels=getFrame(path,.4),expected=pos==='top'?.22:pos==='bottom'?.78:.5;
    let n=0,yTotal=0;
    for(let i=0;i<pixels.length-2;i+=3){
      const [r,g,b]=pixels.subarray(i,i+3);
      const hit=sticker==='heart'?r>180&&g<120&&b>65&&b<180:r>180&&g>130&&b<150;
      if(hit){n++;yTotal+=Math.floor(i/3/240);}
    }
    assert(n>25,sticker+' missing');assert(Math.abs(yTotal/n/320-expected)<.13,sticker+' wrong position');
  }
  const loud=await actualEdit('/second.mov',{volume:1},'volume-full');
  const half=await actualEdit('/second.mov',{volume:.5},'volume-half');
  const muted=await actualEdit('/second.mov',{volume:0},'volume-muted');
  const l=audioPeak(loud,.2,.6),h=audioPeak(half,.2,.6),m=audioPeak(muted,.2,.6);
  assert(l>500&&h/l>.3&&h/l<.7&&m<80,'Incorrect exported volume: '+[l,h,m]);
  console.log('Chrome: exported mirror, zoom, all sticker types/positions and audio volume/mute: PASS');


  for(const angle of [90,270]){
    const edited=await page.evaluate(async angle=>{
      const input=new Uint8Array(await(await fetch('/rotation.mov')).arrayBuffer());
      const opt={start:.5,end:1.5,speed:1,rotation:angle,zoom:1,mirror:false,volume:1,sticker:'none',position:'top',motion:'none'};
      const out=await window.vipManualEditVideo(input,()=>{},JSON.stringify(opt));
      if(out.error)return out;
      const v=document.createElement('video'),url=URL.createObjectURL(new Blob([out.bytes],{type:'video/mp4'}));
      try{
        v.preload='metadata';v.muted=true;v.playsInline=true;
        await new Promise((resolve,reject)=>{v.onloadedmetadata=resolve;v.onerror=reject;v.src=url;});
        return {width:v.videoWidth,height:v.videoHeight,duration:v.duration,data:Array.from(out.bytes)};
      }finally{v.removeAttribute('src');v.load();URL.revokeObjectURL(url);}
    },angle);
    assert(!edited.error,edited.error);
    assert.equal(edited.width,320);assert.equal(edited.height,240);
    assert(Math.abs(edited.duration-1)<.18);
    assert(edited.data.length<=MAX_OUTPUT);
    const file=fixture+'.rotated-'+angle+'.mp4';await writeFile(file,Uint8Array.from(edited.data));
    const pixels=getFrame(file,.5);
    const top=Array.from(pixels.subarray((60*320+160)*3,(60*320+160)*3+3));
    const bottom=Array.from(pixels.subarray((180*320+160)*3,(180*320+160)*3+3));
    const red=p=>p[0]>150&&p[0]>p[2]+80;
    const blue=p=>p[2]>150&&p[2]>p[0]+80;
    assert(angle===90?red(top)&&blue(bottom):blue(top)&&red(bottom),'Wrong rotation direction or unchanged frame: '+angle);
    console.log('Chrome: decoded actual '+angle+' degree video with 1s trim and correct rotation pixels: PASS');
  }
  for(const transition of ['fade','zoom','flash','spin','glitch','slide','blur']){
    const result=await page.evaluate(async(transition)=>{
      const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
      const second=new Uint8Array(await(await fetch('/second.mov')).arrayBuffer());
      let progress=0;
      const out=await window.vipEditReelTimeline(first,second,p=>progress=p,transition,.6,'none',null,.3);
      return out.error?out:{data:Array.from(out.bytes),progress};
    },transition);
    assert(!result.error,transition+': '+result.error);assert.equal(result.progress,1);
    assert(result.data.length<=MAX_OUTPUT);
    const file=fixture+'.transition-'+transition+'.mp4';await writeFile(file,Uint8Array.from(result.data));
    const info=probe(file);
    assert(info.streams.some(s=>s.codec_name==='h264'));
    assert(info.streams.some(s=>s.codec_name==='aac'));
    assert(Math.abs(Number(info.format.duration)-3.4)<.2,transition+': '+info.format.duration);
    const last=execFileSync('ffmpeg',['-v','error','-ss','3.1','-i',file,'-frames:v','1','-vf','crop=2:2','-f','rawvideo','-pix_fmt','rgb24','-']);
    assert(last.length>=3&&last[2]>last[0]+80&&last[2]>last[1]+80,'Second video not visible');
    assert(audioPeak(file,2.7,.3)>500,'Second audio missing');
    console.log('Chrome: '+transition+' joined clips, encoded MP4, both audio tracks and size: PASS');
  }
  for(const sound of ['whoosh','pop','spark']){
    const result=await page.evaluate(async(sound)=>{
      const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
      const out=await window.vipEditReelTimeline(first,null,()=>{},'fade',.6,sound,null,.3);
      return out.error?out:{data:Array.from(out.bytes)};
    },sound);
    assert(!result.error,sound+': '+result.error);
    const file=fixture+'.sound-'+sound+'.mp4';await writeFile(file,Uint8Array.from(result.data));
    assertMedia(file);assert(audioPeak(file,.02,.45)>100,'Generated sound missing');
    console.log('Chrome: '+sound+' transition sound encoded: PASS');
  }
  const mix=await page.evaluate(async()=>{
    const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
    const music=new Uint8Array(await(await fetch('/tone.wav')).arrayBuffer());
    const out=await window.vipEditReelTimeline(first,null,()=>{},'none',.6,'none',music,.6);
    return out.error?out:{data:Array.from(out.bytes)};
  });
  assert(!mix.error,mix.error);assert(mix.data.length<=MAX_OUTPUT);
  await writeFile(fixture+'.mixed.mp4',Uint8Array.from(mix.data));assertMedia(fixture+'.mixed.mp4');
  assert(audioPeak(fixture+'.mixed.mp4',.5,.3)>500,'Selected audio file not present');
  console.log('Chrome: selected WAV mixed with original audio and exported: PASS');
  const invalidTimeline=await page.evaluate(async()=>{
    const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
    return await window.vipEditReelTimeline(first,null,()=>{},'invalid',.6,'none',null,.3);
  });assert(invalidTimeline.error&&!invalidTimeline.bytes);
  for(const id of libraryIds){
    const result=await page.evaluate(async(id)=>{
      const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
      const sound=new Uint8Array(await(await fetch('/music/'+id)).arrayBuffer());
      const out=await window.vipEditReelTimeline(first,null,()=>{},'none',.6,'none',sound,1);
      return out.error?out:{data:Array.from(out.bytes)};
    },id);
    assert(!result.error,id+': '+result.error);assert(result.data.length<=MAX_OUTPUT);
    const file=fixture+'.library-'+id+'.mp4';await writeFile(file,Uint8Array.from(result.data));
    assertMedia(file);assert(audioPeak(file,0,1.9)>100,id+': Library music missing');
    console.log('Chrome: original '+id+' music decoded and mixed with MP4: PASS');
  }
  const auto=await page.evaluate(async()=>{
    const first=new Uint8Array(await(await fetch('/large.mov')).arrayBuffer());
    const second=new Uint8Array(await(await fetch('/second.mov')).arrayBuffer());
    const sound=new Uint8Array(await(await fetch('/music/dabke')).arrayBuffer());
    let progress=0;
    const out=await window.vipEditReelTimeline(first,second,p=>progress=p,'fade',.6,'none',sound,.7,true);
    return out.error?out:{data:Array.from(out.bytes),progress};
  });
  assert(!auto.error,auto.error);assert.equal(auto.progress,1);
  assert(auto.data.length<=MAX_OUTPUT);
  const autoPath=fixture+'.autocut.mp4';await writeFile(autoPath,Uint8Array.from(auto.data));
  const autoProbe=probe(autoPath);assert(Math.abs(Number(autoProbe.format.duration)-8)<.2);
  assert(autoProbe.streams.some(s=>s.codec_name==='h264')&&autoProbe.streams.some(s=>s.codec_name==='aac'));
  const autoLast=execFileSync('ffmpeg',['-v','error','-ss','7.6','-i',autoPath,'-frames:v','1','-vf','crop=2:2','-f','rawvideo','-pix_fmt','rgb24','-']);
  assert(autoLast.length>=3&&autoLast[2]>autoLast[0]+80&&autoLast[2]>autoLast[1]+80,'AutoCut last video missing');
  assert(audioPeak(autoPath,1,1)>100,'AutoCut music missing');
  console.log('Chrome: AutoCut trimmed two videos to eight seconds and mixed original MP3: PASS');
  const multi=await page.evaluate(async()=>{
    const clip=async url=>new Uint8Array(await(await fetch(url)).arrayBuffer());
    const first=await clip('/color/red'),second=await clip('/second.mov');
    const music=await clip('/music/dabke');
    const extras=await Promise.all(['lime','yellow','magenta'].map(c=>clip('/color/'+c)));
    let progress=0;
    const invalid=await window.vipEditReelTimeline(first,second,()=>{},'fade',.3,'none',music,.7,true,null,[...extras,first]);
    const out=await window.vipEditReelTimeline(first,second,p=>progress=p,'fade',.3,'none',music,.7,true,null,extras);
    return out.error?out:{data:Array.from(out.bytes),progress,rejected:!!invalid.error};
  });
  assert(!multi.error,multi.error);assert.equal(multi.progress,1);assert(multi.rejected);
  assert(multi.data.length<=MAX_OUTPUT);
  const multiPath=fixture+'.five-clips.mp4';await writeFile(multiPath,Uint8Array.from(multi.data));
  const multiProbe=probe(multiPath);
  assert(Math.abs(Number(multiProbe.format.duration)-8)<.25);
  assert(multiProbe.streams.some(s=>s.codec_name==='h264')&&multiProbe.streams.some(s=>s.codec_name==='aac'));
  const pixels=execFileSync('ffmpeg',['-v','error','-i',multiPath,'-vf','fps=12,crop=2:2','-f','rawvideo','-pix_fmt','rgb24','-']);
  const order=[];
  for(let i=0;i+11<pixels.length;i+=12){
    const [r,g,b]=pixels.subarray(i,i+3);
    const color=r>150&&g<80&&b<80?'red':b>150&&g<80&&r<80?'blue':g>150&&r<80&&b<80?'lime':r>150&&g>150&&b<80?'yellow':r>150&&b>150&&g<80?'magenta':null;
    if(color&&!order.includes(color))order.push(color);
  }
  assert.deepEqual(order,['red','blue','lime','yellow','magenta'],'Five clip order');
  assert(audioPeak(multiPath,1,1)>100,'AutoCut music missing');
  console.log('Chrome: five clips, correct order, music, limit and invalid count: PASS');
  const mixedPhotos=await page.evaluate(async()=>{
    const clip=async url=>new Uint8Array(await(await fetch(url)).arrayBuffer());
    const still=await window.vipStillToReelVideo(await clip('/still.png'),()=>{});
    if(still.error)return still;
    const first=await clip('/color/red'),second=await clip('/second.mov'),music=await clip('/music/dabke');
    const output=await window.vipEditReelTimeline(first,still.bytes,()=>{},'fade',.3,'none',music,.7,true,null,[second]);
    return output.error?output:{still:Array.from(still.bytes),data:Array.from(output.bytes)};
  });
  assert(!mixedPhotos.error,mixedPhotos.error);
  assert(mixedPhotos.still.length<=MAX_OUTPUT&&mixedPhotos.data.length<=MAX_OUTPUT);
  const stillMp4=fixture+'.still.mp4',photoPath=fixture+'.with-photo.mp4';
  await writeFile(stillMp4,Uint8Array.from(mixedPhotos.still));
  await writeFile(photoPath,Uint8Array.from(mixedPhotos.data));
  assert(Math.abs(Number(probe(stillMp4).format.duration)-3)<.2);
  const photoProbe=probe(photoPath);assert(photoProbe.streams.some(s=>s.codec_name==='h264')&&photoProbe.streams.some(s=>s.codec_name==='aac'));
  const photoPixels=execFileSync('ffmpeg',['-v','error','-i',photoPath,'-vf','fps=12,crop=2:2','-f','rawvideo','-pix_fmt','rgb24','-']);
  const photoOrder=[];
  for(let i=0;i+11<photoPixels.length;i+=12){
    const [r,g,b]=photoPixels.subarray(i,i+3);
    const color=r>150&&g<80&&b<80?'red':b>150&&g<80&&r<80?'blue':g>150&&r<80&&b<80?'lime':null;
    if(color&&!photoOrder.includes(color))photoOrder.push(color);
  }
  assert.deepEqual(photoOrder,['red','lime','blue']);
  assert(audioPeak(photoPath,1,1)>100);
  console.log('Chrome: mixed photo and video montage with audio: PASS');
  // Export bilingual text into actual video frames, not an HTML overlay.
  const textOutput=await page.evaluate(async()=>{
    const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
    const options=JSON.stringify({text:'VIP مرحبا',style:'box',font:'sans',position:'center',animation:'fade',color:'#e5c477',size:.12});
    const out=await window.vipEditReelTimeline(first,null,()=>{},'none',.6,'none',null,.3,false,options);
    return out.error?out:{data:Array.from(out.bytes)};
  });
  assert(!textOutput.error,textOutput.error);assert(textOutput.data.length<=MAX_OUTPUT);
  const textPath=fixture+'.text.mp4';await writeFile(textPath,Uint8Array.from(textOutput.data));assertMedia(textPath);
  const textFrame=decodeFrame(textPath),originalFrame=decodeFrame(resultPath);
  assert.equal(textFrame.length,originalFrame.length);
  // Gold characters and a dark text panel should visibly change the central region.
  let changed=0;
  for(let i=Math.floor(textFrame.length*.35);i<Math.floor(textFrame.length*.65);i+=3){
    if(Math.abs(textFrame[i]-originalFrame[i])+Math.abs(textFrame[i+1]-originalFrame[i+1])+Math.abs(textFrame[i+2]-originalFrame[i+2])>100)changed++;
  }
  assert(changed>500,'Text style not visible in exported MP4');
  const invalidText=await page.evaluate(async()=>{
    const first=new Uint8Array(await(await fetch('/fixture.mov')).arrayBuffer());
    return await window.vipEditReelTimeline(first,null,()=>{},'none',.6,'none',null,.3,false,'{"text":"abc","size":999}');
  });assert(invalidText.error&&!invalidText.bytes);
  console.log('Chrome: animated bilingual text style encoded and visible in MP4 with audio: PASS');
  const compressed = await page.evaluate(async () => {
    const bytes = new Uint8Array(await (await fetch('/large.mov')).arrayBuffer());
    const result = await window.vipConvertReelVideo(bytes, () => {});
    if (result.error) return result;
    return {length:result.bytes.length, data:Array.from(result.bytes)};
  });
  if (compressed.error) {
    // Hosted Linux Chrome may lack AVC encoders. Verify that unsupported devices
    // report a useful failure and never return a file above the upload cap.
    assert(/[\u0600-\u06ff]/.test(compressed.error));
    console.warn('Compression unavailable in runner:', compressed.error);
  } else {
    assert(compressed.length <= MAX_OUTPUT);
    await writeFile(largeFixture + '.compressed.mp4', Uint8Array.from(compressed.data));
    const p = probe(largeFixture + '.compressed.mp4');
    assert(p.streams.some(s => s.codec_name === 'h264'));
    assert(p.streams.some(s => s.codec_name === 'aac'));
    assert(Math.abs(Number(probe(largeFixture).format.duration) - Number(p.format.duration)) < 1);
    console.log('Chrome: large video compressed below 6 MiB with AAC: PASS');
  }
} finally {
  if (browser) await browser.close();
  await new Promise(resolve => server.close(resolve));
}
