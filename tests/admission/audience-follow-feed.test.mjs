import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,writeBatch,query,orderBy,limit,serverTimestamp,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const viewer=user('viewer'),artist=user('artist'),pending=user('pending'),banned=user('banned'),unverified=user('viewer',false),anon=env.unauthenticatedContext().firestore();
const profile=(db,uid)=>doc(db,'vipAudienceMembersV1',uid);
const edge=(db,uid,kind,other)=>doc(db,'vipAudienceSocialV1',uid,kind,other);
const feed=(db,size=50)=>getDocs(query(collection(db,'vipAudiencePostsV1'),orderBy('createdAt','desc'),limit(size)));
const follow=(db,source,target,create=true)=>{
  const b=writeBatch(db),out=edge(db,source,'following',target),incoming=edge(db,target,'followers',source);
  if(create){b.set(out,{createdAt:serverTimestamp()});b.set(incoming,{createdAt:serverTimestamp()});}
  else{b.delete(out);b.delete(incoming);}
  return b.commit();
};
const gate=db=>getDocs(query(collection(db,'vipAudienceDirectoryV1'),limit(1)));
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};

try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['viewer','followed','unfollowed','artist','pending','banned']){
      b.set(profile(db,uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(doc(db,'vipAudienceDirectoryV1',uid),{active:true,updatedAt:base});
    }
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(doc(db,'vipAdmissionRequestsV1','pending'),{uid:'pending',state:'pending',profession:'ممثلون'});
    for(let i=0;i<52;i++){
      const authorUid=i%2===0?'followed':'unfollowed';
      b.set(doc(db,'vipAudiencePostsV1','A'+String(i).padStart(19,'0')),{authorUid,text:'Synthetic '+i,createdAt:Timestamp.fromMillis(1000000+i*1000)});
    }
    await b.commit();
  });
  await yes(gate(viewer));await no(gate(artist));await no(gate(banned));await no(gate(anon));await no(gate(unverified));
  await yes(gate(pending));
  const result=await yes(feed(viewer));
  assert.equal(result.size,50);checks++;
  assert.deepEqual(result.docs.map(d=>d.data().text),Array.from({length:50},(_,i)=>'Synthetic '+(51-i)));checks++;
  await no(feed(viewer,51));await no(feed(artist));await no(feed(banned));await no(feed(unverified));await no(feed(anon));
  const absent=await yes(getDoc(edge(viewer,'viewer','following','unfollowed')));
  assert.equal(absent.exists(),false);checks++;
  await yes(follow(viewer,'viewer','followed'));
  const present=await yes(getDoc(edge(viewer,'viewer','following','followed')));
  assert.equal(present.exists(),true);checks++;
  await yes(getDoc(profile(viewer,'followed')));
  // Like alone is not a follow, and the prior paired relationship is removable.
  await no(getDoc(edge(artist,'viewer','following','followed')));
  await no(getDoc(edge(banned,'viewer','following','followed')));
  await yes(follow(viewer,'viewer','followed',false));
  assert.equal((await yes(getDoc(edge(viewer,'viewer','following','followed')))).exists(),false);checks++;
  await yes(follow(viewer,'viewer','followed'));
  // Stale edge and old public audience post can remain after promotion, but
  // the current name cannot resolve; UI must hide the entire filtered card.
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','followed'),{enabled:true}));
  assert.equal((await yes(getDoc(edge(viewer,'viewer','following','followed')))).exists(),true);checks++;
  await no(getDoc(profile(viewer,'followed')));
  assert.ok((await yes(feed(viewer))).docs.some(d=>d.data().authorUid==='followed'));checks++;
  await no(follow(viewer,'viewer','artist'));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','viewer'),{enabled:true}));
  await no(gate(viewer));await no(feed(viewer));await no(getDoc(edge(viewer,'viewer','following','followed')));
  console.log(`PASS: ${checks} following-feed query, edge and role assertions (offline fragment rules).`);
}finally{await env.cleanup();}
