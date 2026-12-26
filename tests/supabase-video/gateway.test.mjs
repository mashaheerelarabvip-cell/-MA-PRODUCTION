import { test } from 'node:test';
import assert from 'node:assert/strict';
import { handle, firebaseAccess, validMp4, MAX_VIDEO_BYTES } from '../../supabase/functions/vip-reels-video/handler.mjs';

const origin='https://mashaheerelarabvip-cell.github.io';
const token='a'.repeat(32);
const id='AbCdEfGhIjKlMnOpQrSt';
const mp4=new Uint8Array([0,0,0,24,102,116,121,112,105,115,111,109,0,0,0,0,109,112,52,50,105,115,111,109]);
const url='https://example.supabase.co/functions/v1/vip-reels-video?post='+id;
const req=(method='GET',body,headers={})=>new Request(url,{method,headers:{Origin:origin,Authorization:'Bearer '+token,...(body?{'Content-Type':'video/mp4'}:{}),...headers},...(body?{body}:{})});
function stub({actor={uid:'member1',member:true},post={owner:'member1',kind:'video',status:'approved'},reserve=true,allowedSize=mp4.length,deleteState=1,failUpload=false}={}) {
  const calls=[];
  return {calls,deps:{
    authenticate:async()=>actor, getPost:async()=>post,
    reserve:async(uid,p,size)=>{calls.push(['reserve',uid,p,size]);return reserve;},
    upload:async(path,bytes)=>{calls.push(['upload',path,bytes.length]);if(failUpload)throw Error('fail');},
    completeUpload:async(p,owner)=>{calls.push(['complete',p,owner]);return true;},
    authorizeDownload:async(uid,p,owner)=>{calls.push(['downloadQuota',uid,p,owner]);return allowedSize;},
    download:async(path)=>{calls.push(['download',path]);return mp4;},
    beginDelete:async()=>deleteState,
    remove:async(path)=>{calls.push(['remove',path]);},
    release:async(p,owner)=>{calls.push(['release',p,owner]);return true;}
  }};
}
const run=(request,fixture)=>handle(request,fixture.deps,[origin],{adminOnly:false});

test('accept MP4 signature; reject QuickTime, non-MP4 and oversized input',()=>{
  assert.equal(validMp4(mp4),true);
  const mov=mp4.slice();mov.set(new TextEncoder().encode('qt  '),8);
  assert.equal(validMp4(mov),false);
  assert.equal(validMp4(new Uint8Array(20)),false);
  assert.equal(validMp4(new Uint8Array(MAX_VIDEO_BYTES+1)),false);
});
test('unauthenticated, nonmembers and banned accounts never touch storage',async()=>{
  for(const [actor,headers,status] of [[{uid:'member1',member:true},{Authorization:''},401],[null,{},403],[{uid:'member1',member:false},{},403],[{uid:'member1',member:true,banned:true},{},403]]) {
    const f=stub({actor});
    assert.equal((await run(req('GET',undefined,headers),f)).status,status);
    assert.deepEqual(f.calls,[]);
  }
});
test('disallowed origin, malformed post IDs, preflight',async()=>{
  const f=stub();
  assert.equal((await run(req('GET',undefined,{Origin:'https://other.test'}),f)).status,403);
  assert.equal((await run(req('OPTIONS',undefined,{Authorization:''}),f)).status,204);
  assert.equal((await run(new Request(url.replace(id,'bad'),{headers:{Authorization:'Bearer '+token}}),f)).status,400);
  assert.deepEqual(f.calls,[]);
});
test('only an unmuted owner may upload to an uploading post',async()=>{
  for(const opts of [
    {actor:{uid:'other',member:true},post:{owner:'member1',kind:'video',status:'uploading'}},
    {actor:{uid:'member1',member:true,muted:true},post:{owner:'member1',kind:'video',status:'uploading'}},
    {post:{owner:'member1',kind:'video',status:'approved'}}
  ]) {
    const f=stub(opts);assert.equal((await run(req('PUT',mp4),f)).status,403);assert.deepEqual(f.calls,[]);
  }
  const f=stub({post:{owner:'member1',kind:'video',status:'uploading'}});
  assert.equal((await run(req('PUT',mp4),f)).status,204);
  assert.deepEqual(f.calls.map(c=>c[0]),['reserve','upload','complete']);
});
test('invalid content and exhausted storage quota stop upload',async()=>{
  const post={owner:'member1',kind:'video',status:'uploading'};
  const f=stub({post});
  assert.equal((await run(req('PUT',new Uint8Array(24)),f)).status,415);
  assert.equal((await run(req('PUT',mp4,{'Content-Length':String(MAX_VIDEO_BYTES+1)}),f)).status,413);
  assert.deepEqual(f.calls,[]);
  const q=stub({post,reserve:false});
  assert.equal((await run(req('PUT',mp4),q)).status,429);
  assert.deepEqual(q.calls.map(c=>c[0]),['reserve']);
});
test('failed upload never releases uncertain storage reservation',async()=>{
  const f=stub({post:{owner:'member1',kind:'video',status:'uploading'},failUpload:true});
  assert.equal((await run(req('PUT',mp4),f)).status,503);
  assert.deepEqual(f.calls.map(c=>c[0]),['reserve','upload']);
});
test('pending video visible only to owner or admin; approved to authorized members',async()=>{
  for(const status of ['uploading','pending','rejected','removed']) {
    const f=stub({actor:{uid:'other',member:true},post:{owner:'member1',kind:'video',status}});
    assert.equal((await run(req(),f)).status,403);assert.deepEqual(f.calls,[]);
  }
  const pending=stub({actor:{uid:'moderator',member:true,admin:true},post:{owner:'member1',kind:'video',status:'pending'}});
  assert.equal((await run(req(),pending)).status,200);
  const approved=stub({actor:{uid:'other',member:true},post:{owner:'member1',kind:'video',status:'approved'}});
  const resp=await run(req(),approved);
  assert.equal(resp.status,200);
  assert.equal(resp.headers.get('Cache-Control'),'private, no-store');
  assert.deepEqual(new Uint8Array(await resp.arrayBuffer()),mp4);
});
test('exhausted playback quota never calls storage; size mismatch fails closed',async()=>{
  const q=stub({allowedSize:0});
  assert.equal((await run(req(),q)).status,429);
  assert.deepEqual(q.calls.map(c=>c[0]),['downloadQuota']);
  const m=stub({allowedSize:mp4.length+1});
  assert.equal((await run(req(),m)).status,503);
});
test('only owner or admin can delete removed video; in-flight upload retains capacity',async()=>{
  const post={owner:'member1',kind:'video',status:'removed'};
  const f=stub({post,actor:{uid:'other',member:true}});
  assert.equal((await run(req('DELETE'),f)).status,403);
  assert.deepEqual(f.calls,[]);
  const inFlight=stub({post,deleteState:-1});
  assert.equal((await run(req('DELETE'),inFlight)).status,409);
  assert.deepEqual(inFlight.calls,[]);
  const admin=stub({post,actor:{uid:'admin',member:true,admin:true}});
  assert.equal((await run(req('DELETE'),admin)).status,204);
  assert.deepEqual(admin.calls.map(c=>c[0]),['remove','release']);
});
test('Firebase gateway checks verified email and admission, sanctions and admin on each request',async()=>{
  const calls=[];
  const access=firebaseAccess('ma-production-vip','public-web-key',async (url,opts)=>{
    calls.push([url,opts]);
    if(url.includes('accounts:lookup'))return Response.json({users:[{localId:'member1',emailVerified:true}]});
    if(url.includes('chatAccess'))return Response.json({fields:{enabled:{booleanValue:true}}});
    if(url.includes('chatSanctions'))return Response.json({fields:{mode:{stringValue:'mute'}}});
    if(url.includes('chatAdmins'))return new Response(null,{status:404});
    return Response.json({fields:{owner:{stringValue:'member1'},kind:{stringValue:'video'},status:{stringValue:'pending'}}});
  });
  assert.deepEqual(await access.authenticate(token),{uid:'member1',member:true,banned:false,muted:true,admin:false});
  assert.deepEqual(await access.getPost(token,id),{owner:'member1',kind:'video',status:'pending'});
  assert.equal(calls.length,5);
  assert.ok(calls.slice(1).every(([url,opts])=>url.includes('ma-production-vip')&&opts.headers.Authorization==='Bearer '+token));
});
test('Firebase permission failures cannot be treated as missing sanction information',async()=>{
  const access=firebaseAccess('ma-production-vip','key',async url=>{
    if(url.includes('accounts:lookup'))return Response.json({users:[{localId:'member1',emailVerified:true}]});
    if(url.includes('chatAccess'))return Response.json({fields:{enabled:{booleanValue:true}}});
    return new Response(null,{status:403});
  });
  await assert.rejects(access.authenticate(token));
});

test('deployed default pilot blocks all ordinary members before touching post or storage',async()=>{
  const fixture=stub({actor:{uid:'member1',member:true},post:{owner:'member1',kind:'video',status:'uploading'}});
  fixture.deps.getPost=async()=>{throw Error('post lookup must not run for an ordinary member');};
  for (const method of ['PUT','GET','DELETE']) {
    const response=await handle(req(method,method==='PUT'?mp4:undefined),fixture.deps,[origin]);
    assert.equal(response.status,403);
    assert.equal((await response.json()).error,'admin_pilot_only');
  }
  assert.deepEqual(fixture.calls,[]);
  const admin=stub({actor:{uid:'member1',member:true,admin:true},post:{owner:'member1',kind:'video',status:'uploading'}});
  assert.equal((await handle(req('PUT',mp4),admin.deps,[origin],{adminOnly:true})).status,204);
  const playback=stub({actor:{uid:'member1',member:true,admin:true},post:{owner:'member1',kind:'video',status:'pending'}});
  assert.equal((await handle(req(),playback.deps,[origin])).status,200);
  assert.equal((await handle(req('DELETE'),playback.deps,[origin])).status,204);
  const muted=stub({actor:{uid:'member1',member:true,admin:true,muted:true},post:{owner:'member1',kind:'video',status:'uploading'}});
  assert.equal((await handle(req('PUT',mp4),muted.deps,[origin])).status,403);
  assert.deepEqual(muted.calls,[]);
});
