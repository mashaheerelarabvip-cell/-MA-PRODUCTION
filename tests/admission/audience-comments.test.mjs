import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,deleteDoc,updateDoc,writeBatch,query,orderBy,limit,serverTimestamp,Timestamp} from 'firebase/firestore';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Local loopback emulator required');
const f=n=>fs.readFileSync(new URL('../../firebase/'+n,import.meta.url),'utf8');
const rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt','vip_audience_post_likes.rules.txt','vip_audience_comments.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,v=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:v}).firestore();
const actor=user('actor'),author=user('author'),other=user('other'),artist=user('artist'),reviewer=user('reviewer'),banned=user('banned'),unverified=user('actor',false),anon=env.unauthenticatedContext().firestore();
const id=(p,n)=>p+String(n).padStart(19,'0');
const first=id('P',1),second=id('P',2),historical=id('P',3),missing=id('P',9);
const c1=id('C',1),c2=id('C',2),c3=id('C',3),c4=id('C',4),c5=id('C',5);
const p=(db,post)=>doc(db,'vipAudiencePostsV1',post);
const comment=(db,post,c)=>doc(db,'vipAudiencePostsV1',post,'comments',c);
const state=(db,uid)=>doc(db,'vipAudienceCommentStateV1',uid);
const report=(db,post,c,uid)=>doc(db,'vipAudienceCommentReportsV1',`${post}_${c}_${uid}`);
const send=(db,uid,post,c,text='Synthetic comment',extra={},stateExtra={})=>{
  const b=writeBatch(db);
  b.set(comment(db,post,c),{authorUid:uid,text,createdAt:serverTimestamp(),...extra});
  b.set(state(db,uid),{lastPostId:post,lastCommentId:c,lastAt:serverTimestamp(),...stateExtra});
  return b.commit();
};
const comments=(db,post,n=50)=>getDocs(query(collection(db,'vipAudiencePostsV1',post,'comments'),orderBy('createdAt','desc'),limit(n)));
const flag=(db,uid,post,c,reason='Synthetic concern',extra={})=>setDoc(report(db,post,c,uid),{postId:post,commentId:c,reporterUid:uid,reason,createdAt:serverTimestamp(),...extra});
const queue=(db,n=50)=>getDocs(query(collection(db,'vipAudienceCommentReportsV1'),orderBy('createdAt','desc'),limit(n)));
const reset=uid=>env.withSecurityRulesDisabled(c=>updateDoc(state(c.firestore(),uid),{lastAt:Timestamp.fromMillis(1000000)}));
let checks=0;
const yes=async p=>{const r=await assertSucceeds(p);checks++;return r;};
const no=async p=>{await assertFails(p);checks++;};
try {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore(),b=writeBatch(db),base=Timestamp.fromMillis(1000000);
    for(const uid of ['actor','author','other','artist','reviewer','banned']){
      b.set(doc(db,'vipAudienceMembersV1',uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
      b.set(doc(db,'vipAudienceDirectoryV1',uid),{active:true,updatedAt:base});
    }
    b.set(doc(db,'vipAdmissionRequestsV1','actor'),{uid:'actor',state:'pending',profession:'ممثلون'});
    b.set(doc(db,'vipAdmissionRequestsV1','author'),{uid:'author',state:'pending',profession:'موسيقيون'});
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatAccess','reviewer'),{enabled:true});
    b.set(doc(db,'chatAdmins','reviewer'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(p(db,first),{authorUid:'author',text:'Synthetic first',createdAt:base});
    b.set(p(db,second),{authorUid:'actor',text:'Synthetic second',createdAt:base});
    b.set(p(db,historical),{authorUid:'artist',text:'Historical post',createdAt:base});
    await b.commit();
  });
  await no(send(anon,'actor',first,c1));await no(send(unverified,'actor',first,c1));
  await no(send(artist,'artist',first,c1));await no(send(reviewer,'reviewer',first,c1));await no(send(banned,'banned',first,c1));
  await no(send(actor,'other',first,c1));await no(send(actor,'actor',missing,c1));await no(send(actor,'actor',historical,c1));
  await no(send(actor,'actor',first,'bad-comment-id'));
  await no(send(actor,'actor',first,c1,''));await no(send(actor,'actor',first,c1,'x'.repeat(301)));
  await no(send(actor,'actor',first,c1,'Hi',{role:'admin'}));await no(send(actor,'actor',first,c1,'Hi',{}, {lastCommentId:c2}));
  await no(setDoc(comment(actor,first,c1),{authorUid:'actor',text:'Solo',createdAt:serverTimestamp()}));
  await no(setDoc(state(actor,'actor'),{lastPostId:first,lastCommentId:c1,lastAt:serverTimestamp()}));
  // The new nested comment match must not change Update 41 post likes.
  const like=writeBatch(actor);
  like.set(doc(actor,'vipAudiencePostsV1',first,'likes','actor'),{createdAt:serverTimestamp()});
  like.set(doc(actor,'vipAudiencePostLikesV1','actor','given',first),{createdAt:serverTimestamp()});
  await yes(like.commit());
  assert.equal((await yes(getDocs(query(collection(author,'vipAudiencePostsV1',first,'likes'),limit(50))))).size,1);checks++;
  await yes(send(actor,'actor',first,c1));
  const created=await yes(getDoc(comment(author,first,c1)));
  assert.equal(created.data().authorUid,'actor');checks++;
  assert.equal((await yes(getDoc(state(actor,'actor')))).data().lastAt.toMillis(),created.data().createdAt.toMillis());checks++;
  await no(getDoc(state(other,'actor')));await no(getDocs(query(collection(actor,'vipAudienceCommentStateV1'),limit(10))));
  await no(send(actor,'actor',second,c2)); // global 10s cooldown, not per post
  await reset('actor');await yes(send(actor,'actor',second,c2)); // own-post comment
  await yes(send(other,'other',first,c3));
  const list=await yes(comments(actor,first));
  assert.equal(list.size,2);checks++;
  assert.equal(list.docs[0].id,c3);checks++;
  await no(comments(actor,first,51));await no(getDocs(collection(actor,'vipAudiencePostsV1',first,'comments')));
  await no(comments(artist,first));await no(comments(banned,first));await no(comments(anon,first));await yes(comments(reviewer,first));
  await no(updateDoc(comment(actor,first,c1),{text:'Edited'}));await no(deleteDoc(comment(author,first,c1)));
  await no(flag(other,'actor',first,c1));await no(flag(other,'other',missing,c1));await no(flag(other,'other',first,'Z'.repeat(20)));
  await no(flag(other,'other',first,c1,''));await no(flag(other,'other',first,c1,'x'.repeat(201)));
  await yes(flag(other,'other',first,c1));
  await no(flag(other,'other',first,c1));await no(getDoc(report(other,first,c1,'other')));await no(queue(actor));await no(queue(artist));
  await yes(queue(reviewer));await no(queue(reviewer,51));await no(deleteDoc(report(other,first,c1,'other')));
  await yes(deleteDoc(report(reviewer,first,c1,'other')));
  await yes(deleteDoc(comment(reviewer,first,c3)));await yes(deleteDoc(comment(actor,second,c2)));
  assert.equal((await yes(getDoc(comment(author,first,c3)))).exists(),false);checks++;
  await reset('actor');
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'vipAudienceMembersV1','author'),{active:false}));
  await no(send(actor,'actor',first,c4));
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'vipAudienceMembersV1','author'),{active:true}));
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatSanctions','author'),{mode:'ban'}));
  await no(send(actor,'actor',first,c4));
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(doc(ctx.firestore(),'chatSanctions','author')));
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatBlocks','actor','members','author'),{}));
  await no(send(actor,'actor',first,c4));
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(doc(ctx.firestore(),'chatBlocks','actor','members','author')));
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatBlocks','author','members','actor'),{}));
  await no(send(actor,'actor',first,c4));
  await env.withSecurityRulesDisabled(ctx=>deleteDoc(doc(ctx.firestore(),'chatBlocks','author','members','actor')));
  await yes(send(actor,'actor',first,c4));
  await reset('actor');
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatAccess','author'),{enabled:true}));
  await no(send(actor,'actor',first,c5));await no(comments(author,first));
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatAccess','actor'),{enabled:true}));
  await no(send(actor,'actor',second,c5));await no(comments(actor,first));
  await no(getDoc(doc(other,'vipAudienceMembersV1','actor')));
  await yes(getDoc(comment(other,first,c4))); // historical text, not official profile

  await yes(deleteDoc(comment(actor,first,c1))); // historical author cleanup
  // Parent deletion denies read/report/create for orphaned descendants.
  await yes(deleteDoc(p(author,first)));
  await no(comments(other,first));await no(flag(other,'other',first,c4));await no(send(other,'other',first,c5));
  await yes(deleteDoc(comment(reviewer,first,c4)));
  console.log(`PASS: ${checks} audience comment, cooldown, report and role assertions (offline fragment rules).`);
}finally{await env.cleanup();}
