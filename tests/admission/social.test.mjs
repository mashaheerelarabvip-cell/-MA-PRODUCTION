import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,collection,setDoc,getDoc,getDocs,updateDoc,deleteDoc,writeBatch,serverTimestamp,query,limit,getCountFromServer} from 'firebase/firestore';
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
if(process.env.FULL_STAGING_RULES_FILE&&!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Full staging rules require local emulator');
const rules=process.env.FULL_STAGING_RULES_FILE?fs.readFileSync(process.env.FULL_STAGING_RULES_FILE,'utf8'):`rules_version='2'; service cloud.firestore { match /databases/{database}/documents {
  ${f('vip_admission.rules.txt')}\n${f('vip_professional_rooms.rules.txt')}\n${f('vip_member_social.rules.txt')}
  match /{document=**} {allow read,write: if false;}
}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(id,verified=true)=>env.authenticatedContext(id,{email:id+'@example.test',email_verified:verified}).firestore();
const [alice,bob,carol,legacy,muted,unverified,pending]=['alice','bob','carol','legacy','muted','unverified','pending'].map(r=>user(r,r!=='unverified'));
const anonymous=env.unauthenticatedContext().firestore();
const ref=(db,u,k,v)=>doc(db,'vipMemberSocialV1',u,k,v);
const follow=(db,a,b)=>ref(db,a,'following',b), follower=(db,a,b)=>ref(db,b,'followers',a), like=(db,a,b)=>ref(db,b,'likes',a);
const edge=()=>({createdAt:serverTimestamp()});
const batchFollow=(db,a,b,create=true,extra={})=>{const batch=writeBatch(db);if(create){batch.set(follow(db,a,b),{...edge(),...extra});batch.set(follower(db,a,b),edge());}else{batch.delete(follow(db,a,b));batch.delete(follower(db,a,b));}return batch.commit();};
const list=(db,u,k,n=50)=>getDocs(query(collection(db,'vipMemberSocialV1',u,k),limit(n)));
const count=(db,u,k)=>getCountFromServer(query(collection(db,'vipMemberSocialV1',u,k),limit(5000)));
let pass=0;const yes=async p=>{await assertSucceeds(p);pass++;},no=async p=>{await assertFails(p);pass++;};
try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();for(const r of ['alice','bob','carol','legacy','muted','unverified'])await setDoc(doc(db,'chatAccess',r),{enabled:true}); await setDoc(doc(db,'chatSanctions','muted'),{mode:'mute'});});
  await no(batchFollow(anonymous,'alice','bob'));
  await no(batchFollow(pending,'pending','bob'));
  await no(batchFollow(unverified,'unverified','bob'));
  await no(batchFollow(muted,'muted','bob'));
  await no(batchFollow(alice,'alice','muted'));
  await no(batchFollow(alice,'alice','pending'));
  await no(batchFollow(alice,'alice','alice'));
  await no(batchFollow(alice,'bob','carol'));
  await no(setDoc(follow(alice,'alice','bob'),edge()));
  await no(setDoc(follower(alice,'alice','bob'),edge()));
  await no(batchFollow(alice,'alice','bob',true,{spoof:true}));
  await yes(batchFollow(alice,'alice','bob'));
  await yes(batchFollow(bob,'bob','alice'));
  await yes(batchFollow(legacy,'legacy','bob'));
  await no(batchFollow(alice,'alice','bob')); // cannot update the existing pair
  await yes(getDoc(follow(alice,'alice','bob')));
  await yes(getDoc(follower(bob,'alice','bob')));
  await yes(list(carol,'bob','followers'));
  await yes(list(carol,'alice','following'));
  await yes(count(carol,'bob','followers'));
  assert.equal((await count(carol,'bob','followers')).data().count,2);pass++;
  await no(getDocs(collection(alice,'vipMemberSocialV1','bob','followers')));
  await no(list(alice,'bob','followers',5001));
  await no(list(anonymous,'bob','followers'));
  await no(list(pending,'bob','followers'));
  await no(list(unverified,'bob','followers'));
  await no(list(muted,'bob','followers'));
  await no(list(alice,'pending','followers'));
  await no(deleteDoc(follow(alice,'alice','bob')));
  await no(deleteDoc(follower(bob,'alice','bob')));
  await no(batchFollow(carol,'alice','bob',false));
  await no(updateDoc(follow(alice,'alice','bob'),{createdAt:serverTimestamp()}));
  await yes(batchFollow(bob,'alice','bob',false)); // recipient can remove follower
  assert.equal((await count(carol,'bob','followers')).data().count,1);pass++;
  await yes(batchFollow(alice,'alice','bob'));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatBlocks','bob','members','alice'),{}));
  await yes(batchFollow(alice,'alice','bob',false)); // removal works even after blocking
  await no(batchFollow(alice,'alice','bob'));
  await no(setDoc(like(alice,'alice','bob'),edge()));
  await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),'chatBlocks','bob','members','alice')));
  await yes(setDoc(like(alice,'alice','bob'),edge()));
  await no(setDoc(like(alice,'alice','bob'),edge()));
  await no(setDoc(like(alice,'alice','alice'),edge()));
  await no(setDoc(like(alice,'carol','bob'),edge()));
  await no(setDoc(like(alice,'alice','pending'),edge()));
  await no(setDoc(like(carol,'carol','bob'),{...edge(),name:'not allowed'}));
  await yes(setDoc(like(carol,'carol','bob'),edge()));
  await yes(list(alice,'bob','likes'));
  assert.equal((await count(alice,'bob','likes')).data().count,2);pass++;
  await no(deleteDoc(like(legacy,'alice','bob')));
  await yes(deleteDoc(like(bob,'alice','bob')));
  await yes(deleteDoc(like(carol,'carol','bob')));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','bob'),{enabled:false}));
  await no(list(alice,'bob','likes'));
  await no(list(bob,'alice','following'));
  await no(batchFollow(alice,'alice','bob'));
  await yes(batchFollow(legacy,'legacy','bob',false)); // active actor can remove revoked target
  console.log(`Member social: ${pass} assertions PASS`);
}finally{await env.cleanup();}
