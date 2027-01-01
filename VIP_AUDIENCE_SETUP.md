# Update 36 draft — separate free audience community

## Audience vs official members
Confirmed Firebase Auth users with no sanction or official membership may opt into a free audience profile using a self-described display name. No profession, fee or admission review is required. The main header, membership section and signed-in account link to the community. Ordinary participants can browse eligible audience profiles, publish text, like/follow/unfollow audience profiles, view social lists and report content.

An account with any existing chatAccess membership record (including a disabled legacy membership), an approved admission application, or an administration record cannot join the ordinary audience. An approved professional application and chatAccess grant immediately make a former audience participant ineligible at the database rules level, regardless of the historical active flag. Official members retain their official area: audience membership never grants VIP Messenger, private conversations, professional rooms, official profile access, paid entitlements or administration. Authorized active reviewers have separate moderation access, not audience enrollment. Pending applicants remain ordinary until approved.

The directory holds only bounded, paginated stubs (UID, active flag and timestamp); profile display names must be resolved individually with current membership checks. Profile and directory signup/leave are atomic. Stale stubs and old audience posts/relationships can remain after promotion or departure, but cannot resolve to an official member's profile or grant participation. The former participant may close their old audience profile, and existing relations can be removed by either endpoint. Counts may include historical relationships until removed. No professional data or private Reel follows are copied or migrated. The feed displays up to 50 posts; directory pages up to 30 records; social counts are bounded to 5,000. Audience follows and likes require atomic mirrored edges (outgoing like markers are private).

## Abuse controls
Posts contain only author UID, text (1–500 characters) and server timestamp. Coupled posting state enforces a 15-second cooldown and prevents independent post/cooldown writes or impersonation. No text editing, attachments or payments. Audience participants can report a post once. Authorized active reviewers can review and resolve reports or remove posts through a separate moderation page; authors can delete their own historical posts. Sanctions prohibit participation and two-way blocks prevent new social relations. Prior relationships/posts are not automatically removed. No new IAM role or cloud service is required.

## Release gates
1. Keep this work stacked on Update 35; do not merge until Updates 34/35 have passed their live verification and release gates.
2. Run isolated audience rules checks and Flutter build without deployment. 118 passing local emulator assertions cover verified free signup, official/legacy account denial, approved promotion, profile and directory privacy, independent professional areas, posting cooldown, separate moderation, paired social edges, leaving and sanctions.
3. Review and back up complete Firebase rules. Insert firebase/vip_audience.rules.txt once inside the existing documents match only after admission, professional and social rules are installed. Ensure existing own-account reads for chatAccess, chatAdmins and chatSanctions work even when the document is absent; check for broader overlapping allows. Existing production authentication and billing are unchanged.
4. Run live staging direct SDK and UI checks with verified synthetic ordinary users, pending applicants, official/disabled legacy members, immediate promotion, sanctions, blocks and authorized reviewers. Test directory and aggregate queries, signup, leaving, and protected routes. Emulator tests alone do not replace live checks. Publish only after validation and authorized rollback review.

## Chained verification (Updates 34–36)
The cross-release smoke test in tests/admission/staging-chain-smoke.mjs covers 53 checks using uniquely prefixed synthetic fixtures and cleans up its documents. CI runs it with the audience rules test. It exercises account-status reads, ordinary sign-up, reporting, professional and audience social graphs, actual atomic approval, instant audience lockout, and access to only the approved profession. This is separate from the audience-only 118-assertion suite.

For a local emulator with the complete exported staging rules, set FULL_STAGING_RULES_FILE to that file and run:
```sh
cd tests/admission
npm install --no-audit --no-fund
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node staging-chain-smoke.mjs --emulator'
```
Without the file the emulator uses the four repository fragments plus minimal own-account status reads from the staging baseline. That does **not** certify the rest of the Firebase rules.

For a real SDK test, first verify the authorized isolated project ID is ma-vip-update-34-test, rules for Updates 34–36 are installed there, email/password authentication is enabled, and application-default credentials can administer only the test fixtures. Install firebase-admin locally (do not commit credentials or keys):
```sh
cd tests/admission
npm install --no-save --no-audit --no-fund firebase-admin
export CONFIRM_STAGING_PROJECT=ma-vip-update-34-test
export FIREBASE_PROJECT_ID=ma-vip-update-34-test
# Supply this project’s Firebase web API key through the environment.
# Use authenticated Application Default Credentials, never a production key.
node staging-chain-smoke.mjs --live-staging
```
The script refuses unconfirmed or conflicting project configurations, confirms every test login token's project, and removes only its own uniquely named fixtures. A live staging success must be recorded separately; it cannot be inferred from emulator success.

## Full-staging-rules rehearsal — 2027-01-01
Read the existing rules from the dedicated Firebase test project ma-vip-update-34-test (not production). The private working copy is byte-for-byte identical to the console export:
- Baseline (Update 34), SHA-256: `762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d`
- Candidate (Updates 34–36), SHA-256: `d2c6de9b1873f81c6aa7d7295c4c784e2d8e0052b33629b297dc290ed3ca40ee`
- Exact transformation: preserve the existing full rule file; insert the existing Update 35 and 36 fragments, in that order, immediately before the final default-deny match. No previous rules changed. Keep the baseline privately for rollback; do not replace production rules with this test-project snapshot.

Real emulator results against the complete candidate: 118 audience assertions, 54 member-social assertions, and 53 cross-release end-to-end checks all passed. A separate legacy regression checked 48 cases each against baseline and candidate (96 total), testing official chat, member profiles, Reels, live pilot, PK, private room content and role restrictions. This verifies the tested legacy behavior was preserved. No live SDK test or production release is implied.

The full-rules regression requires the exact exported baseline and the candidate file. Supply absolute local file paths in the environment. The script independently verifies the baseline hash and the precise insertion of the two repository fragments, refuses non-loopback use, and checks existing VIP access before and after the insertion. Use a fresh emulator for each run (the full rules may require a bounded Java heap).
```sh
cd tests/admission
export BASELINE_STAGING_RULES_FILE=/absolute/path/to/exported-test-baseline.rules
export EXPECTED_STAGING_BASELINE_SHA256=762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d
export FULL_STAGING_RULES_FILE=/absolute/path/to/reviewed-test-candidate.rules
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node full-rules-regression.mjs --baseline'
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node full-rules-regression.mjs --candidate'
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node audience.test.mjs'
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node social.test.mjs'
npx firebase emulators:exec --only firestore --project demo-vip-admission 'node staging-chain-smoke.mjs --emulator'
```
If the live test-project rules changed since export, stop, re-export, review the differences and rerun before installing a candidate. Final release remains gated on live staging SDK, real verified test logins, and separately authorized production rollout.

## Offline preparation checkpoint — no deployment
The live rules editor did not retain the initial staging publication on reload. The exact prior baseline was still active at the last verified reading. The historical full-rehearsal candidate hash above differs from the deterministic reconstruction hash, so those earlier test results do not certify the new candidate. The complete private export is not in GitHub; repository fragments and test fixtures are not a replacement for it.

The new preparation command is entirely offline, accepts only the identified isolated staging project, verifies the exact baseline and fragment SHA-256 values, preserves all baseline bytes except the insertion, and refuses to overwrite any existing file. Its self-test now runs in audience CI, including when the admission, room, social, audience or preparation code changes. It never publishes rules or accesses credentials.

```sh
node tests/admission/prepare-staging-rules.mjs --self-test
node tests/admission/prepare-staging-rules.mjs --confirm-project ma-vip-update-34-test /private/export.rules /private/candidate.rules
```
The generated candidate must have SHA-256 `d03ac3d1a7e6b91028256d55ca2ed5e3a45fa0e8fdd7b08c5e20a85b19c4ce37`. It is an **unpublished, unapproved-for-deployment** reconstruction, not the historical candidate. Repeat all complete-rule emulator tests and record the exact candidate hash and outcomes. A live staging verification requires separately isolated authorized access to `ma-vip-update-34-test`. No production credentials, rules, data, merge or deployment are needed for this checkpoint.
