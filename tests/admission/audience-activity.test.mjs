// Offline Firestore rules rehearsal for the Update 37 read-only queries.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, setDoc, writeBatch, orderBy, limit, query, Timestamp } from 'firebase/firestore';

if (!/^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST || '')) {
  throw Error('Local loopback emulator required; no live Firebase access');
}
const f = name => fs.readFileSync(new URL('../../firebase/' + name, import.meta.url), 'utf8');
const rules = `rules_version='2';service cloud.firestore {match /databases/{database}/documents {${['vip_admission.rules.txt','vip_professional_rooms.rules.txt','vip_member_social.rules.txt','vip_audience.rules.txt'].map(f).join('\n')} match /{document=**} {allow read,write:if false;}}}`;
const env = await initializeTestEnvironment({projectId:'demo-vip-admission',firestore:{rules}});
const user = (uid, verified = true) => env.authenticatedContext(uid,{email:uid+'@example.test',email_verified:verified}).firestore();
const owner = user('owner'), other = user('other'), artist = user('artist'),
  pending = user('pending'), unverified = user('owner',false), banned = user('banned'),
  anon = env.unauthenticatedContext().firestore();
const edge = (db, uid, kind, actor) => doc(db,'vipAudienceSocialV1',uid,kind,actor);
const profile = (db, uid) => doc(db,'vipAudienceMembersV1',uid);
const recent = (db, uid, kind, count = 20) =>
  getDocs(query(collection(db,'vipAudienceSocialV1',uid,kind),orderBy('createdAt','desc'),limit(count)));
let checks = 0;
const yes = async p => {const result = await assertSucceeds(p); checks++; return result;};
const no = async p => {await assertFails(p); checks++;};

try {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore(), b = writeBatch(db);
    const base = Timestamp.fromMillis(1000000);
    for (const uid of ['owner','other','artist','pending','banned',...Array.from({length:24},(_,i)=>'fan'+i)]) {
      b.set(profile(db,uid),{displayName:'Synthetic '+uid,active:true,createdAt:base,updatedAt:base});
    }
    b.set(doc(db,'chatAccess','artist'),{enabled:true});
    b.set(doc(db,'chatSanctions','banned'),{mode:'ban'});
    b.set(doc(db,'vipAdmissionRequestsV1','pending'),{uid:'pending',state:'pending',profession:'ممثلون'});
    for (let i=0; i<24; i++){
      const actor='fan'+i, createdAt=Timestamp.fromMillis(1000000 + i*1000);
      b.set(edge(db,'owner','followers',actor),{createdAt});
      b.set(edge(db,actor,'following','owner'),{createdAt});
      b.set(edge(db,'owner','likes',actor),{createdAt});
      b.set(edge(db,actor,'givenLikes','owner'),{createdAt});
    }
    await b.commit();
  });
  for (const kind of ['followers','likes']) {
    const result = await yes(recent(owner,'owner',kind));
    assert.equal(result.size,20); checks++;
    assert.deepEqual(result.docs.map(d=>d.id),Array.from({length:20},(_,i)=>'fan'+(23-i))); checks++;
    await no(recent(artist,'owner',kind));
    await no(recent(banned,'owner',kind));
    await no(recent(unverified,'owner',kind));
    await no(recent(anon,'owner',kind));
    // Pending applicants are ordinary until approved.
    await yes(recent(pending,'owner',kind));
    // The old rules do allow ordinary members to see social-list data;
    // Update 37's UI reads only its signed-in viewer, not a new private ACL.
    await yes(recent(other,'owner',kind));
    await no(recent(owner,'owner',kind,5001));
  }
  await yes(getDoc(profile(owner,'fan23')));
  // Retained historical edges must never resolve to an official profile.
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatAccess','fan23'),{enabled:true}));
  await no(getDoc(profile(owner,'fan23')));
  assert.equal((await yes(recent(owner,'owner','followers'))).docs[0].id,'fan23'); checks++;
  // Promotion invalidates all ordered queries by the viewer.
  await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'chatAccess','owner'),{enabled:true}));
  await no(recent(owner,'owner','followers'));
  await no(recent(owner,'owner','likes'));
  await no(getDoc(profile(owner,'fan22')));
  console.log(`PASS: ${checks} audience activity query and eligibility assertions (offline fragment rules).`);
} finally {
  await env.cleanup();
}
