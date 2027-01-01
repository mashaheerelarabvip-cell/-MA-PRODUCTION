// Cross-release verification. Live mode is hard-locked to the dedicated test project.
// Only uniquely named synthetic accounts/documents are created and removed.
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {initializeApp,deleteApp} from 'firebase/app';
import {getAuth,signInWithEmailAndPassword,signOut} from 'firebase/auth';
import {getFirestore,terminate,doc,collection,getDocFromServer,getDocsFromServer,
  getCountFromServer,query,orderBy,limit,setDoc,updateDoc,deleteDoc,writeBatch,
  serverTimestamp} from 'firebase/firestore';

const STAGING='ma-vip-update-34-test', DEMO='demo-vip-admission';
const tag='u36-smoke-'+randomBytes(10).toString('hex');
const roles=['fan','candidate','artist','reviewer','unverified'];
const uid=Object.fromEntries(roles.map(r=>[r,`${tag}-${r}`]));
const email=r=>`${uid[r]}@example.test`;
const music='موسيقيون', actors='ممثلون';
const now=()=>serverTimestamp();
const paths=new Set();
const remember=p=>(paths.add(p),p);
const ap=r=>`vipAudienceMembersV1/${uid[r]}`;
const dir=r=>`vipAudienceDirectoryV1/${uid[r]}`;
const access=r=>`chatAccess/${uid[r]}`;
const req=r=>`vipAdmissionRequestsV1/${uid[r]}`;
const roomMsg=`vipProfessionRoomsV1/${music}/messages/${tag}`;
const postId=randomBytes(10).toString('hex'),post=`vipAudiencePostsV1/${postId}`;
const posting=r=>`vipAudiencePostingV1/${uid[r]}`;
const report=`vipAudienceReportsV1/${postId}_${uid.candidate}`;
const edge=(scope,r,kind,t)=>`${scope}/${uid[r]}/${kind}/${uid[t]}`;
const audience='vipAudienceSocialV1', professional='vipMemberSocialV1';
let passed=0;
async function check(label,allowed,fn){
  try{await fn();if(!allowed)throw new Error('Unexpected permission');}
  catch(e){if(allowed||e?.code!=='permission-denied')throw new Error(`${label}: expected ${allowed?'success':'permission-denied'}; got ${e?.code||e?.message}`,{cause:e});}
  console.log(`PASS ${++passed}: ${label}`);
}
async function suite({clients,seed}){
  const d=(r,p)=>doc(clients[r],p);
  const get=(r,p)=>getDocFromServer(d(r,p));
  const put=(r,p,data)=>setDoc(d(r,remember(p)),data);
  const del=(r,p)=>deleteDoc(d(r,p));
  const list=(r,path,n=30)=>getDocsFromServer(query(collection(clients[r],path),limit(n)));
  const room=(r,name=music)=>getDocsFromServer(query(collection(clients[r],`vipProfessionRoomsV1/${name}/messages`),orderBy('createdAt','desc'),limit(100)));
  const feed=r=>getDocsFromServer(query(collection(clients[r],'vipAudiencePostsV1'),orderBy('createdAt','desc'),limit(50)));
  const join=r=>{const b=writeBatch(clients[r]);b.set(d(r,remember(ap(r))),{displayName:'Synthetic '+r,active:true,createdAt:now(),updatedAt:now()});b.set(d(r,remember(dir(r))),{active:true,updatedAt:now()});return b.commit()};
  const publish=r=>{const b=writeBatch(clients[r]);b.set(d(r,remember(post)),{authorUid:uid[r],text:'Synthetic staging check',createdAt:now()});b.set(d(r,remember(posting(r))),{lastPostId:postId,lastAt:now()});return b.commit()};
  const pair=(scope,r,t,kind='follow',create=true)=>{const b=writeBatch(clients[r]);const names=kind==='follow'?['following','followers']:['givenLikes','likes'];const x=d(r,remember(edge(scope,r,names[0],t))),y=d(r,remember(edge(scope,t,names[1],r)));if(create){b.set(x,{createdAt:now()});b.set(y,{createdAt:now()});}else{b.delete(x);b.delete(y);}return b.commit()};
  const admission=(r,profession,state='pending')=>({uid:uid[r],name:'Synthetic '+r,email:email(r),profession,region:'Test',bio:'Synthetic only',consent:true,state,createdAt:state==='pending'?now():new Date(),reviewedAt:state==='pending'?null:new Date()});
  const yes=(label,fn)=>check(label,true,fn), no=(label,fn)=>check(label,false,fn);
  // Admin seeding is solely for disposable, uniquely identified fixtures.
  await seed(remember(access('artist')),{enabled:true});
  await seed(remember(access('reviewer')),{enabled:true});
  await seed(remember(`chatAdmins/${uid.reviewer}`),{enabled:true});
  await seed(remember(req('artist')),admission('artist',music,'approved'));
  await yes('verified ordinary user can read own missing access document',()=>get('fan',access('fan')));
  await yes('verified ordinary user can read own missing admin document',()=>get('fan',`chatAdmins/${uid.fan}`));
  await yes('verified ordinary user can read own missing sanction document',()=>get('fan',`chatSanctions/${uid.fan}`));
  await yes('verified ordinary user can read own missing admission document',()=>get('fan',req('fan')));
  await no('ordinary user cannot read official access record',()=>get('fan',access('artist')));
  await no('ordinary user cannot self-grant VIP access',()=>put('fan',access('fan'),{enabled:true}));
  await no('ordinary user cannot self-grant admin access',()=>put('fan',`chatAdmins/${uid.fan}`,{enabled:true}));
  await no('anonymous user cannot read audience feed',()=>feed('anonymous'));
  await no('unverified account cannot join',()=>join('unverified'));
  await no('official artist cannot join audience',()=>join('artist'));
  await no('administrator cannot join as audience',()=>join('reviewer'));
  await no('ordinary account without profile cannot read feed',()=>feed('fan'));
  await yes('ordinary fan joins atomically',()=>join('fan'));
  await yes('ordinary candidate joins atomically',()=>join('candidate'));
  await yes('audience list uses UID-only directory',async()=>{const s=await get('fan',dir('candidate'));assert.deepEqual(Object.keys(s.data()).sort(),['active','updatedAt']);await list('fan','vipAudienceDirectoryV1');});
  await no('public audience profile bulk query denied',()=>list('fan','vipAudienceMembersV1'));
  await yes('ordinary fan reads candidate profile',()=>get('fan',ap('candidate')));
  await no('artist cannot read audience profile',()=>get('artist',ap('fan')));
  await yes('ordinary user posts atomically',()=>publish('fan'));
  await yes('ordinary candidate reads latest feed',()=>feed('candidate'));
  await no('artist cannot read audience feed',()=>feed('artist'));
  await yes('admin reads audience feed for moderation',()=>feed('reviewer'));
  await yes('candidate reports fan post',()=>put('candidate',report,{postId,reporterUid:uid.candidate,reason:'Synthetic report',createdAt:now()}));
  await no('fan cannot list moderation reports',()=>list('fan','vipAudienceReportsV1'));
  await yes('admin lists moderation reports',()=>list('reviewer','vipAudienceReportsV1'));
  await yes('admin resolves synthetic report',()=>del('reviewer',report));
  await yes('audience follow pair works',()=>pair(audience,'fan','candidate'));
  await yes('audience like pair works',()=>pair(audience,'fan','candidate','like'));
  await yes('bounded audience followers aggregate works',async()=>assert.equal((await getCountFromServer(query(collection(clients.candidate,`${audience}/${uid.candidate}/followers`),limit(5000)))).data().count,1));
  await no('fan cannot create professional follow',()=>pair(professional,'fan','artist'));
  await no('fan cannot query official profile follower list',()=>list('fan',`${professional}/${uid.artist}/followers`));
  await yes('artist posts to own profession',()=>put('artist',roomMsg,{senderUid:uid.artist,text:'Synthetic professional room check',createdAt:now()}));
  await yes('artist reads own professional room',()=>room('artist'));
  await no('fan cannot read professional room',()=>room('fan'));
  await no('fan cannot read professional message directly',()=>get('fan',roomMsg));
  await yes('candidate submits official application',()=>put('candidate',req('candidate'),admission('candidate',music)));
  await no('pending candidate cannot enter professional room',()=>room('candidate'));
  await yes('pending candidate retains ordinary audience access',()=>feed('candidate'));
  await yes('reviewer approves application and grants access atomically',()=>{const b=writeBatch(clients.reviewer);b.update(d('reviewer',req('candidate')),{state:'approved',reviewedAt:now()});b.set(d('reviewer',remember(access('candidate'))),{enabled:true});return b.commit()});
  await no('promoted candidate cannot read audience feed',()=>feed('candidate'));
  await no('promoted candidate cannot list ordinary audience',()=>list('candidate','vipAudienceDirectoryV1'));
  await no('ordinary fan cannot read promoted profile',()=>get('fan',ap('candidate')));
  await no('promoted candidate cannot create audience like',()=>pair(audience,'candidate','fan','like'));
  await yes('old audience follow can be removed atomically',()=>pair(audience,'fan','candidate','follow',false));
  await yes('old audience like can be removed atomically',()=>pair(audience,'fan','candidate','like',false));
  await yes('promoted candidate enters approved professional room',()=>room('candidate'));
  await no('promoted candidate cannot enter another profession',()=>room('candidate',actors));
  await yes('promoted candidate follows official artist',()=>pair(professional,'candidate','artist'));
  await yes('promoted candidate likes official artist',()=>put('candidate',edge(professional,'artist','likes','candidate'),{createdAt:now()}));
  await yes('official artist sees bounded professional follower aggregate',async()=>assert.equal((await getCountFromServer(query(collection(clients.artist,`${professional}/${uid.artist}/followers`),limit(5000)))).data().count,1));
  await no('fan cannot access the professional social graph',()=>list('fan',`${professional}/${uid.artist}/likes`));
  await yes('official member can close historical audience profile',()=>{const b=writeBatch(clients.candidate);b.update(d('candidate',ap('candidate')),{active:false,updatedAt:now()});b.delete(d('candidate',dir('candidate')));return b.commit()});
  await no('official member cannot reopen audience profile',()=>{const b=writeBatch(clients.candidate);b.update(d('candidate',ap('candidate')),{active:true,updatedAt:now()});b.set(d('candidate',dir('candidate')),{active:true,updatedAt:now()});return b.commit()});
}
const fragments=['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt'];
function isolatedRules(){
  const f=fragments.map(n=>readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8')).join('\n');
  // Minimal self-status reads observed in the existing staging baseline; not a copy
  // of all existing rules. Optional full rules file below is preferable before release.
  return `rules_version='2';service cloud.firestore {match /databases/{database}/documents {
  function ownStatus(uid) { return request.auth != null && request.auth.token.email_verified == true && request.auth.uid == uid; }
  match /chatAccess/{uid} { allow get: if ownStatus(uid); }
  match /chatAdmins/{uid} { allow get: if ownStatus(uid); }
  match /chatSanctions/{uid} { allow get: if ownStatus(uid); }
  ${f}\nmatch /{document=**} {allow read,write:if false;}}}`;
}
async function local(){
  if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw new Error('Refusing emulator test without explicit loopback FIRESTORE_EMULATOR_HOST');
  const {initializeTestEnvironment}=await import('@firebase/rules-unit-testing');
  const rules=process.env.FULL_STAGING_RULES_FILE?readFileSync(process.env.FULL_STAGING_RULES_FILE,'utf8'):isolatedRules();
  const env=await initializeTestEnvironment({projectId:DEMO,firestore:{rules}});
  const clients=Object.fromEntries(roles.map(r=>[r,env.authenticatedContext(uid[r],{email:email(r),email_verified:r!=='unverified'}).firestore()]));
  clients.anonymous=env.unauthenticatedContext().firestore();
  try{await suite({clients,seed:(p,v)=>env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),p),v))});}
  finally{try{for(const p of paths)await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),p)));}finally{await env.cleanup();}}
}
async function live(){
  const env=process.env;
  if(env.CONFIRM_STAGING_PROJECT!==STAGING||env.FIREBASE_PROJECT_ID!==STAGING||!env.FIREBASE_WEB_API_KEY||env.FIRESTORE_EMULATOR_HOST||env.FIREBASE_AUTH_EMULATOR_HOST||[env.GCLOUD_PROJECT,env.GOOGLE_CLOUD_PROJECT].some(p=>p&&p!==STAGING))throw new Error('Refusing live mode: dedicated test project, explicit confirmation and its web API key only');
  const {initializeApp:adminInit,applicationDefault,deleteApp:adminDelete}=await import('firebase-admin/app');
  const {getAuth:adminAuth}=await import('firebase-admin/auth');
  const {getFirestore:adminDb}=await import('firebase-admin/firestore');
  const app=adminInit({projectId:STAGING,credential:applicationDefault()},tag);
  const auth=adminAuth(app),db=adminDb(app),apps=[],created=[],clients={},errors=[];
  console.log('Synthetic staging run:',tag);
  try{
    for(const r of roles){
      const password=randomBytes(32).toString('base64url')+'!aA1';
      await auth.createUser({uid:uid[r],email:email(r),password,emailVerified:r!=='unverified'});created.push(uid[r]);
      const client=initializeApp({projectId:STAGING,apiKey:env.FIREBASE_WEB_API_KEY,authDomain:STAGING+'.firebaseapp.com'},tag+'-'+r);apps.push(client);
      const result=await signInWithEmailAndPassword(getAuth(client),email(r),password);
      const token=await result.user.getIdTokenResult(true);
      assert.equal(token.claims.aud,STAGING,'Wrong token project');assert.equal(result.user.uid,uid[r]);assert.equal(result.user.emailVerified,r!=='unverified');
      clients[r]=getFirestore(client);
    }
    const anon=initializeApp({projectId:STAGING,apiKey:env.FIREBASE_WEB_API_KEY,authDomain:STAGING+'.firebaseapp.com'},tag+'-anonymous');apps.push(anon);clients.anonymous=getFirestore(anon);
    await suite({clients,seed:(p,v)=>db.doc(p).set(v)});
  }finally{
    // No collection-wide deletion. Keep an audit tag in logs if cleanup fails.
    for(const p of paths)try{await db.doc(p).delete()}catch{errors.push('document')}
    for(const c of apps)try{await signOut(getAuth(c));await terminate(getFirestore(c));await deleteApp(c)}catch{errors.push('client')}
    for(const id of created)try{await auth.deleteUser(id)}catch{errors.push('account')}
    try{await db.terminate();await adminDelete(app)}catch{errors.push('admin client')}
    if(errors.length)throw new Error('Synthetic cleanup incomplete ('+tag+'): '+errors.join(', '));
  }
}
const mode=process.argv[2];
try{
  if(mode==='--emulator')await local();
  else if(mode==='--live-staging')await live();
  else throw new Error('Specify --emulator or --live-staging');
  console.log(`PASS: ${passed} chained Update 34–36 checks; synthetic cleanup complete (${mode})`);
}catch(e){console.error('FAIL:',e?.message||'unknown');process.exitCode=1;}
