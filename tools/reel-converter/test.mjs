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

const large = await readFile(largeFixture);
assert(large.length > MAX_OUTPUT);
const server = createServer((req,res) => {
  if (req.url === '/converter.js') { res.setHeader('Content-Type','text/javascript'); res.end(bundle); }
  else if (req.url === '/fixture.mov') { res.end(mov); }
  else if (req.url === '/large.mov') { res.end(large); }
  else { res.setHeader('Content-Type','text/html'); res.end('<!doctype html><script src="/converter.js"></script>'); }
});
await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
let browser;
try {
  browser = await chromium.launch({channel:'chrome',args:['--no-sandbox']});
  const page = await browser.newPage();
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
