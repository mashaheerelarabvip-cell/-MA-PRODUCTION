// Offline Update 39: exact author query, pagination and existing delete ACL.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,deleteDoc,writeBatch,runTransaction,query,where,limit,orderBy,documentId,startAfter,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const owner=user('owner'),peer=user('peer'),artist=user('artist'),reviewer=user('reviewer'),pending=user('pending'),banned=user('banned'),unverified=user('owner',false),anon=env.unauthenticatedContext().firestore();
const post=(db,id)=>doc(db,'vipAudiencePostsV1',id);
const id=(prefix,n)=>prefix+String(n).padStart(19,'0');
const gate=db=>getDocs(query(collection(db,'vipAudienceDirectoryV1'),limit(1)));
const own=(db,uid,last=null,size=30)=>getDocs(query(collection(db,'vipAudiencePostsV1'),where('authorUid','==',uid),orderBy(documentId()),...(last?[startAfter(last)]:[]),limit(size)));
const remove=(db,uid,postId)=>runTransaction(db,async t=>{
  const ref=post(db,postId),d=await t.get(ref);
  if(!d.exists())return;
  if(d.data().authorUid!==uid)throw Error('not owner');
  t.delete(ref);
});
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};
try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['owner','peer','artist','reviewer','pending','banned']){
      b.set(doc(db,'vipAudienceMembersV1',uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(doc(db,'vipAudienceDirectoryV1',uid),{active:true,updatedAt:base});
    }
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatAccess','reviewer'),{enabled:true});
    b.set(doc(db,'chatAdmins','reviewer'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(doc(db,'vipAdmissionRequestsV1','pending'),{uid:'pending',state:'pending',profession:'موسيقيون'});
    for(let i=0;i<34;i++)b.set(post(db,id('A',i)),{authorUid:'owner',text:'Synthetic owner '+i,createdAt:Timestamp.fromMillis(1000000+i*1000)});
    for(let i=0;i<5;i++)b.set(post(db,id('B',i)),{authorUid:'peer',text:'Synthetic peer '+i,createdAt:base});
    await b.commit();
  });
  await yes(gate(owner));await no(gate(artist));await no(gate(reviewer));await no(gate(banned));await no(gate(anon));await no(gate(unverified));await yes(gate(pending));
  const first=await yes(own(owner,'owner'));
  assert.equal(first.size,30);checks++;
  assert.ok(first.docs.every(d=>d.data().authorUid==='owner'));checks++;
  const second=await yes(own(owner,'owner',first.docs.at(-1)));
  assert.equal(second.size,4);checks++;
  assert.equal(new Set([...first.docs,...second.docs].map(d=>d.id)).size,34);checks++;
  await no(own(owner,'owner',null,51));
  await no(own(artist,'artist'));await no(own(banned,'banned'));await no(own(anon,'owner'));await no(own(unverified,'owner'));
  // Ordinary posts remain shared with other audience participants; this is
  // a personal management view, not a new private read permission.
  await yes(own(peer,'owner'));await yes(own(pending,'pending'));
  await no(deleteDoc(post(peer,id('A',0))));await no(deleteDoc(post(owner,id('B',0))));
  await yes(remove(owner,'owner',id('A',0)));
  assert.equal((await yes(getDoc(post(peer,id('A',0))))).exists(),false);checks++;
  // A deletion must not invalidate the stable cursor from an earlier page.
  await yes(remove(owner,'owner',first.docs.at(-1).id));
  assert.equal((await yes(own(owner,'owner',first.docs.at(-1)))).size,4);checks++;
  await yes(remove(owner,'owner',id('A',0))); // already absent is harmless
  // The separately authorized reviewer still has their existing moderation
  // read, but is denied entry to the ordinary personal-management route.
  await yes(own(reviewer,'owner'));
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','owner'),{enabled:true}));
  await no(gate(owner));await no(own(owner,'owner'));await no(getDoc(post(owner,id('A',1))));
  // Deliberately do not change the existing historical cleanup permission.
  console.log(`PASS: ${checks} own-post pagination, deletion and audience eligibility assertions (offline fragment rules).`);
}finally{await env.cleanup();}
