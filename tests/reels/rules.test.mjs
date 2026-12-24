import fs from "node:fs";
import { initializeTestEnvironment, assertSucceeds, assertFails } from "@firebase/rules-unit-testing";
import { doc, setDoc, updateDoc, getDoc, getDocs, deleteDoc, collection, query, where, limit, serverTimestamp, getCountFromServer } from "firebase/firestore";
const fragment=fs.readFileSync("../../firebase/vip_reels.rules.txt","utf8");
const env=await initializeTestEnvironment({
  projectId:"demo-vip-reels",
  firestore:{rules:"rules_version = '2'; service cloud.firestore { match /databases/{database}/documents {"+fragment+"\n}}"}
});
const tick=()=>serverTimestamp();
const post=(owner,extra={})=>({owner,kind:"photo",caption:"sample",photo:"YWJj",status:"pending",createdAt:tick(),updatedAt:tick(),...extra});
const user=(id,verified=true)=>env.authenticatedContext(id,{email_verified:verified}).firestore();
const [alice,bob,admin,muted,banned,outsider,unverified]=[user("alice"),user("bob"),user("admin"),user("muted"),user("banned"),user("outsider"),user("alice",false)];
const postDoc=(db,id="p")=>doc(db,"vipReelsV1",id);
try{
 await env.withSecurityRulesDisabled(async context=>{
   const db=context.firestore();
   for(const uid of ["alice","bob","admin","muted","banned"])await setDoc(doc(db,"chatAccess",uid),{enabled:true});
   await setDoc(doc(db,"chatAdmins","admin"),{enabled:true});
   await setDoc(doc(db,"chatSanctions","muted"),{mode:"mute"});
   await setDoc(doc(db,"chatSanctions","banned"),{mode:"ban"});
 });
 await assertSucceeds(setDoc(postDoc(alice),post("alice")));
 await assertFails(setDoc(postDoc(bob,"bad"),post("alice")));
 await assertFails(setDoc(postDoc(alice,"bad"),post("alice",{status:"approved"})));
 await assertFails(setDoc(postDoc(muted,"bad"),post("muted")));
 await assertFails(setDoc(postDoc(alice,"large"),post("alice",{photo:"A".repeat(220001)})));
 await assertSucceeds(getDoc(postDoc(alice)));
 await assertFails(getDoc(postDoc(bob)));
 await assertFails(getDoc(postDoc(outsider)));
 await assertFails(getDoc(postDoc(unverified)));
 await assertSucceeds(getDocs(query(collection(admin,"vipReelsV1"),where("status","==","pending"),limit(20))));
 await assertSucceeds(getDocs(query(collection(alice,"vipReelsV1"),where("owner","==","alice"),limit(20))));
 await assertFails(updateDoc(postDoc(alice),{status:"approved",updatedAt:tick()}));
 await assertSucceeds(updateDoc(postDoc(admin),{status:"approved",updatedAt:tick()}));
 await assertSucceeds(getDocs(query(collection(bob,"vipReelsV1"),where("status","==","approved"),limit(20))));
 await assertFails(getDocs(query(collection(bob,"vipReelsV1"),where("status","==","pending"),limit(20))));
 await assertFails(getDoc(postDoc(banned)));
 const like=doc(bob,"vipReelsV1","p","likes","bob");
 await assertSucceeds(setDoc(like,{createdAt:tick()}));
 await assertFails(setDoc(doc(bob,"vipReelsV1","p","likes","alice"),{createdAt:tick()}));
 await assertSucceeds(getCountFromServer(collection(bob,"vipReelsV1","p","likes")));
 await assertSucceeds(deleteDoc(like));
 const comment=doc(bob,"vipReelsV1","p","comments","c");
 await assertSucceeds(setDoc(comment,{owner:"bob",text:"hi",createdAt:tick()}));
 await assertFails(setDoc(doc(muted,"vipReelsV1","p","comments","c2"),{owner:"muted",text:"hi",createdAt:tick()}));
 await assertSucceeds(setDoc(doc(bob,"vipReelFollowsV1","bob","members","alice"),{target:"alice",createdAt:tick()}));
 await assertFails(getDoc(doc(alice,"vipReelFollowsV1","bob","members","alice")));
 await assertSucceeds(setDoc(doc(bob,"vipReelReportsV1","p_bob"),{postId:"p",reporter:"bob",reason:"report",createdAt:tick()}));
 await assertFails(getDoc(doc(bob,"vipReelReportsV1","p_bob")));
 await assertSucceeds(getDocs(query(collection(admin,"vipReelReportsV1"),limit(50))));
 await assertSucceeds(updateDoc(postDoc(alice),{caption:"edited",status:"pending",updatedAt:tick()}));
 await assertFails(getDoc(postDoc(bob)));
 await assertSucceeds(updateDoc(postDoc(admin),{status:"approved",updatedAt:tick()}));
 await assertSucceeds(updateDoc(postDoc(alice),{status:"removed",caption:"",photo:"",updatedAt:tick()}));
 await assertFails(getDoc(postDoc(bob)));
 await assertFails(getDoc(comment));
 console.log("VIP Reels Firestore moderation and membership rules: all checks passed");
}finally{await env.cleanup();}
