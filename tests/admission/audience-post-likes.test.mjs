// Update 41 rule fragment: exact paired like/undo, counts, roles and blocks.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,deleteDoc,updateDoc,writeBatch,query,limit,serverTimestamp,getCountFromServer,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt','vip_audience_post_likes.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const actor=user('actor'),author=user('author'),other=user('other'),artist=user('artist'),reviewer=user('reviewer'),banned=user('banned'),unverified=user('actor',false),anon=env.unauthenticatedContext().firestore();
const p=(db,id)=>doc(db,'vipAudiencePostsV1',id);
const inc=(db,id,uid)=>doc(db,'vipAudiencePostsV1',id,'likes',uid);
const given=(db,uid,id)=>doc(db,'vipAudiencePostLikesV1',uid,'given',id);
const likes=(db,id,n=5000)=>query(collection(db,'vipAudiencePostsV1',id,'likes'),limit(n));
const first='A'.repeat(20),second='B'.repeat(20),third='C'.repeat(20),missing='D'.repeat(20);
const pair=(db,uid,id,create=true,extra={})=>{
  const b=writeBatch(db),a=inc(db,id,uid),g=given(db,uid,id);
  if(create){b.set(a,{createdAt:serverTimestamp(),...extra});b.set(g,{createdAt:serverTimestamp(),...extra});}
  else{b.delete(a);b.delete(g);}
  return b.commit();
};
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};

try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['actor','author','other','artist','reviewer','banned']){
      b.set(doc(db,'vipAudienceMembersV1',uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(doc(db,'vipAudienceDirectoryV1',uid),{active:true,updatedAt:base});
    }
    // Both sides have pending applications (worst-case status/document checks).
    b.set(doc(db,'vipAdmissionRequestsV1','actor'),{uid:'actor',state:'pending',profession:'ممثلون'});
    b.set(doc(db,'vipAdmissionRequestsV1','author'),{uid:'author',state:'pending',profession:'موسيقيون'});
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatAccess','reviewer'),{enabled:true});
    b.set(doc(db,'chatAdmins','reviewer'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(p(db,first),{authorUid:'author',text:'Synthetic one',createdAt:base});
    b.set(p(db,second),{authorUid:'actor',text:'Synthetic two',createdAt:base});
    b.set(p(db,third),{authorUid:'artist',text:'Historical artist',createdAt:base});
    await b.commit();
  });
  await no(pair(anon,'actor',first));await no(pair(unverified,'actor',first));
  await no(pair(artist,'artist',first));await no(pair(reviewer,'reviewer',first));await no(pair(banned,'banned',first));
  await no(pair(actor,'other',first));await no(pair(actor,'actor',second));
  await no(pair(actor,'actor',missing));await no(pair(actor,'actor',third));
  await no(pair(actor,'actor',first,true,{name:'spoof'}));
  await no(setDoc(inc(actor,first,'actor'),{createdAt:serverTimestamp()}));
  await no(setDoc(given(actor,'actor',first),{createdAt:serverTimestamp()}));
  // Profile likes are an independent namespace and must not affect post counts.
  const profileLike=writeBatch(actor);
  profileLike.set(doc(actor,'vipAudienceSocialV1','actor','givenLikes','author'),{createdAt:serverTimestamp()});
  profileLike.set(doc(actor,'vipAudienceSocialV1','author','likes','actor'),{createdAt:serverTimestamp()});
  await yes(profileLike.commit());
  assert.equal((await yes(getCountFromServer(likes(author,first)))).data().count,0);checks++;
  await yes(pair(actor,'actor',first));
  await no(pair(actor,'actor',first));
  const incoming=await yes(getDoc(inc(actor,first,'actor')));
  const marker=await yes(getDoc(given(actor,'actor',first)));
  assert.equal(incoming.data().createdAt.toMillis(),marker.data().createdAt.toMillis());checks++;
  assert.deepEqual(Object.keys(incoming.data()),['createdAt']);checks++;
  const count=await yes(getCountFromServer(likes(author,first)));
  assert.equal(count.data().count,1);checks++;
  await yes(getDocs(likes(other,first,20)));
  await no(getDocs(likes(other,first,5001)));await no(getDocs(collection(other,'vipAudiencePostsV1',first,'likes')));
  await no(getDocs(likes(artist,first)));await no(getDocs(likes(reviewer,first)));
  await no(getDoc(given(other,'actor',first)));await no(getDocs(query(collection(actor,'vipAudiencePostLikesV1','actor','given'),limit(20))));
  await no(updateDoc(inc(actor,first,'actor'),{createdAt:serverTimestamp()}));
  await no(deleteDoc(inc(actor,first,'actor')));await no(deleteDoc(given(actor,'actor',first)));
  await no(pair(other,'actor',first,false));await no(pair(author,'actor',first,false));
  await yes(pair(actor,'actor',first,false));
  assert.equal((await yes(getCountFromServer(likes(author,first)))).data().count,0);checks++;
  assert.equal((await yes(getDoc(doc(author,'vipAudienceSocialV1','author','likes','actor')))).exists(),true);checks++;
  await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'vipAudienceMembersV1','author'),{active:false}));
  await no(pair(actor,'actor',first));
  await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'vipAudienceMembersV1','author'),{active:true}));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatSanctions','author'),{mode:'ban'}));
  await no(pair(actor,'actor',first));
  await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),'chatSanctions','author')));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatBlocks','author','members','actor'),{}));
  await no(pair(actor,'actor',first));
  await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),'chatBlocks','author','members','actor')));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatBlocks','actor','members','author'),{}));
  await no(pair(actor,'actor',first));
  await env.withSecurityRulesDisabled(c=>deleteDoc(doc(c.firestore(),'chatBlocks','actor','members','author')));
  await yes(pair(actor,'actor',first));await yes(pair(other,'other',first));
  assert.equal((await yes(getCountFromServer(likes(author,first)))).data().count,2);checks++;
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','author'),{enabled:true}));
  await no(pair(actor,'actor',first));await no(getDoc(doc(actor,'vipAudienceMembersV1','author')));
  // Existing shared post and old markers may remain. New actor cannot react
  // once the target becomes official, even with a historically active flag.
  await yes(pair(actor,'actor',first,false));await no(pair(actor,'actor',first));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','other'),{enabled:true}));
  await no(getDocs(likes(other,first)));await no(getDoc(given(other,'other',first)));
  await yes(pair(other,'other',first,false)); // own historical cleanup remains possible
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();await deleteDoc(doc(db,'chatAccess','author'));
  });
  await yes(pair(actor,'actor',first));await yes(deleteDoc(p(author,first)));
  await no(getDocs(likes(actor,first)));await no(getDoc(inc(actor,first,'actor')));
  await yes(pair(actor,'actor',first,false));await no(pair(actor,'actor',first));
  console.log(`PASS: ${checks} post-like pairing, counts and role assertions (offline fragment rules).`);
}finally{await env.cleanup();}
