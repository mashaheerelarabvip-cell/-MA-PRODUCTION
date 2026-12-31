import fs from 'node:fs';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,setDoc,getDoc,getDocs,collection,serverTimestamp,deleteDoc} from 'firebase/firestore';
const fragment=fs.readFileSync('../../firebase/vip_member_card_v2.rules.txt','utf8');
const base=`rules_version = '2'; service cloud.firestore { match /databases/{database}/documents {
  function signed(){ return request.auth!=null && request.auth.token.email_verified==true; }
  function admitted(){return signed() && exists(/databases/$(database)/documents/chatAccess/$(request.auth.uid)) && get(/databases/$(database)/documents/chatAccess/$(request.auth.uid)).data.enabled==true;}
  function sanctioned(mode){return exists(/databases/$(database)/documents/chatSanctions/$(request.auth.uid)) && get(/databases/$(database)/documents/chatSanctions/$(request.auth.uid)).data.mode==mode;}
  function chatAllowed(){return admitted() && !sanctioned('ban');}
  ${fragment}
  match /{document=**} {allow read,write: if false;}
}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-card',firestore:{rules:base}});
const user=(uid,verified=true)=>env.authenticatedContext(uid,{email_verified:verified}).firestore();
const a=user('alice'),b=user('bob'),ban=user('banned'),visitor=user('visitor'),unverified=user('alice',false),anon=env.unauthenticatedContext().firestore();
const profile=(db,uid)=>doc(db,'vipMemberProfilesV1',uid);
const legacy=()=>({profession:'أخرى',region:'Lebanon',bio:'',updatedAt:serverTimestamp()});
const card=(extra={})=>({...legacy(),fullName:'Artist Test',position:'Producer',...extra});
try {
  await env.withSecurityRulesDisabled(async c=>{
    for(const uid of ['alice','bob','banned'])await setDoc(doc(c.firestore(),'chatAccess',uid),{enabled:true});
    await setDoc(doc(c.firestore(),'chatSanctions','banned'),{mode:'ban'});
    await setDoc(profile(c.firestore(),'banned'),legacy());
  });
  await assertSucceeds(setDoc(profile(a,'alice'),legacy()));
  await assertSucceeds(getDoc(profile(b,'alice')));
  await assertSucceeds(setDoc(profile(a,'alice'),card()));
  const d=(await getDoc(profile(b,'alice'))).data();
  if(d.fullName!=='Artist Test'||d.position!=='Producer')throw Error('profile details missing');
  for(const x of [{fullName:42},{fullName:'a'.repeat(81)},{position:42},{position:'a'.repeat(121)},{role:'admin'},{enabled:true},{email:'example@example.test'},{profession:'invalid'}])
    await assertFails(setDoc(profile(a,'alice'),card(x)));
  await assertFails(setDoc(profile(b,'alice'),card()));
  await assertFails(setDoc(profile(visitor,'visitor'),card()));
  await assertFails(setDoc(profile(unverified,'alice'),card()));
  await assertFails(setDoc(profile(ban,'banned'),card()));
  await assertFails(getDoc(profile(a,'banned')));
  for(const db of [visitor,unverified,ban,anon])await assertFails(getDoc(profile(db,'alice')));
  await assertFails(getDocs(collection(a,'vipMemberProfilesV1')));
  await assertFails(deleteDoc(profile(a,'alice')));
  await assertSucceeds(setDoc(profile(a,'alice'),legacy()));
  console.log('VIP member card rule tests PASS: legacy, owner-only writes, membership gate, bounded optional details, no role changes or list access.');
}finally{await env.cleanup();}
