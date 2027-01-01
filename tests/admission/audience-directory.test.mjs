// Offline Update 38 rehearsal: exact paged directory query and atomic rename.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,updateDoc,writeBatch,runTransaction,query,orderBy,documentId,startAfter,limit,serverTimestamp,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const owner=user('owner'),peer=user('peer'),artist=user('artist'),pending=user('pending'),banned=user('banned'),unverified=user('owner',false),anon=env.unauthenticatedContext().firestore();
const profile=(db,uid)=>doc(db,'vipAudienceMembersV1',uid);
const stub=(db,uid)=>doc(db,'vipAudienceDirectoryV1',uid);
const directory=(db,last=null,size=30)=>getDocs(query(collection(db,'vipAudienceDirectoryV1'),orderBy(documentId()),...(last?[startAfter(last)]:[]),limit(size)));
const rename=(db,uid,name)=>runTransaction(db,async t=>{
  const p=await t.get(profile(db,uid)),d=await t.get(stub(db,uid));
  if(p.data()?.active!==true||d.data()?.active!==true)throw Error('inactive');
  t.update(profile(db,uid),{displayName:name,updatedAt:serverTimestamp()});
  t.update(stub(db,uid),{updatedAt:serverTimestamp()});
});
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};
try{
  await env.clearFirestore();
  const base=Timestamp.fromMillis(1000000);
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore(),b=writeBatch(db);
    for(const uid of ['owner','peer','artist','pending','banned',...Array.from({length:32},(_,i)=>'fan'+String(i).padStart(2,'0'))]){
      b.set(profile(db,uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(stub(db,uid),{active:true,updatedAt:base});
    }
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(doc(db,'vipAdmissionRequestsV1','pending'),{uid:'pending',state:'pending',profession:'ممثلون'});
    await b.commit();
  });
  const first=await yes(directory(owner));
  assert.equal(first.size,30);checks++;
  const second=await yes(directory(owner,first.docs.at(-1)));
  assert.equal(second.size,7);checks++;
  assert.equal(new Set([...first.docs,...second.docs].map(d=>d.id)).size,37);checks++;
  for(const d of [...first.docs,...second.docs])assert.deepEqual(Object.keys(d.data()).sort(),['active','updatedAt']);checks++;
  await no(directory(artist));await no(directory(banned));await no(directory(unverified));await no(directory(anon));
  await yes(directory(pending));await no(directory(owner,null,51));
  await no(getDocs(query(collection(owner,'vipAudienceMembersV1'),limit(30))));
  await no(getDoc(profile(owner,'artist')));await no(getDoc(profile(owner,'banned')));
  await yes(getDoc(profile(owner,'peer')));
  await yes(rename(owner,'owner','أحمد الجديد'));
  const result=await yes(getDoc(profile(peer,'owner')));
  assert.equal(result.data().displayName,'أحمد الجديد');checks++;
  assert.equal(result.data().active,true);checks++;
  assert.equal(result.data().createdAt.toMillis(),base.toMillis());checks++;
  const updated=await yes(getDoc(stub(peer,'owner')));
  assert.deepEqual(Object.keys(updated.data()).sort(),['active','updatedAt']);checks++;
  assert.equal(updated.data().updatedAt.toMillis(),result.data().updatedAt.toMillis());checks++;
  await no(rename(peer,'owner','Impostor'));
  await no(rename(owner,'owner',''));
  await no(rename(owner,'owner','X'.repeat(81)));
  await no(updateDoc(profile(owner,'owner'),{createdAt:Timestamp.now(),updatedAt:serverTimestamp()}));
  await no(updateDoc(profile(owner,'owner'),{role:'admin',updatedAt:serverTimestamp()}));
  await no(updateDoc(stub(owner,'owner'),{displayName:'public leak',updatedAt:serverTimestamp()}));
  await no(rename(unverified,'owner','Unverified'));
  await no(rename(artist,'artist','Official'));
  await no(rename(banned,'banned','Banned'));
  await yes(rename(pending,'pending','Pending name'));
  // Promotion preserves a historical UID-only stub but denies its name and edit.
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'chatAccess','owner'),{enabled:true}));
  await no(getDoc(profile(peer,'owner')));await no(directory(owner));await no(rename(owner,'owner','Promoted'));
  const historical=await yes(getDoc(stub(peer,'owner')));
  assert.deepEqual(Object.keys(historical.data()).sort(),['active','updatedAt']);checks++;
  console.log(`PASS: ${checks} audience directory/rename assertions (offline fragment rules).`);
}finally{await env.cleanup();}
