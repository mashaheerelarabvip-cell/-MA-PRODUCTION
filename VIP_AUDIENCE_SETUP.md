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
