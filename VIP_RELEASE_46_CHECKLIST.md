# MA PRODUCTION — Update 46 / release preparation
**Status: HOLD — no merge, Firebase write, Pages deployment, or production test authorized.**

This final draft is stacked after Update 45. It adds only offline release checks, a rule candidate preparation tool, a full-rule regression extension, and this release checklist. No actual app feature, membership schema, or Firebase rule fragment is changed. On the repository's existing deployment workflow, a push/merge to `main` can deploy Pages automatically; do not merge intermediate stacked drafts into main while release is on hold.

## Evidence available
- The 12 draft PRs #34–45 were checked: each remained open, unmerged and linked to its previous draft; #34 targets main. The current #45 head is `2073adb688a12ef8925e076dd1722ac006cfb530`. CI run 53213018402 succeeded (tracked Flutter tests, release web build, and 281 targeted emulator assertions).
- All observed PR-triggered CI runs for #34–45 concluded successfully (13 runs across 12 drafts). In #34 run 53084235473 the build succeeded and the deployment job was explicitly skipped. This does not certify the live environment.
- Update 46: 69 cross-feature assertions passed locally against the seven repository fragments (admission, rooms, official social, ordinary audience, post likes, comments, moderation). The separate rule preparation self-test passed using synthetic input.
- Update 46 CI runs the new journey and composer self-test, all tracked Flutter tests, and a build-only archive. This is compilation evidence, not a signed or production-configured release. Its Firebase configuration may still target existing services: do not launch it or sign in against production. No Pages upload/deploy or live Firebase operation is included.
- Private full staging export is currently missing; do not reconstruct it from partial repository files. No live mobile performance, Firebase rules deployment, official release, or private full-rule regression is claimed.

## Private staging gates (blocked until exact export is supplied and isolated access is authorized)
1. Recover a private copy of the exact reviewed Update 34 staging baseline from **ma-vip-update-34-test**. Keep it outside Git, do not paste credentials, do not access production, and verify SHA-256 is `762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d`. If different, stop for a fresh baseline review; do not force the tool or reuse an old candidate. Baseline includes admission and professional room rules.
2. From `tests/admission` run the **new offline composer**, providing private local input and new output paths (not existing files):
   ```sh
   node prepare-release46-rules.mjs --confirm-project ma-vip-update-34-test /private/baseline.rules /private/update46-candidate.rules
   ```
   The tool checks pinned fragment hashes, retains every baseline byte, inserts Update 35, 36, 41, 42 and 43 fragments before the exact default-deny footer, rejects already-inserted fragments, and refuses to overwrite. It cannot deploy. Do not use the older Update 35–36-only composer for this release.
3. Retest the exact full candidate and baseline **only in fresh local loopback emulator processes**, with synthetic accounts. From `tests/admission`, install dependencies and set the following environment variables only to reviewed local files:
   ```sh
   export BASELINE_STAGING_RULES_FILE=/private/baseline.rules
   export FULL_STAGING_RULES_FILE=/private/update46-candidate.rules
   export EXPECTED_STAGING_BASELINE_SHA256=762ebd7c57e1e6f549ec39af6fbca47e21b722ba679602f1db4a669313bd438d
   npx firebase emulators:exec --only firestore --project demo-vip-admission 'node full-rules-regression.mjs --baseline --release46'
   npx firebase emulators:exec --only firestore --project demo-vip-admission 'node full-rules-regression.mjs --candidate --release46'
   npx firebase emulators:exec --only firestore --project demo-vip-admission 'node release46-journey.test.mjs'
   ```
   Each must pass. Review existing private-room confidentiality, official chat, reels, calls, games, admission, and every overlapping allow match. The older regression mode remains available for its original 35–36-only candidate, but is not valid for this release.
4. Only with separate authorization and an isolated test project/session, install the reviewed candidate there and test with synthetic accounts on mobile and desktop. Confirm project identity before any operation (never production). Verify signup/email, free audience profile and opt-out, directory, follow/unfollow, profile and post likes, post/comment cooldown, own deletion, reports, moderation decision log, admin revocation, pending applicant promotion, role separation, rooms, old official features, RTL/keyboard layout, responsiveness and real device performance. Verify synthetic test accounts and data cleanup; record candidate SHA, build source SHA, device/environment, pass/fail evidence and known limitations. No actual test credentials or private rule copies in Git.

## Release gates after staging passes
- [ ] Freshly verified full rules, local regression, isolated live staging and mobile results, no unresolved release-blocking issue.
- [ ] Explicit user authorization to publish and separate confirmation of target/project, approved final source tree and rollback plan.
- [ ] Review current main, branch protection, deployment triggers and existing production rules/backup in an authorized session. The staging export is not a production baseline; never deploy the staged candidate blindly to production. Compose/review the production rule change against its exact current authorized baseline and rehearse first.
- [ ] Preserve drafts; plan a single final integration/release, not a series of automatic intermediate main deployments. Coordinate backward-compatible rule installation and app deployment with a reviewed rollback procedure; capture current app and rule versions before any change.
- [ ] After authorized release, confirm both app and rule versions, check limited synthetic smoke cases, and revert through the reviewed rollback plan if necessary.

Known limitations from previous drafts: admin history covers decisions through its workflow (not all direct historical deletions), '50+' and '5000+' are caps, directory search is loaded-page-only, historical social content may remain, and no recursive cleanup or new global admin-role grant was introduced. Unmeasured performance claims remain unverified. Existing legacy chat/private/broadcast admin screens stay separate.
