import fs from 'node:fs';
import { initializeTestEnvironment,assertSucceeds,assertFails } from '@firebase/rules-unit-testing';
import { doc,setDoc,updateDoc,getDoc,getDocs,collection,serverTimestamp,writeBatch,Timestamp,query,limit,deleteDoc } from 'firebase/firestore';
const fragment=fs.readFileSync('../../firebase/vip_admission.rules.txt','utf8');
const roomFragment=fs.readFileSync('../../firebase/vip_professional_rooms.rules.txt','utf8');
const base=`rules_version = '2'; service cloud.firestore { match /databases/{database}/documents {
  function signed() {return request.auth != null && request.auth.token.email_verified==true;}
  match /chatAccess/{uid} {allow get: if signed() && request.auth.uid==uid; allow list, write: if false;}
  match /chatAdmins/{uid} {allow get: if signed() && request.auth.uid==uid; allow write,list: if false;}
  match /chatSanctions/{uid} {allow get: if signed() && request.auth.uid==uid; allow write,list: if false;}
  ${fragment}
  ${roomFragment}
  match /{document=**} {allow read,write: if false;}
}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules:base}});
const user=(id,verified=true,email=id+'@example.test')=>env.authenticatedContext(id,{email_verified:verified,email}).firestore();
const [admin,alice,bob,carol,member,muted,banned,unverified,outsider]=['admin','alice','bob','carol','member','muted','banned','unverified','outsider'].map(x=>user(x,x!=='unverified'));
const req=(db,uid)=>doc(db,'vipAdmissionRequestsV1',uid);
const access=(db,uid)=>doc(db,'chatAccess',uid);
const adminDoc=(db,uid)=>doc(db,'chatAdmins',uid);
const sanction=(db,uid)=>doc(db,'chatSanctions',uid);
const tick=()=>serverTimestamp();
const application=(uid,overrides={})=>({uid,name:'Applicant '+uid,email:uid+'@example.test',
  profession:'موسيقيون',region:'Lebanon',bio:'Music',consent:true,state:'pending',createdAt:tick(),reviewedAt:null,...overrides});
const decision=(db,uid,state,grant=state==='approved')=>{
  const b=writeBatch(db);b.update(req(db,uid),{state,reviewedAt:tick()});
  if(grant)b.set(access(db,uid),{enabled:true},{merge:true});
  return b.commit();
};
try{
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore();
    for(const uid of ['admin','member','muted'])await setDoc(access(db,uid),{enabled:true});
    for(const uid of ['admin','muted'])await setDoc(adminDoc(db,uid),{enabled:true});
    await setDoc(sanction(db,'muted'),{mode:'mute'});
    await setDoc(sanction(db,'banned'),{mode:'ban'});
    await setDoc(access(db,'bob'),{enabled:false,legacy:true});
  });
  await assertFails(setDoc(req(unverified,'unverified'),application('unverified')));
  await assertFails(setDoc(req(banned,'banned'),application('banned')));
  await assertFails(setDoc(req(member,'member'),application('member')));
  await assertFails(setDoc(req(alice,'bob'),application('bob')));
  await assertFails(setDoc(req(alice,'alice'),application('alice',{email:'fake@example.test'})));
  await assertFails(setDoc(req(alice,'alice'),application('alice',{profession:'fake'})));
  await assertFails(setDoc(req(alice,'alice'),application('alice',{state:'approved'})));
  await assertFails(setDoc(req(alice,'alice'),application('alice',{consent:false})));
  await assertFails(setDoc(req(alice,'alice'),application('alice',{password:'never stored'})));
  await assertSucceeds(setDoc(req(alice,'alice'),application('alice')));
  await assertSucceeds(setDoc(req(bob,'bob'),application('bob',{profession:'خبراء سوشيال ميديا'})));
  await assertSucceeds(setDoc(req(carol,'carol'),application('carol')));
  await assertSucceeds(getDoc(req(alice,'alice')));
  await assertSucceeds(getDoc(req(admin,'alice')));
  await assertFails(getDoc(req(bob,'alice')));
  await assertFails(getDoc(req(member,'alice')));
  await assertFails(getDoc(req(muted,'alice')));
  await assertFails(getDoc(req(env.unauthenticatedContext().firestore(),'alice')));
  await assertFails(getDocs(query(collection(alice,'vipAdmissionRequestsV1'),limit(50))));
  await assertFails(getDocs(collection(admin,'vipAdmissionRequestsV1')));
  await assertFails(getDocs(query(collection(admin,'vipAdmissionRequestsV1'),limit(51))));
  await assertSucceeds(getDocs(query(collection(admin,'vipAdmissionRequestsV1'),limit(50))));
  await assertFails(updateDoc(req(alice,'alice'),{name:'Changed'}));
  await assertFails(setDoc(req(alice,'alice'),application('alice')));
  await assertFails(decision(alice,'alice','approved'));
  await assertFails(decision(member,'alice','approved'));
  await assertFails(decision(muted,'alice','approved'));
  await assertFails(setDoc(access(admin,'outsider'),{enabled:true}));
  await assertFails(setDoc(access(admin,'alice'),{enabled:true}));
  await assertFails(decision(admin,'alice','approved',false));
  await assertFails(decision(admin,'alice','rejected',true));
  const altered=writeBatch(admin);
  altered.update(req(admin,'alice'),{state:'approved',reviewedAt:tick(),email:'changed@example.test'});
  altered.set(access(admin,'alice'),{enabled:true});
  await assertFails(altered.commit());
  const elevated=writeBatch(admin);
  elevated.update(req(admin,'alice'),{state:'approved',reviewedAt:tick()});
  elevated.set(access(admin,'alice'),{enabled:true,role:'admin'});
  await assertFails(elevated.commit());
  await assertSucceeds(decision(admin,'alice','approved'));
  if((await getDoc(access(alice,'alice'))).data().enabled!==true)throw Error('admission missing');
  await assertFails(decision(admin,'alice','rejected'));
  await assertFails(deleteDoc(req(admin,'alice')));
  await assertFails(setDoc(adminDoc(admin,'alice'),{enabled:true}));
  await assertFails(updateDoc(access(admin,'alice'),{enabled:false}));
  await assertSucceeds(decision(admin,'bob','approved'));
  const b=(await getDoc(access(bob,'bob'))).data();
  if(b.enabled!==true||b.legacy!==true)throw Error('legacy data lost');
  await assertSucceeds(decision(admin,'carol','rejected',false));
  if((await getDoc(access(carol,'carol'))).exists())throw Error('rejection granted access');
  await assertFails(setDoc(req(carol,'carol'),application('carol')));
  await env.withSecurityRulesDisabled(ctx=>updateDoc(req(ctx.firestore(),'carol'),{reviewedAt:Timestamp.fromMillis(Date.now()-8*86400000)}));
  await assertSucceeds(setDoc(req(carol,'carol'),application('carol')));
  await env.withSecurityRulesDisabled(ctx=>setDoc(sanction(ctx.firestore(),'carol'),{mode:'ban'}));
  await assertFails(decision(admin,'carol','approved'));
  await assertSucceeds(decision(admin,'carol','rejected',false));

  // Update 34: automatic room admission is derived from the approved application.
  const music='موسيقيون', social='خبراء سوشيال ميديا', actors='ممثلون';
  const memberships=(db,uid)=>doc(db,'vipProfessionMembershipsV1',uid);
  const rooms=(db,room)=>collection(db,'vipProfessionRoomsV1',room,'messages');
  const msg=(db,room,id)=>doc(rooms(db,room),id);
  const chat=(uid,text='Hello')=>({senderUid:uid,text,createdAt:tick()});
  const state=(uid,grants=[],pending=[],blocked=[])=>({uid,grants,pending,blocked,updatedAt:tick()});
  const readRoom=(db,room)=>getDocs(query(rooms(db,room),limit(100)));

  await assertSucceeds(setDoc(msg(alice,music,'a'),chat('alice')));
  await assertSucceeds(readRoom(alice,music));
  await assertSucceeds(setDoc(msg(bob,social,'b'),chat('bob')));
  await assertFails(readRoom(alice,social));
  await assertFails(getDoc(msg(alice,social,'b')));
  await assertFails(setDoc(msg(alice,social,'x'),chat('alice')));
  await assertFails(setDoc(msg(alice,music,'spoof'),chat('bob')));
  await assertFails(setDoc(msg(alice,'unknown','x'),chat('alice')));
  await assertFails(getDocs(rooms(alice,music)));
  await assertFails(readRoom(member,music)); // manual admission isn't proof of a profession
  await assertFails(readRoom(outsider,music));
  await assertFails(readRoom(muted,music));
  await assertFails(readRoom(unverified,music));
  await assertFails(readRoom(env.unauthenticatedContext().firestore(),music));

  await assertFails(setDoc(memberships(alice,'alice'),state('alice',[social])));
  await assertFails(setDoc(memberships(alice,'bob'),state('bob',[],[social])));
  await assertFails(setDoc(memberships(alice,'alice'),state('alice',[],['unknown'])));
  await assertFails(setDoc(memberships(alice,'alice'),state('alice',[],[social,actors])));
  await assertSucceeds(setDoc(memberships(alice,'alice'),state('alice',[],[social])));
  await assertFails(readRoom(alice,social));
  await assertFails(getDoc(memberships(bob,'alice')));
  await assertFails(updateDoc(memberships(alice,'alice'),{grants:[social],pending:[],updatedAt:tick()}));
  await assertFails(updateDoc(memberships(alice,'alice'),{blocked:[music],updatedAt:tick()}));
  await assertFails(updateDoc(memberships(member,'alice'),{grants:[social],pending:[],updatedAt:tick()}));
  await assertFails(updateDoc(memberships(muted,'alice'),{grants:[social],pending:[],updatedAt:tick()}));
  await assertFails(getDocs(query(collection(alice,'vipProfessionMembershipsV1'),limit(50))));
  await assertSucceeds(getDocs(query(collection(admin,'vipProfessionMembershipsV1'),limit(50))));
  await assertFails(setDoc(memberships(admin,'outsider'),state('outsider',[music])));
  await assertSucceeds(setDoc(memberships(admin,'alice'),state('alice',[social])));
  await assertSucceeds(readRoom(alice,music));
  await assertSucceeds(readRoom(alice,social));
  await assertSucceeds(setDoc(msg(alice,social,'a2'),chat('alice')));
  await assertFails(readRoom(alice,actors));
  await assertFails(deleteDoc(msg(alice,social,'b')));
  await assertFails(updateDoc(msg(alice,music,'a'),{text:'changed'}));
  await assertSucceeds(readRoom(admin,actors));
  await assertSucceeds(deleteDoc(msg(admin,social,'b')));
  await assertSucceeds(setDoc(memberships(admin,'alice'),state('alice',[social],[],[music])));
  await assertFails(readRoom(alice,music));
  await assertFails(setDoc(msg(alice,music,'after-block'),chat('alice')));
  await assertFails(updateDoc(memberships(alice,'alice'),{blocked:[],updatedAt:tick()}));
  await assertSucceeds(readRoom(alice,social));
  await assertSucceeds(setDoc(memberships(admin,'alice'),state('alice',[social])));
  await assertSucceeds(readRoom(alice,music));
  await assertSucceeds(updateDoc(memberships(alice,'alice'),{pending:[actors],updatedAt:tick()}));
  await assertSucceeds(setDoc(memberships(admin,'alice'),state('alice',[social]))); // reject
  await assertFails(readRoom(alice,actors));
  await env.withSecurityRulesDisabled(ctx=>setDoc(sanction(ctx.firestore(),'alice'),{mode:'ban'}));
  await assertFails(readRoom(alice,music));
  await assertFails(readRoom(alice,social));
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(sanction(ctx.firestore(),'alice')));
  await env.withSecurityRulesDisabled(ctx=>updateDoc(access(ctx.firestore(),'alice'),{enabled:false}));
  await assertFails(readRoom(alice,music));
  await assertFails(readRoom(alice,social));
  console.log('Update 34: automatic admission, cross-room denial, additional requests, reviewer grants, room blocks, revocation and moderation: PASS');

  console.log('VIP admission: verified email, private requests, reviewer roles, atomic approval, rejection/cooldown, existing grants and sanctions: PASS');
}finally{await env.cleanup();}
