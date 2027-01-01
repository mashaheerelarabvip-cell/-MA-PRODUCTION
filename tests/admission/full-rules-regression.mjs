// Rehearse established VIP permissions against the byte-verified staging rules
// before and after inserting Updates 35 and 36. No production/live access.
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import {verifyRelease46Bytes} from './prepare-release46-rules.mjs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,getDoc,setDoc,collection,getDocs,query,limit,where,serverTimestamp,deleteDoc} from 'firebase/firestore';

if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||'')) throw Error('Refusing full-rule check without local emulator');
const before=process.env.BASELINE_STAGING_RULES_FILE,after=process.env.FULL_STAGING_RULES_FILE;
if(!before||!after||!process.env.EXPECTED_STAGING_BASELINE_SHA256)throw Error('Supply reviewed baseline, candidate, and expected baseline SHA-256');
const base=fs.readFileSync(before,'utf8'),candidate=fs.readFileSync(after,'utf8');
const hash=s=>createHash('sha256').update(s).digest('hex');
assert.equal(hash(base),process.env.EXPECTED_STAGING_BASELINE_SHA256,'Baseline does not match copied staging rules');
const footer='  match /{document=**} { allow read, write: if false; }\n }\n}\n';
assert.ok(base.endsWith(footer),'Unrecognized baseline footer; stop for review');
assert.ok(base.includes('function vaSigned()')&&base.includes('function vrMayEnter('),'Baseline must include admission and Update 34');
assert.ok(!base.includes('function vsActive(')&&!base.includes('function auOfficial('),'Baseline already contains new fragments');
const root=new URL('../../firebase/',import.meta.url);
const inserted=['vip_member_social.rules.txt','vip_audience.rules.txt'].map(n=>fs.readFileSync(new URL(n,root),'utf8')).join('\n')+'\n';
if(process.argv.includes('--release46'))verifyRelease46Bytes(fs.readFileSync(before),fs.readFileSync(after));
else assert.equal(candidate,base.slice(0,-footer.length)+inserted+footer,'Candidate must preserve all baseline bytes and add only the approved fragments');
console.log('Baseline SHA-256:',hash(base));console.log('Candidate SHA-256:',hash(candidate));
const artist='legacyArtist',peer='legacyPeer',reviewer='legacyReviewer',fan='ordinaryFan',unverified='unverifiedFan',banned='bannedArtist';
const room=artist+'_'+peer;
const roomMessage='legacyPrivateMessage';
const fixtures={
  ['chatAccess/'+artist]:{enabled:true},
  ['chatAccess/'+peer]:{enabled:true},
  ['chatAccess/'+reviewer]:{enabled:true},
  ['chatAccess/'+banned]:{enabled:true},
  ['chatAdmins/'+reviewer]:{enabled:true},
  ['chatSanctions/'+banned]:{mode:'ban'},
  ['vipCallAccess/'+artist]:{enabled:true},
  ['chatMessages/legacyPublic']:{uid:artist,text:'synthetic',hidden:false,createdAt:new Date()},
  ['chatProfiles/'+artist]:{name:'Synthetic Artist'},
  ['vipMemberProfilesV1/'+artist]:{profession:'موسيقيون',bio:'',region:'Test',updatedAt:new Date()},
  ['privateRooms/'+room]:{members:[artist,peer],requester:artist,recipient:peer,state:'active'},
  ['privateRooms/'+room+'/messages/'+roomMessage]:{uid:artist,kind:'text',text:'synthetic'},
  ['vipReelsV1/legacyReel']:{uid:artist,status:'active',createdAt:new Date()},
  ['vipLivePilot/stage']:{host:artist,state:'ended',title:'synthetic'},
  ['vipPkArenaV1/stage']:{state:'ended'},
  ['vipAudienceMembersV1/'+fan]:{displayName:'Synthetic Fan',active:true,createdAt:new Date(),updatedAt:new Date()},
  ['vipAudienceDirectoryV1/'+fan]:{active:true,updatedAt:new Date()},
};
async function run(label,rules){
 const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
 let passed=0;
 try{
   await env.clearFirestore(); // Local emulator ONLY; loopback guard above.
   await env.withSecurityRulesDisabled(async c=>{for(const [path,data] of Object.entries(fixtures))await setDoc(doc(c.firestore(),path),data)});
   const auth=(id,v=true)=>env.authenticatedContext(id,{email_verified:v,email:id+'@example.test'}).firestore();
   const clients={artist:auth(artist),peer:auth(peer),reviewer:auth(reviewer),fan:auth(fan),unverified:auth(unverified,false),banned:auth(banned),anon:env.unauthenticatedContext().firestore()};
   const yes=async(name,p)=>{await assertSucceeds(p).catch(e=>{throw Error(label+': '+name,{cause:e})});passed++;};
   const no=async(name,p)=>{await assertFails(p).catch(e=>{throw Error(label+': '+name,{cause:e})});passed++;};
   const read=(who,path)=>getDoc(doc(clients[who],path));
   for(const path of ['chatMessages/legacyPublic','chatProfiles/'+artist,'vipMemberProfilesV1/'+artist,'vipReelsV1/legacyReel','vipLivePilot/stage','vipPkArenaV1/stage']){
     await yes('artist reads '+path,read('artist',path));
     for(const role of ['fan','unverified','banned','anon']) await no(role+' cannot read '+path,read(role,path));
   }
   await yes('artist accesses private room',read('artist','privateRooms/'+room));
   await yes('peer reads private content',read('peer','privateRooms/'+room+'/messages/'+roomMessage));
   await yes('reviewer reads room metadata',read('reviewer','privateRooms/'+room));
   for(const role of ['reviewer','fan','unverified','banned','anon']) await no(role+' cannot read private content',read(role,'privateRooms/'+room+'/messages/'+roomMessage));
   await yes('artist reads permitted call access',read('artist','vipCallAccess/'+artist));
   await no('fan cannot read call access',read('fan','vipCallAccess/'+artist));
   await yes('fan can read own missing access',read('fan','chatAccess/'+fan));
   await no('fan cannot read another account access',read('fan','chatAccess/'+artist));
   await no('fan cannot self-grant role',setDoc(doc(clients.fan,'chatAccess',fan),{enabled:true}));
   await no('fan cannot acquire administrator role',setDoc(doc(clients.fan,'chatAdmins',fan),{enabled:true}));
   await no('fan cannot post in official chat',setDoc(doc(clients.fan,'chatMessages','syntheticDenied'),{uid:fan,text:'synthetic',createdAt:serverTimestamp(),hidden:false}));
   const okPost=doc(clients.artist,'chatMessages','syntheticAllowed');
   await yes('artist can still post in official chat',setDoc(okPost,{uid:artist,text:'synthetic',createdAt:serverTimestamp(),hidden:false}));
   await yes('reviewer can still moderate official chat',deleteDoc(doc(clients.reviewer,'chatMessages','syntheticAllowed')));
   await yes('artist bounded official message query',getDocs(query(collection(clients.artist,'chatMessages'),where('hidden','==',false),limit(50))));
   assert.equal(passed,48,'All legacy cases must complete');
   console.log(label+': '+passed+' legacy authorization checks PASS');
   return passed;
 }finally{try{await env.clearFirestore()}finally{await env.cleanup()}}
}
const mode=process.argv[2];
if(!['--baseline','--candidate'].includes(mode))throw Error('Specify --baseline or --candidate; run each in a fresh emulator process');
await run(mode==='--baseline'?'Baseline':'Candidate',mode==='--baseline'?base:candidate);
