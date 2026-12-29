import fs from 'node:fs';
import { initializeTestEnvironment,assertSucceeds,assertFails } from '@firebase/rules-unit-testing';
import { doc,setDoc,updateDoc,getDoc,getDocs,collection,serverTimestamp,writeBatch,Timestamp } from 'firebase/firestore';
const fragment=fs.readFileSync('../../firebase/vip_pk.rules.txt','utf8');
const env=await initializeTestEnvironment({projectId:'demo-vip-pk',firestore:{rules:"rules_version = '2'; service cloud.firestore { match /databases/{database}/documents {"+fragment+"\nmatch /{document=**} {allow read,write: if false;}\n}}" }});
const user=(id,verified=true)=>env.authenticatedContext(id,{email_verified:verified}).firestore();
const [admin,alice,bob,carol,dave,muted,banned,outsider,unverified]=['admin','alice','bob','carol','dave','muted','banned','outsider','unverified'].map(x=>user(x,x!=='unverified'));
const stage=db=>doc(db,'vipPkArenaV1','stage');
const vote=(db,id,uid)=>doc(db,'vipPkRoundsV1',id,'votes',uid);
const choice=(db,id,uid)=>doc(db,'vipPkRoundsV1',id,'choices',uid);
const tick=()=>serverTimestamp();
const round=(id,mode)=>({session:id,mode,state:'waiting',createdAt:tick(),startedAt:null,seconds:{vote:120,xo:180,rps:60}[mode],aUid:'',aName:'',bUid:'',bName:'',aScore:0,bScore:0,board:Array(9).fill(''),turn:'X',lastMove:-1,aReady:false,bReady:false});
const v='V'.repeat(20),x='X'.repeat(20),r='R'.repeat(20),n='N'.repeat(20);
const join=(db,side,uid)=>updateDoc(stage(db),{[side+'Uid']:uid,[side+'Name']:uid});
const start=()=>updateDoc(stage(admin),{state:'running',startedAt:tick()});
const cast=(db,uid,id,side,scores)=>{
  const b=writeBatch(db);b.set(vote(db,id,uid),{side,createdAt:tick()});b.update(stage(db),scores);return b.commit();
};
const pick=(db,uid,id,side,c)=>{
  const b=writeBatch(db);b.set(choice(db,id,uid),{choice:c,createdAt:tick()});b.update(stage(db),{[side+'Ready']:true});return b.commit();
};
let board;
const move=(db,index,mark)=>{const next=board.slice();next[index]=mark;return {board:next,turn:mark==='X'?'O':'X',lastMove:index};};
try{
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore();
    for(const uid of ['admin','alice','bob','carol','dave','muted','banned','unverified'])await setDoc(doc(db,'chatAccess',uid),{enabled:true});
    await setDoc(doc(db,'chatAdmins','admin'),{enabled:true});
    await setDoc(doc(db,'chatSanctions','muted'),{mode:'mute'});
    await setDoc(doc(db,'chatSanctions','banned'),{mode:'ban'});
  });
  await assertFails(setDoc(stage(alice),round(v,'vote')));
  await assertSucceeds(setDoc(stage(admin),round(v,'vote')));
  await assertSucceeds(getDoc(stage(alice)));
  await assertFails(getDoc(stage(outsider)));await assertFails(getDoc(stage(banned)));await assertFails(getDoc(stage(unverified)));
  await assertFails(getDoc(stage(env.unauthenticatedContext().firestore())));
  await assertFails(start());
  await assertFails(join(alice,'a','bob'));await assertFails(join(muted,'a','muted'));
  await assertSucceeds(join(alice,'a','alice'));
  await assertFails(join(alice,'b','alice'));
  await assertSucceeds(join(bob,'b','bob'));
  await assertFails(join(carol,'b','carol'));await assertFails(updateDoc(stage(alice),{state:'running',startedAt:tick()}));
  await assertSucceeds(start());
  await assertFails(setDoc(stage(admin),round(x,'xo'))); // cannot replace an active round
  await assertFails(updateDoc(stage(carol),{aScore:100}));
  await assertFails(setDoc(vote(carol,v,'carol'),{side:'a',createdAt:tick()}));
  await assertFails(cast(alice,'alice',v,'a',{aScore:1}));
  await assertFails(cast(muted,'muted',v,'a',{aScore:1}));
  await assertFails(cast(carol,'carol',v,'a',{aScore:2}));
  await assertFails(cast(carol,'dave',v,'a',{aScore:1}));
  await assertSucceeds(cast(carol,'carol',v,'a',{aScore:1}));
  await assertFails(cast(carol,'carol',v,'b',{bScore:1}));
  await assertFails(getDoc(vote(dave,v,'carol')));
  await assertSucceeds(getDoc(vote(carol,v,'carol')));
  await assertFails(getDocs(collection(admin,'vipPkRoundsV1',v,'votes')));
  await assertSucceeds(cast(dave,'dave',v,'b',{bScore:1}));
  const result=(await getDoc(stage(alice))).data();if(result.aScore!==1||result.bScore!==1)throw new Error('score invalid');
  await env.withSecurityRulesDisabled(ctx=>updateDoc(stage(ctx.firestore()),{startedAt:Timestamp.fromMillis(Date.now()-125000)}));
  await assertFails(cast(admin,'admin',v,'a',{aScore:2}));
  await assertSucceeds(setDoc(stage(admin),round(x,'xo')));
  await assertSucceeds(join(alice,'a','alice'));await assertSucceeds(join(bob,'b','bob'));await assertSucceeds(start());
  board=Array(9).fill('');
  await assertFails(updateDoc(stage(bob),move(bob,0,'X')));
  await assertFails(updateDoc(stage(alice),{board:['X','X','','','','','','',''],turn:'O',lastMove:0}));
  await assertFails(updateDoc(stage(alice),{board:['O','','','','','','','',''],turn:'O',lastMove:0}));
  for(const [db,i,mark] of [[alice,0,'X'],[bob,3,'O'],[alice,1,'X'],[bob,4,'O'],[alice,2,'X']]){
    const data=move(db,i,mark);await assertSucceeds(updateDoc(stage(db),data));board=data.board;
  }
  await assertFails(updateDoc(stage(bob),move(bob,5,'O')));
  await assertSucceeds(setDoc(stage(admin),round(r,'rps')));
  await assertSucceeds(join(alice,'a','alice'));await assertSucceeds(join(bob,'b','bob'));await assertSucceeds(start());
  await assertFails(setDoc(choice(alice,r,'alice'),{choice:'rock',createdAt:tick()}));
  await assertFails(updateDoc(stage(alice),{aReady:true}));
  await assertFails(pick(carol,'carol',r,'a','rock'));
  await assertFails(pick(alice,'alice',r,'a','bad'));
  await assertSucceeds(pick(alice,'alice',r,'a','rock'));
  await assertFails(getDoc(choice(bob,r,'alice')));await assertFails(getDoc(choice(admin,r,'alice')));
  await assertSucceeds(getDoc(choice(alice,r,'alice')));await assertFails(pick(alice,'alice',r,'a','paper'));
  await assertSucceeds(pick(bob,'bob',r,'b','scissors'));
  await assertSucceeds(getDoc(choice(bob,r,'alice')));await assertSucceeds(getDoc(choice(carol,r,'bob')));
  await assertFails(getDocs(collection(admin,'vipPkRoundsV1',r,'choices')));
  await assertFails(updateDoc(choice(alice,r,'alice'),{choice:'paper'}));
  await assertSucceeds(setDoc(stage(admin),round(n,'vote')));
  await assertFails(getDoc(choice(carol,r,'bob')));
  await assertSucceeds(updateDoc(stage(admin),{state:'cancelled'}));
  console.log('VIP PK: verified membership, one ballot, atomic scores, timeout, fair XO moves, sealed RPS choices, administration and isolation: PASS');
}finally{await env.cleanup();}
