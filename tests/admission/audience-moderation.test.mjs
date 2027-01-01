import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,deleteDoc,updateDoc,writeBatch,query,orderBy,limit,serverTimestamp,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const fragments=['vip_admission','vip_professional_rooms','vip_member_social','vip_audience','vip_audience_post_likes','vip_audience_comments','vip_audience_moderation'];
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${fragments.map(n=>fs.readFileSync(new URL('../../firebase/'+n+'.rules.txt',import.meta.url),'utf8')).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const admin=user('admin'),admin2=user('admin2'),actor=user('actor'),artist=user('artist'),disabled=user('disabled'),banned=user('banned'),unverified=user('admin',false),anon=env.unauthenticatedContext().firestore();
const id=(p,n)=>p+String(n).padStart(19,'0');
const p1=id('P',1),p2=id('P',2),p3=id('P',3),p4=id('P',4),c1=id('C',1),c2=id('C',2),c3=id('C',3);
const post=(db,p)=>doc(db,'vipAudiencePostsV1',p);
const comment=(db,p,c)=>doc(db,'vipAudiencePostsV1',p,'comments',c);
const reportId=(p,c,uid='actor')=>c?`${p}_${c}_${uid}`:`${p}_${uid}`;
const report=(db,p,c,uid='actor')=>doc(db,c?'vipAudienceCommentReportsV1':'vipAudienceReportsV1',reportId(p,c,uid));
const log=(db,n)=>doc(db,'vipAudienceModerationLogV1',id('L',n));
const receipt=(p,c,action,reviewer='admin',uid='actor')=>({kind:c?'comment':'post',reportId:reportId(p,c,uid),postId:p,commentId:c||'',action,reviewerUid:reviewer,createdAt:serverTimestamp()});
const collectionQuery=(db,n=50)=>query(collection(db,'vipAudienceModerationLogV1'),orderBy('createdAt','desc'),limit(n));
const flag=(db,p,c,uid='actor')=>setDoc(report(db,p,c,uid),{postId:p,...(c?{commentId:c}:{}),reporterUid:uid,reason:'Synthetic reason',createdAt:serverTimestamp()});
const decide=(db,n,p,c,action,{reviewer='admin',reporter='actor',remove=action==='removed',close=true,extra={}}={})=>{
  const b=writeBatch(db);
  if(remove)b.delete(c?comment(db,p,c):post(db,p));
  if(close)b.delete(report(db,p,c,reporter));
  b.set(log(db,n),{...receipt(p,c,action,reviewer,reporter),...extra});
  return b.commit();
};
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};
try {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['actor','author']){
      b.set(doc(db,'vipAudienceMembersV1',uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(doc(db,'vipAudienceDirectoryV1',uid),{active:true,updatedAt:base});
    }
    for(const uid of ['admin','admin2','artist','disabled','banned'])b.set(doc(db,'chatAccess',uid),{enabled:true});
    for(const uid of ['admin','admin2','disabled','banned'])b.set(doc(db,'chatAdmins',uid),{enabled:uid!=='disabled'});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    for(const p of [p1,p2,p3,p4])b.set(post(db,p),{authorUid:'author',text:'Synthetic post',createdAt:base});
    for(const [p,c] of [[p1,c1],[p1,c2],[p2,c3]])b.set(comment(db,p,c),{authorUid:'author',text:'Synthetic comment',createdAt:base});
    await b.commit();
  });
  await yes(flag(actor,p1,c1));await yes(flag(actor,p1,c2));await yes(flag(actor,p1,''));await yes(flag(actor,p2,c3));await yes(flag(actor,p3,''));await yes(flag(actor,p4,''));
  await no(getDoc(report(actor,p1,c1)));await no(getDoc(report(artist,p1,c1)));await no(getDoc(report(banned,p1,c1)));
  await yes(getDoc(report(admin,p1,c1)));await yes(getDoc(report(admin,p1,'')));
  await no(decide(actor,1,p1,c1,'removed',{reviewer:'actor'}));
  await no(decide(artist,1,p1,c1,'dismissed',{reviewer:'artist'}));
  await no(decide(disabled,1,p1,c1,'dismissed',{reviewer:'disabled'}));
  await no(decide(banned,1,p1,c1,'dismissed',{reviewer:'banned'}));
  await no(decide(unverified,1,p1,c1,'dismissed'));
  await no(decide(anon,1,p1,c1,'dismissed'));
  await no(decide(admin,1,p1,c1,'removed',{reviewer:'admin2'}));
  await no(decide(admin,1,p1,c1,'removed',{close:false}));
  await no(decide(admin,1,p1,c1,'removed',{remove:false}));
  await no(decide(admin,1,p1,c1,'dismissed',{remove:true}));
  await no(decide(admin,1,p1,c1,'unknown',{remove:false}));
  await no(decide(admin,1,p1,c1,'removed',{extra:{postId:p2}}));
  await no(decide(admin,1,p1,c1,'removed',{extra:{commentId:c2}}));
  await no(decide(admin,1,p1,c1,'removed',{extra:{reason:'Injected private text'}}));
  await no(decide(admin,1,p1,c1,'removed',{extra:{createdAt:Timestamp.fromMillis(1000)}}));
  await no(decide(admin,1,p1,c1,'removed',{extra:{reportId:reportId(p1,c2)}}));
  await no(setDoc(log(admin,1),receipt(p1,c1,'dismissed')));
  await yes(decide(admin,1,p1,c1,'removed'));
  assert.equal((await yes(getDoc(comment(admin,p1,c1)))).exists(),false);checks++;
  assert.equal((await yes(getDoc(report(admin,p1,c1)))).exists(),false);checks++;
  assert.equal((await yes(getDoc(post(admin,p1)))).exists(),true);checks++;
  assert.equal((await yes(getDoc(log(admin,1)))).data().action,'removed');checks++;
  await no(decide(admin2,2,p1,c1,'removed',{reviewer:'admin2'})); // another reviewer already processed
  await yes(decide(admin2,2,p1,c2,'dismissed',{reviewer:'admin2'}));
  assert.equal((await yes(getDoc(comment(admin,p1,c2)))).exists(),true);checks++;
  await yes(decide(admin,3,p1,'','dismissed'));
  await yes(flag(actor,p1,'')); // a new report can be investigated after dismissal
  await yes(decide(admin,4,p1,'','dismissed'));
  await yes(decide(admin,5,p3,'','removed'));
  assert.equal((await yes(getDoc(post(admin,p3)))).exists(),false);checks++;
  // Missing parent with historical orphan comment: can dismiss, no claim of deletion.
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(post(ctx.firestore(),p2)));
  await no(getDoc(comment(admin,p2,c3)));
  await yes(decide(admin,6,p2,c3,'dismissed'));
  // Missing post can be dismissed, but cannot be declared newly removed.
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(post(ctx.firestore(),p4)));
  await no(decide(admin,7,p4,'','removed'));
  await yes(decide(admin,7,p4,'','dismissed'));
  for(const db of [actor,artist,disabled,banned,unverified,anon]){await no(getDoc(log(db,1)));await no(getDocs(collectionQuery(db)));}
  await yes(getDoc(log(admin2,1)));assert.equal((await yes(getDocs(collectionQuery(admin)))).size,7);checks++;
  await no(getDocs(collectionQuery(admin,51)));await no(getDocs(collection(admin,'vipAudienceModerationLogV1')));
  await no(updateDoc(log(admin,1),{action:'dismissed'}));await no(deleteDoc(log(admin,1)));
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'chatAdmins','admin'),{enabled:false}));
  await no(getDocs(collectionQuery(admin)));await no(setDoc(log(admin,8),receipt(p1,'','dismissed')));
  await yes(getDocs(collectionQuery(admin2)));
  console.log(`PASS: ${checks} audience moderation and separation assertions (offline fragment rules).`);
}finally{await env.cleanup();}
