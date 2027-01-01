# Update 34 staging SDK smoke test

**Deployment gate:** do not merge or publish Update 34 until the staging SDK run passes and the production rollback/review checklist is complete.

## Verified to date

- Existing Update 34 emulator suite: 51 assertions for professional rooms passed (17 allow and 34 deny).
- New independent SDK smoke test: 46 checks passed against the isolated Firestore emulator using the public admission and room rules. The script rejected an attempt to select the production project before initializing clients.
- All five app query shapes (approved admissions filtered by profession and state; pending, grants, and blocked array membership; latest 100 messages by timestamp) ran in the dedicated staging Firestore console without missing-index errors. The staging database contained no matching records. Console queries verify query execution, not end-user rules.
- **Not yet verified:** authenticated SDK access against the complete live staging rule set. This remains the release blocker.

## Run in an authorized private environment

The script requires Node.js 22+, existing Firebase client test dependencies, a trusted Firebase Admin SDK credential **restricted to the approved staging project**, and the staging project's web app configuration. Never export a private service-account key or upload credentials to this repository. Use an existing approved Google-managed credential/ADC setup; the Firebase Admin SDK documentation notes that ordinary gcloud end-user ADC needs additional configuration for Firebase Authentication.

1. Enable Email/Password sign-in **only in the dedicated staging project**, with authorization. Do not change production authentication.
2. Obtain the staging web API key from its app configuration; keep it local. No real email accounts are needed.
3. In this branch, install dependencies locally:
   ```sh
   cd tests/admission
   npm ci
   npm install --no-save --package-lock=false firebase-admin@13
   ```
4. In the same private terminal, set `FIREBASE_PROJECT_ID` and `CONFIRM_UPDATE34_STAGING` to the exact approved test project ID. Set `FIREBASE_WEB_API_KEY` using local environment configuration (do not paste it into chat, commit it, or print it). Run:
   ```sh
   node staging-smoke.mjs --live-staging
   ```
   The script refuses other project IDs, conflicting project environment variables and emulator settings in live mode. It creates uniquely named synthetic verified/unverified accounts, tests actual authenticated SDK reads, writes, denies, requests, reviews, moderation, and app query shapes, and removes only its prefixed synthetic fixtures/accounts. It never deploys rules or touches the production database. If cleanup fails, use the printed run prefix to locate the synthetic fixtures for authorized cleanup.
5. Record the final PASS count and successful cleanup. A failure of any expected denial, expected allow, auth configuration, index, or cleanup check blocks release.

For the offline test, run `node staging-smoke.mjs --emulator` with the local Firestore emulator already started, using project ID `demo-vip-admission` and `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080`. No cloud credentials required.

References: https://firebase.google.com/docs/admin/setup and https://firebase.google.com/docs/auth/web/password-auth.
