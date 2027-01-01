// One cross-feature journey using synthetic accounts. Emulator only.
// With both private file paths, validate the pinned candidate byte-for-byte first.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {collection,doc,getDoc,getDocs,setDoc,updateDoc,writeBatch,query,where,orderBy,limit,getCountFromServer,serverTimestamp} from 'firebase/firestore';
import {verifyRelease46Bytes} from './prepare-release46-rules.mjs';
if(!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST||''))throw Error('Refusing non-loopback emulator');
const names=['vip_admission','vip_professional_rooms','vip_member_social','vip_audience','vip_audience_post_likes','vip_audience_comments','vip_audience_moderation'];
const full=process.env.FULL_STAGING_RULES_FILE,base=process.env.BASELINE_STAGING_RULES_FILE;
if(Boolean(full)!==Boolean(base))throw Error('Supply both reviewed private rule paths or neither');
let rules;
if(full){
  const b=fs.readFileSync(base),c=fs.readFileSync(full);
  console.log('Verified candidate SHA-256:',verifyRelease46Bytes(b,c));
  rules=c.toString('utf8');
}else{
  rules=`rules_version='2';service cloud.firestore {match /databases/{database}/documents {${names.map(n=>fs.readFileSync(new URL('../../firebase/'+n+'.rules.txt',import.meta.url),'utf8')).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
}
const env=await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user=(uid,verified=true)=>env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:verified}).firestore();
const a=user('fanA'),b=user('fanB'),artist=user('artist'),reviewer=user('reviewer'),unverified=user('newFan',false),anon=env.unauthenticatedContext().firestore();
const p1='A'.repeat(20),p2='B'.repeat(20),p3='D'.repeat(20),c1='C'.repeat(20),c2='E'.repeat(20);
const now=()=>serverTimestamp();
const post=(db,p)=>doc(db,'vipAudiencePostsV1',p);
const comment=(db,p,c)=>doc(db,'vipAudiencePostsV1',p,'comments',c);
const profile=(db,uid)=>doc(db,'vipAudienceMembersV1',uid);
const directory=(db,uid)=>doc(db,'vipAudienceDirectoryV1',uid);
const req=(db,uid)=>doc(db,'vipAdmissionRequestsV1',uid);
const queue=(db,kind)=>query(collection(db,kind==='post'?'vipAudienceReportsV1':'vipAudienceCommentReportsV1'),limit(50));
const report=(db,p,c,uid)=>doc(db,c?'vipAudienceCommentReportsV1':'vipAudienceReportsV1',c?`${p}_${c}_${uid}`:`${p}_${uid}`);
const log=(db,id)=>doc(db,'vipAudienceModerationLogV1',id);
const follow=(db,source,target,namespace='vipAudienceSocialV1')=>{
  const t=writeBatch(db);
  t.set(doc(db,namespace,source,'following',target),{createdAt:now()});
  t.set(doc(db,namespace,target,'followers',source),{createdAt:now()});return t.commit();
};
const join=(db,uid)=>{
  const t=writeBatch(db);
  t.set(profile(db,uid),{displayName:'Synthetic '+uid,active:true,createdAt:now(),updatedAt:now()});
  t.set(directory(db,uid),{active:true,updatedAt:now()});return t.commit();
};
const publish=(db,uid,p)=>{
  const t=writeBatch(db);
  t.set(post(db,p),{authorUid:uid,text:'Synthetic post '+p[0],createdAt:now()});
  t.set(doc(db,'vipAudiencePostingV1',uid),{lastPostId:p,lastAt:now()});return t.commit();
};
const likePost=(db,uid,p)=>{
  const t=writeBatch(db);t.set(doc(db,'vipAudiencePostsV1',p,'likes',uid),{createdAt:now()});
  t.set(doc(db,'vipAudiencePostLikesV1',uid,'given',p),{createdAt:now()});return t.commit();
};
const likeProfile=(db,uid,target)=>{
  const t=writeBatch(db);t.set(doc(db,'vipAudienceSocialV1',uid,'givenLikes',target),{createdAt:now()});
  t.set(doc(db,'vipAudienceSocialV1',target,'likes',uid),{createdAt:now()});return t.commit();
};
const send=(db,uid,p,c)=>{
  const t=writeBatch(db);t.set(comment(db,p,c),{authorUid:uid,text:'Synthetic comment',createdAt:now()});
  t.set(doc(db,'vipAudienceCommentStateV1',uid),{lastPostId:p,lastCommentId:c,lastAt:now()});return t.commit();
};
const flag=(db,p,c,uid)=>setDoc(report(db,p,c,uid),{postId:p,...(c?{commentId:c}:{}),reporterUid:uid,reason:'Synthetic concern',createdAt:now()});
const resolve=(db,p,c,reporter,action,logId)=>{
  const t=writeBatch(db),r=report(db,p,c,reporter);
  if(action==='removed')t.delete(c?comment(db,p,c):post(db,p));
  t.delete(r);t.set(log(db,logId),{kind:c?'comment':'post',reportId:r.id,postId:p,commentId:c||'',
    action,reviewerUid:'reviewer',createdAt:now()});return t.commit();
};
const room=(db,profession)=>collection(db,'vipProfessionRoomsV1',profession,'messages');
const feed=db=>getDocs(query(collection(db,'vipAudiencePostsV1'),orderBy('createdAt','desc'),limit(50)));
const countLike=(db,p)=>getCountFromServer(query(collection(db,'vipAudiencePostsV1',p,'likes'),limit(5000)));
let checks=0;
const yes=async (label,p)=>{try{const v=await assertSucceeds(p);checks++;return v;}catch(e){throw Error(label,{cause:e});}};
const no=async (label,p)=>{try{await assertFails(p);checks++;}catch(e){throw Error(label,{cause:e});}};
const equal=(actual,expected)=>{assert.equal(actual,expected);checks++;};
try{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore(),t=writeBatch(db);
    t.set(doc(db,'chatAccess','reviewer'),{enabled:true});t.set(doc(db,'chatAdmins','reviewer'),{enabled:true});
    t.set(doc(db,'chatAccess','artist'),{enabled:true});await t.commit();
  });
  await no('anonymous join',join(anon,'fanA'));await no('unverified join',join(unverified,'newFan'));
  await no('official cannot join audience',join(artist,'artist'));await no('reviewer cannot join audience',join(reviewer,'reviewer'));
  await yes('A joins',join(a,'fanA'));await yes('B joins',join(b,'fanB'));
  await yes('A sends real admission form',setDoc(req(a,'fanA'),{uid:'fanA',name:'Synthetic A',email:'fanA@example.test',
    profession:'ممثلون',region:'Test',bio:'',consent:true,state:'pending',createdAt:now(),reviewedAt:null}));
  await no('A cannot grant own access',setDoc(doc(a,'chatAccess','fanA'),{enabled:true}));
  await no('A cannot grant own admin',setDoc(doc(a,'chatAdmins','fanA'),{enabled:true}));
  await no('A cannot access professional room while pending',getDocs(query(room(a,'ممثلون'),limit(50))));
  await yes('A publishes while pending',publish(a,'fanA',p1));await yes('B publishes',publish(b,'fanB',p2));
  equal((await yes('A sees audience feed',feed(a))).size,2);
  await yes('A follows B',follow(a,'fanA','fanB'));
  await yes('A likes B profile',likeProfile(a,'fanA','fanB'));
  await yes('A likes B post',likePost(a,'fanA',p2));
  equal((await yes('count one post like',countLike(b,p2))).data().count,1);
  equal((await yes('B has one profile like',getDocs(query(collection(b,'vipAudienceSocialV1','fanB','likes'),limit(50))))).size,1);
  await yes('A comments on B post',send(a,'fanA',p2,c1));
  await no('A cannot spam second comment',send(a,'fanA',p2,c2));
  equal((await yes('B reads comment',getDoc(comment(b,p2,c1)))).data().authorUid,'fanA');
  await yes('B reports comment',flag(b,p2,c1,'fanB'));
  await no('A cannot read report queue',getDocs(queue(a,'comment')));
  await no('official artist cannot review',getDocs(queue(artist,'comment')));
  equal((await yes('reviewer sees one comment report',getDocs(queue(reviewer,'comment')))).size,1);
  await yes('reviewer removes comment and records exact decision',resolve(reviewer,p2,c1,'fanB','removed','L'.repeat(20)));
  equal((await yes('B sees removed comment',getDoc(comment(b,p2,c1)))).exists(),false);
  equal((await yes('parent remains',getDoc(post(b,p2)))).exists(),true);
  equal((await yes('comment queue resolved',getDocs(queue(reviewer,'comment')))).size,0);
  await yes('B reports A post',flag(b,p1,'','fanB'));
  await yes('reviewer dismisses report and keeps content',resolve(reviewer,p1,'','fanB','dismissed','M'.repeat(20)));
  equal((await yes('A post remains',getDoc(post(b,p1)))).exists(),true);
  equal((await yes('two moderation decisions',getDocs(query(collection(reviewer,'vipAudienceModerationLogV1'),limit(50))))).size,2);
  await no('audience cannot see moderation log',getDoc(log(b,'L'.repeat(20))));
  await no('official artist cannot see moderation log',getDoc(log(artist,'L'.repeat(20))));
  // Atomic admission moves A to the official area without creating an admin grant.
  const approve=writeBatch(reviewer);
  approve.update(req(reviewer,'fanA'),{state:'approved',reviewedAt:now()});
  approve.set(doc(reviewer,'chatAccess','fanA'),{enabled:true});
  await yes('reviewer approves admission atomically',approve.commit());
  equal((await yes('A sees approved state',getDoc(req(a,'fanA')))).data().state,'approved');
  await yes('A enters approved professional room',getDocs(query(room(a,'ممثلون'),limit(50))));
  await yes('A can write in approved room',setDoc(doc(room(a,'ممثلون'),'synthetic'),{senderUid:'fanA',text:'Synthetic room message',createdAt:now()}));
  await no('A cannot enter another profession',getDocs(query(room(a,'موسيقيون'),limit(50))));
  await no('A no longer sees audience feed',feed(a));
  await no('A no longer posts as audience',publish(a,'fanA',p3));
  await no('A no longer sees ordinary like markers',getDoc(doc(a,'vipAudiencePostLikesV1','fanA','given',p2)));
  await no('A no longer sees ordinary comments',getDocs(query(collection(a,'vipAudiencePostsV1',p2,'comments'),limit(50))));
  await no('B cannot resolve promoted A audience profile',getDoc(profile(b,'fanA')));
  await no('B cannot add like to promoted author',likePost(b,'fanB',p1));
  await no('B cannot comment on promoted author',send(b,'fanB',p1,c2));
  await yes('B remains ordinary audience',feed(b));
  await no('B cannot enter professional room',getDocs(query(room(b,'ممثلون'),limit(50))));
  await yes('A official social follows official peer',follow(a,'fanA','artist','vipMemberSocialV1'));
  await no('B cannot enter official social',follow(b,'fanB','artist','vipMemberSocialV1'));
  await no('A approval not admin admission list',getDocs(query(collection(a,'vipAdmissionRequestsV1'),where('state','==','pending'),limit(50))));
  await no('A approval not admin report queue',getDocs(queue(a,'post')));
  await no('A approval not admin log',getDocs(query(collection(a,'vipAudienceModerationLogV1'),limit(50))));
  const leave=writeBatch(a);leave.update(profile(a,'fanA'),{active:false,updatedAt:now()});leave.delete(directory(a,'fanA'));
  await yes('promoted user can close old audience profile',leave.commit());
  await no('promoted user cannot return to audience',join(a,'fanA'));
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'chatAdmins','reviewer'),{enabled:false}));
  await no('revoked reviewer loses report access',getDocs(queue(reviewer,'post')));
  await no('revoked reviewer loses decision log',getDocs(query(collection(reviewer,'vipAudienceModerationLogV1'),limit(50))));
  console.log(`PASS: ${checks} end-to-end cross-release role and interaction assertions (${full?'verified full staging candidate on local emulator':'repository fragments on local emulator'}).`);
}finally{try{await env.clearFirestore();}finally{await env.cleanup();}}
