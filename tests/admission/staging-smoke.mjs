/** Update 34: reproducible smoke test; live mode is locked to the dedicated test project. */
import assert from 'node:assert/strict';
import {randomUUID, randomBytes, createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, signInWithEmailAndPassword, signOut} from 'firebase/auth';
import {getFirestore, terminate, doc, collection, getDocFromServer, getDocsFromServer,
  setDoc, updateDoc, deleteDoc, query, where, orderBy, limit, serverTimestamp} from 'firebase/firestore';

const STAGING=process.env.FIREBASE_PROJECT_ID;
// Bind live tests to the approved staging project without publishing its identifier.
const stageFingerprint='f0ebe956e39252ef694673bfca27eca726b56348d5f6c398b4da1a03af15b3e9';
const isApprovedStage=()=>typeof STAGING==='string'&&createHash('sha256').update(STAGING).digest('hex')===stageFingerprint;
const MUSIC='موسيقيون', SOCIAL='خبراء سوشيال ميديا', ACTORS='ممثلون';
const prefix='u34test-'+randomUUID().replaceAll('-','').slice(0,20);
const roles=['boss','music','social','pending','legacy','sanctioned','unverified'];
const uid=Object.fromEntries(roles.map(r=>[r,`${prefix}-${r}`]));
const email=r=>`${uid[r]}@example.test`;
const access=r=>`chatAccess/${uid[r]}`;
const request=r=>`vipAdmissionRequestsV1/${uid[r]}`;
const membership=r=>`vipProfessionMembershipsV1/${uid[r]}`;
const sanction=r=>`chatSanctions/${uid[r]}`;
const message=(room,id)=>`vipProfessionRoomsV1/${room}/messages/${prefix}-${id}`;
const paths=new Set();
const tick=()=>serverTimestamp();
const state=(r,grants=[],pending=[],blocked=[])=>({uid:uid[r],grants,pending,blocked,updatedAt:tick()});
const chat=r=>({senderUid:uid[r],text:'Synthetic smoke test '+prefix,createdAt:tick()});
const appForm=(r,profession,status)=>({uid:uid[r],name:'Test '+r,email:email(r),profession,
  region:'Test',bio:'Synthetic only',consent:true,state:status,createdAt:new Date(),
  reviewedAt:status==='approved'?new Date():null});
let passed=0;
async function check(label, allowed, action){
  try {await action(); if(!allowed) throw new Error('Unexpected permission');}
  catch(e){if(allowed || e?.code!=='permission-denied'){
    throw new Error(`${label}: expected ${allowed?'success':'permission-denied'}; got ${e?.code||e?.message||'error'}`);
  }}
  console.log(`PASS ${++passed}: ${label}`);
}
async function checks(driver){
  const {seed,remove,clients}=driver;
  const remember=p=>(paths.add(p),p);
  const put=(r,p,v)=>setDoc(doc(clients[r],remember(p)),v);
  const patch=(r,p,v)=>updateDoc(doc(clients[r],remember(p)),v);
  const get=(r,p)=>getDocFromServer(doc(clients[r],p));
  const del=(r,p)=>deleteDoc(doc(clients[r],p));
  const room=(r,room,n=100)=>getDocsFromServer(query(collection(clients[r],'vipProfessionRoomsV1',room,'messages'),orderBy('createdAt','desc'),limit(n)));
  const primary=(r,room)=>getDocsFromServer(query(collection(clients[r],'vipAdmissionRequestsV1'),where('profession','==',room),where('state','==','approved'),limit(50)));
  const by=(r,field,room)=>getDocsFromServer(query(collection(clients[r],'vipProfessionMembershipsV1'),where(field,'array-contains',room),limit(50)));
  const allow=(label,action)=>check(label,true,action);
  const deny=(label,action)=>check(label,false,action);
  for(const r of ['boss','music','social','legacy','sanctioned','unverified']) await seed(remember(access(r)),{enabled:true});
  await seed(remember(`chatAdmins/${uid.boss}`),{enabled:true});
  await seed(remember(request('music')),appForm('music',MUSIC,'approved'));
  await seed(remember(request('social')),appForm('social',SOCIAL,'approved'));
  await seed(remember(request('pending')),appForm('pending',MUSIC,'pending'));
  await seed(remember(request('sanctioned')),appForm('sanctioned',MUSIC,'approved'));
  await seed(remember(request('unverified')),appForm('unverified',MUSIC,'approved'));
  await seed(remember(sanction('sanctioned')),{mode:'ban'});
  await allow('music writes to own approved profession',()=>put('music',message(MUSIC,'a'),chat('music')));
  await allow('social writes to own approved profession',()=>put('social',message(SOCIAL,'b'),chat('social')));
  await allow('music reads ordered latest 100 messages',()=>room('music',MUSIC));
  await allow('social reads ordered latest 100 messages',()=>room('social',SOCIAL));
  await deny('music cannot list another profession',()=>room('music',SOCIAL));
  await deny('music cannot read another profession directly',()=>get('music',message(SOCIAL,'b')));
  await deny('music cannot write another profession',()=>put('music',message(SOCIAL,'denied'),chat('music')));
  await deny('social cannot read music directly',()=>get('social',message(MUSIC,'a')));
  await deny('spoofed sender denied',()=>put('music',message(MUSIC,'spoof'),chat('social')));
  await deny('unknown profession denied',()=>put('music',message('unknown','bad'),chat('music')));
  await deny('message query over 100 denied',()=>room('music',MUSIC,101));
  await deny('pending verified applicant denied',()=>room('pending',MUSIC));
  await deny('legacy member without profession denied',()=>room('legacy',MUSIC));
  await deny('sanctioned approved member denied',()=>room('sanctioned',MUSIC));
  await deny('unverified member denied despite admission',()=>room('unverified',MUSIC));
  await deny('anonymous client denied',()=>room('anonymous',MUSIC));
  await deny('ordinary account cannot query approved applications',()=>primary('music',MUSIC));
  await allow('boss queries approved applications by profession',()=>primary('boss',MUSIC));
  await deny('member cannot self-grant extra profession',()=>put('music',membership('music'),state('music',[SOCIAL])));
  await allow('member requests an extra profession',()=>put('music',membership('music'),state('music',[],[SOCIAL])));
  await allow('boss queries pending requests',()=>by('boss','pending',SOCIAL));
  await deny('ordinary member cannot query pending membership list',()=>by('social','pending',SOCIAL));
  await deny('pending extra request grants no access',()=>room('music',SOCIAL));
  await deny('member cannot approve own request',()=>patch('music',membership('music'),{grants:[SOCIAL],pending:[],updatedAt:tick()}));
  await allow('boss grants requested extra room',()=>put('boss',membership('music'),state('music',[SOCIAL])));
  await allow('boss queries granted memberships',()=>by('boss','grants',SOCIAL));
  await allow('approved extra room is readable',()=>room('music',SOCIAL));
  await allow('approved extra room is writable',()=>put('music',message(SOCIAL,'a2'),chat('music')));
  await deny('member cannot delete another message',()=>del('music',message(SOCIAL,'b')));
  await deny('member cannot alter existing message',()=>patch('music',message(MUSIC,'a'),{text:'altered'}));
  await allow('boss moderates message',()=>del('boss',message(SOCIAL,'b')));
  await allow('boss blocks primary room',()=>put('boss',membership('music'),state('music',[SOCIAL],[],[MUSIC])));
  await allow('boss queries blocked memberships',()=>by('boss','blocked',MUSIC));
  await deny('blocked primary room cannot be read',()=>room('music',MUSIC));
  await deny('blocked primary room cannot be written',()=>put('music',message(MUSIC,'blocked'),chat('music')));
  await deny('member cannot remove own block',()=>patch('music',membership('music'),{blocked:[],updatedAt:tick()}));
  await allow('extra room remains accessible during primary block',()=>room('music',SOCIAL));
  await allow('boss unblocks primary room',()=>put('boss',membership('music'),state('music',[SOCIAL])));
  await allow('unblocked primary room is readable',()=>room('music',MUSIC));
  await allow('member requests another profession',()=>patch('music',membership('music'),{pending:[ACTORS],updatedAt:tick()}));
  await allow('boss rejects new request',()=>put('boss',membership('music'),state('music',[SOCIAL])));
  await deny('rejected extra room remains inaccessible',()=>room('music',ACTORS));
  await seed(remember(sanction('music')),{mode:'ban'});
  await deny('global sanction revokes primary room',()=>room('music',MUSIC));
  await deny('global sanction revokes extra room',()=>room('music',SOCIAL));
  await remove(sanction('music'));
  await seed(remember(access('music')),{enabled:false});
  await deny('general VIP revocation denies primary room',()=>room('music',MUSIC));
  await deny('general VIP revocation denies extra room',()=>room('music',SOCIAL));
}

async function emulator(){
  if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||'')) throw new Error('Local emulator host required');
  const {initializeTestEnvironment}=await import('@firebase/rules-unit-testing');
  const dir=new URL('../../firebase/',import.meta.url);
  const admission=readFileSync(new URL('vip_admission.rules.txt',dir),'utf8');
  const rooms=readFileSync(new URL('vip_professional_rooms.rules.txt',dir),'utf8');
  const rules=`rules_version='2'; service cloud.firestore {match /databases/{database}/documents {${admission}\n${rooms}\nmatch /{document=**} {allow read,write:if false;}}}`;
  const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
  const clients=Object.fromEntries(roles.map(r=>[r,env.authenticatedContext(uid[r],{email:email(r),email_verified:r!=='unverified'}).firestore()]));
  clients.anonymous=env.unauthenticatedContext().firestore();
  try{await checks({clients,seed:(p,v)=>env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),p),v)),remove:p=>env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),p)))});}
  finally{for(const p of paths)await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),p))); await env.cleanup();}
}

async function live(){
  if(!isApprovedStage() || process.env.CONFIRM_UPDATE34_STAGING!==STAGING || !process.env.FIREBASE_WEB_API_KEY || process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT!==STAGING || process.env.GOOGLE_CLOUD_PROJECT && process.env.GOOGLE_CLOUD_PROJECT!==STAGING) throw new Error('Refusing live execution: explicit staging-only project confirmation and staging web API key required; no emulator or conflicting project allowed');
  const {initializeApp:adminInit,applicationDefault,deleteApp:adminDelete}=await import('firebase-admin/app');
  const {getAuth:adminAuth}=await import('firebase-admin/auth');
  const {getFirestore:adminDb}=await import('firebase-admin/firestore');
  const app=adminInit({projectId:STAGING,credential:applicationDefault()},prefix);
  const auth=adminAuth(app), db=adminDb(app), apps=[], created=[], clients={};
  const config={projectId:STAGING,apiKey:process.env.FIREBASE_WEB_API_KEY,authDomain:`${STAGING}.firebaseapp.com`};
  const cleanErrors=[];
  console.log('Staging synthetic run:',prefix);
  try{
    // No production access, keys, real email addresses, or existing user data. Generated passwords stay in memory.
    for(const r of roles){
      const password=randomBytes(32).toString('base64url')+'!aA1';
      await auth.createUser({uid:uid[r],email:email(r),emailVerified:r!=='unverified',password}); created.push(uid[r]);
      const client=initializeApp(config,`${prefix}-${r}`); apps.push(client);
      const result=await signInWithEmailAndPassword(getAuth(client),email(r),password);
      const token=await result.user.getIdTokenResult(true);
      assert.equal(token.claims.aud,STAGING,'Wrong auth project');
      assert.equal(result.user.uid,uid[r]); assert.equal(result.user.emailVerified,r!=='unverified');
      clients[r]=getFirestore(client);
    }
    const anonymous=initializeApp(config,`${prefix}-anonymous`); apps.push(anonymous); clients.anonymous=getFirestore(anonymous);
    await checks({clients,seed:(p,v)=>db.doc(p).set(v),remove:p=>db.doc(p).delete()});
  }finally{
    // Only uniquely prefixed fixture documents/accounts are removed. Never clear a collection or database.
    for(const p of paths)try{await db.doc(p).delete();}catch{cleanErrors.push('document');}
    for(const c of apps)try{await signOut(getAuth(c));await terminate(getFirestore(c));await deleteApp(c);}catch{cleanErrors.push('client');}
    for(const id of created)try{await auth.deleteUser(id);}catch{cleanErrors.push('auth user');}
    try{await db.terminate();await adminDelete(app);}catch{cleanErrors.push('admin client');}
    if(cleanErrors.length)throw new Error('Cleanup incomplete for '+prefix+': '+cleanErrors.join(', '));
  }
}
const mode=process.argv[2];
try{
  if(mode==='--emulator')await emulator();
  else if(mode==='--live-staging')await live();
  else throw new Error('Specify --emulator or --live-staging');
  console.log(`PASS: ${passed} Update 34 checks; synthetic fixture cleanup complete (${mode})`);
}catch(e){console.error('FAIL:',e?.code||e?.message||'unknown');process.exitCode=1;}
