// Offline only. Never deploys, signs in, or contacts Firebase.
// Requires the exact reviewed Update 34 isolated-staging export, not production.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {resolve,join} from 'node:path';
import {fileURLToPath} from 'node:url';

export const RELEASE46_STAGING_PROJECT='ma-vip-update-34-test';
export const RELEASE46_BASELINE_SHA256='762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d';
const expected=[
  ['vip_member_social.rules.txt','6da1c12b758366b9444f2404e2dc05054139442cfeec1f672f347f0cbfce2438','function vsActive('],
  ['vip_audience.rules.txt','6f211e21f0b3c7ed018d9bea4e7af42c16f5901df33627966eb383d20b08b619','function auOfficial('],
  ['vip_audience_post_likes.rules.txt','0c45dbcee897c92b0e342737ad311565246207d18ef04156db59ad7f1aa5837f','function aplIncoming('],
  ['vip_audience_comments.rules.txt','866ee8a69133b7bbb26c6f945c6eb1ffb328d343e6477dce19a51e1dcfc3f56a','function acState('],
  ['vip_audience_moderation.rules.txt','789da8fd2269e12aa5f4ca615b70fd038efb77fe217c2945c592ec3095651adb','function amReport('],
];
const footer=Buffer.from('  match /{document=**} { allow read, write: if false; }\n }\n}\n');
const nl=Buffer.from('\n');
export const sha256=bytes=>createHash('sha256').update(bytes).digest('hex');
function requireStaging(project){
  assert.equal(project,RELEASE46_STAGING_PROJECT,'Only the explicitly identified isolated test project is permitted');
}
function checkedFragments(read=name=>fs.readFileSync(new URL('../../firebase/'+name,import.meta.url))){
  return expected.map(([name,digest,marker])=>{
    const bytes=read(name);
    assert.equal(sha256(bytes),digest,'Unreviewed fragment: '+name);
    assert.ok(bytes.toString('utf8').includes(marker),'Missing fragment marker: '+name);
    return bytes;
  });
}
function assemble(baseline,digest,fragments){
  assert.equal(sha256(baseline),digest,'Baseline identity mismatch; stop and review the exact staging export');
  const source=baseline.toString('utf8');
  assert.ok(baseline.equals(Buffer.from(source,'utf8')),'Invalid UTF-8 baseline');
  assert.ok(baseline.subarray(-footer.length).equals(footer),'Unexpected default-deny footer');
  assert.ok(source.includes('function vaSigned()')&&source.includes('function vrMayEnter('),'Missing reviewed prior rule helpers');
  for(const [, ,marker] of expected)assert.ok(!source.includes(marker),'Fragment already present: '+marker);
  assert.equal(fragments.length,expected.length,'Incomplete fragments');
  const prefix=baseline.subarray(0,-footer.length);
  const insertion=Buffer.concat(fragments.flatMap(bytes=>[bytes,nl]));
  const candidate=Buffer.concat([prefix,insertion,footer]);
  assert.ok(Buffer.concat([candidate.subarray(0,prefix.length),candidate.subarray(prefix.length+insertion.length)]).equals(baseline),'Baseline bytes changed');
  return candidate;
}
export function verifyRelease46Bytes(baseline,candidate){
  const exact=assemble(baseline,RELEASE46_BASELINE_SHA256,checkedFragments());
  assert.ok(candidate.equals(exact),'Candidate differs from the exact five-fragment insertion');
  return sha256(candidate);
}
function selfTest(){
  const fragments=checkedFragments();
  const good=Buffer.concat([Buffer.from('function vaSigned() {}\nfunction vrMayEnter(room) {}\n'),footer]);
  requireStaging(RELEASE46_STAGING_PROJECT);
  assert.throws(()=>requireStaging('production'),/isolated test project/);
  const candidate=assemble(good,sha256(good),fragments);
  for(const bytes of fragments)assert.ok(candidate.includes(bytes));
  assert.ok(candidate.subarray(-footer.length).equals(footer));
  assert.throws(()=>assemble(good,RELEASE46_BASELINE_SHA256,fragments),/Baseline identity mismatch/);
  assert.throws(()=>assemble(candidate,sha256(candidate),fragments),/already present/);
  const badFooter=good.subarray(0,-1);
  assert.throws(()=>assemble(badFooter,sha256(badFooter),fragments),/footer/);
  const missing=Buffer.concat([Buffer.from('function vaSigned() {}\n'),footer]);
  assert.throws(()=>assemble(missing,sha256(missing),fragments),/Missing reviewed/);
  assert.throws(()=>assemble(good,sha256(good),fragments.slice(0,4)),/Incomplete fragments/);
  assert.throws(()=>checkedFragments(()=>Buffer.from('altered')),/Unreviewed fragment/);
  assert.throws(()=>verifyRelease46Bytes(good,candidate),/Baseline identity mismatch/);
  const dir=fs.mkdtempSync(join(process.cwd(),'.release46-selftest-'));
  try {
    const path=join(dir,'candidate.rules');
    fs.writeFileSync(path,candidate,{flag:'wx',mode:0o600});
    assert.ok(fs.readFileSync(path).equals(candidate));
    assert.throws(()=>fs.writeFileSync(path,Buffer.from('wrong'),{flag:'wx',mode:0o600}),{code:'EEXIST'});
    assert.ok(fs.readFileSync(path).equals(candidate));
  }finally{fs.rmSync(dir,{recursive:true,force:true});}
  console.log('PASS: exact fragment hashes, isolated-project guard, byte preservation, duplicate/footer/baseline rejection and exclusive output (synthetic input only).');
}
function main(args){
  if(args.length===1&&args[0]==='--self-test'){selfTest();return;}
  assert.equal(args.length,4,'Usage: node prepare-release46-rules.mjs --confirm-project ma-vip-update-34-test /private/baseline.rules /private/candidate.rules');
  assert.equal(args[0],'--confirm-project');requireStaging(args[1]);
  const baseline=fs.readFileSync(args[2]);
  const candidate=assemble(baseline,RELEASE46_BASELINE_SHA256,checkedFragments());
  fs.writeFileSync(args[3],candidate,{flag:'wx',mode:0o600});
  console.log('Baseline SHA-256:',sha256(baseline));
  console.log('Candidate SHA-256:',sha256(candidate));
  console.log('Prepared offline only. No deployment. Complete private-rule regression and isolated staging checks remain required.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  try{main(process.argv.slice(2));}catch(e){console.error('STOP:',e.message);process.exitCode=1;}
}
