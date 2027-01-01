import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDocs,query,where,limit,writeBatch,updateDoc,setDoc,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const fragments=['vip_admission','vip_professional_rooms','vip_member_social','vip_audience','vip_audience_post_likes','vip_audience_comments','vip_audience_moderation'];
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${fragments.map(n=>fs.readFileSync(new URL('../../firebase/'+n+'.rules.txt',import.meta.url),'utf8')).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const admin=user('admin'),second=user('second'),artist=user('artist'),audience=user('audience'),disabled=user('disabled'),noAccess=user('noAccess'),sanctioned=user('sanctioned'),unverified=user('admin',false),anon=env.unauthenticatedContext().firestore();
const admission=(db,n=50)=>query(collection(db,'vipAdmissionRequestsV1'),where('state','==','pending'),limit(n));
const posts=(db,n=50)=>query(collection(db,'vipAudienceReportsV1'),limit(n));
const comments=(db,n=50)=>query(collection(db,'vipAudienceCommentReportsV1'),limit(n));
const rooms=(db,n=50)=>query(collection(db,'vipProfessionMembershipsV1'),where('pending','array-contains','موسيقيون'),limit(n));
const receipts=(db,n=50)=>query(collection(db,'vipAudienceModerationLogV1'),limit(n));
const queries=[admission,posts,comments,rooms,receipts];
const id=(p,n)=>p+String(n).padStart(19,'0');
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};
try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['admin','second','artist','disabled','sanctioned','noAccess'])b.set(doc(db,'chatAccess',uid),{enabled:uid!=='noAccess'});
    for(const uid of ['admin','second','disabled','sanctioned','noAccess'])b.set(doc(db,'chatAdmins',uid),{enabled:uid!=='disabled'});
    b.set(doc(db,'chatSanctions','sanctioned'),{mode:'mute'});
    b.set(doc(db,'vipAudienceMembersV1','audience'),{displayName:'Synthetic audience',active:true,createdAt:base,updatedAt:base});
    b.set(doc(db,'vipAudienceDirectoryV1','audience'),{active:true,updatedAt:base});
    for(let i=0;i<55;i++)b.set(doc(db,'vipAdmissionRequestsV1','pending'+i),{uid:'pending'+i,state:'pending',createdAt:base});
    b.set(doc(db,'vipAdmissionRequestsV1','approved'),{uid:'approved',state:'approved',createdAt:base});
    for(let i=0;i<55;i++){const p=id('P',i);b.set(doc(db,'vipAudienceReportsV1',p+'_audience'),{postId:p,reporterUid:'audience',reason:'Synthetic',createdAt:base});}
    for(let i=0;i<3;i++){const p=id('P',i),c=id('C',i);b.set(doc(db,'vipAudienceCommentReportsV1',p+'_'+c+'_audience'),{postId:p,commentId:c,reporterUid:'audience',reason:'Synthetic',createdAt:base});}
    b.set(doc(db,'vipProfessionMembershipsV1','artist'),{uid:'artist',pending:['موسيقيون'],grants:[],blocked:[],updatedAt:base});
    await b.commit();
  });
  for(const [fn,expected] of [[admission,50],[posts,50],[comments,3],[rooms,1],[receipts,0]]){
    assert.equal((await yes(getDocs(fn(admin)))).size,expected);checks++;
    await no(getDocs(fn(admin,51)));
    for(const db of [artist,audience,disabled,noAccess,sanctioned,unverified,anon])await no(getDocs(fn(db)));
  }
  // A dashboard query cannot become an unbounded export or grant a new privilege.
  for(const path of ['vipAdmissionRequestsV1','vipAudienceReportsV1','vipAudienceCommentReportsV1','vipProfessionMembershipsV1','vipAudienceModerationLogV1'])
    await no(getDocs(collection(admin,path)));
  await no(setDoc(doc(audience,'chatAdmins','audience'),{enabled:true}));
  await no(setDoc(doc(artist,'chatAdmins','artist'),{enabled:true}));
  await no(setDoc(doc(admin,'chatAdmins','audience'),{enabled:true})); // no grant in these fragments
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'chatAdmins','admin'),{enabled:false}));
  for(const fn of queries){await no(getDocs(fn(admin)));await yes(getDocs(fn(second)));}
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatSanctions','second'),{mode:'ban'}));
  for(const fn of queries)await no(getDocs(fn(second)));
  console.log(`PASS: ${checks} admin dashboard query and role-separation assertions (offline fragment rules).`);
}finally{await env.cleanup();}
