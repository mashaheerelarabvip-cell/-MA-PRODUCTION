// Offline-only preparation of the Update 35–36 candidate from the exact
// exported Update 34 staging baseline. This script cannot deploy rules,
// sign in to Firebase, access a network, or modify the baseline.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';

const STAGING_PROJECT = 'ma-vip-update-34-test';
const BASELINE_SHA = '762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d';
// Observed deterministic reconstruction; this is NOT a deployment approval
// or the older rehearsal hash. Repeat the complete emulator suite.
const RECONSTRUCTED_SHA = 'd03ac3d1a7e6b91028256d55ca2ed5e3a45fa0e8fdd7b08c5e20a85b19c4ce37';
const EXPECTED = [
  ['vip_member_social.rules.txt', '6da1c12b758366b9444f2404e2dc05054139442cfeec1f672f347f0cbfce2438'],
  ['vip_audience.rules.txt', '6f211e21f0b3c7ed018d9bea4e7af42c16f5901df33627966eb383d20b08b619'],
];
const footer = Buffer.from('  match /{document=**} { allow read, write: if false; }\n }\n}\n');
const newline = Buffer.from('\n');
const hash = bytes => createHash('sha256').update(bytes).digest('hex');

function requireStaging(project) {
  assert.equal(project, STAGING_PROJECT, 'Only the explicitly identified isolated test project is permitted');
}

function loadFragments() {
  return EXPECTED.map(([filename, expected]) => {
    const bytes = fs.readFileSync(new URL('../../firebase/' + filename, import.meta.url));
    assert.equal(hash(bytes), expected, 'Unreviewed fragment: ' + filename);
    return bytes;
  });
}

function prepare(baseline, expectedBaseline, fragments) {
  assert.equal(hash(baseline), expectedBaseline, 'Baseline identity mismatch; export and review again before continuing');
  const source = baseline.toString('utf8');
  assert.ok(baseline.equals(Buffer.from(source, 'utf8')), 'Invalid UTF-8');
  assert.ok(baseline.subarray(-footer.length).equals(footer), 'Unexpected default-deny footer');
  assert.ok(source.includes('function vaSigned()') && source.includes('function vrMayEnter('), 'Missing approved prior rule helpers');
  assert.ok(!source.includes('function vsActive(') && !source.includes('function auOfficial('), 'New rules already present; do not insert twice');
  assert.equal(fragments.length, 2);
  const prefix = baseline.subarray(0, -footer.length);
  const candidate = Buffer.concat([prefix, fragments[0], newline, fragments[1], newline, footer]);
  // Verify lossless removal of precisely the new insertion.
  const inserted = fragments[0].length + fragments[1].length + 2;
  assert.ok(Buffer.concat([candidate.subarray(0, prefix.length), candidate.subarray(prefix.length + inserted)]).equals(baseline));
  return candidate;
}

function selfTest() {
  const fragments = loadFragments();
  const good = Buffer.concat([Buffer.from('function vaSigned() {}\nfunction vrMayEnter(room) {}\n'), footer]);
  requireStaging(STAGING_PROJECT);
  assert.throws(() => requireStaging('ma-production-vip'));
  const candidate = prepare(good, hash(good), fragments);
  assert.ok(candidate.includes(fragments[0]) && candidate.includes(fragments[1]));
  assert.throws(() => prepare(good, BASELINE_SHA, fragments), /Baseline identity mismatch/);
  const wrongFooter = Buffer.from('function vaSigned() {}\nfunction vrMayEnter(room) {}\n');
  assert.throws(() => prepare(wrongFooter, hash(wrongFooter), fragments), /Unexpected default-deny footer/);
  assert.throws(() => prepare(candidate, hash(candidate), fragments), /already present/);
  const missing = Buffer.concat([Buffer.from('function vaSigned() {}\n'), footer]);
  assert.throws(() => prepare(missing, hash(missing), fragments), /Missing approved prior rule helpers/);
  console.log('PASS: offline preparation guards and byte-preserving insertion (synthetic input; no live/full-rule test).');
}

const args = process.argv.slice(2);
try {
  if (args.length === 1 && args[0] === '--self-test') {
    selfTest();
  } else {
    assert.equal(args.length, 4, 'Usage: node prepare-staging-rules.mjs --confirm-project ma-vip-update-34-test /private/export.rules /private/candidate.rules');
    assert.equal(args[0], '--confirm-project');
    requireStaging(args[1]);
    const baseline = fs.readFileSync(args[2]);
    const candidate = prepare(baseline, BASELINE_SHA, loadFragments());
    assert.equal(hash(candidate), RECONSTRUCTED_SHA, 'Unexpected reconstruction. Stop for review.');
    // Exclusive create; backups and pre-existing candidates are never overwritten.
    fs.writeFileSync(args[3], candidate, {flag: 'wx', mode: 0o600});
    console.log('Baseline SHA-256:', hash(baseline));
    console.log('Candidate SHA-256:', hash(candidate));
    console.log('Candidate prepared locally; NOT published. Full baseline/candidate regression, audience, social and chained emulator tests, followed by authorized live staging verification, are still required.');
  }
} catch (error) {
  console.error('STOP:', error.message);
  process.exitCode = 1;
}
