# VIP Reels — private video pilot on Supabase Free

This is a **disabled-by-default** pilot. Existing Firebase photos, member accounts, likes, comments, moderation and live calls stay unchanged. Do not enable Firebase Storage, upgrade Firebase billing, publish a public bucket, or enable a Supabase paid plan. Supabase Free's limits and availability can change. This is not unlimited hosting.

## Scope and safeguards

- MP4 video with its own audio (H.264/AAC recommended), up to 6 MiB per file. No transcoding, music catalog, or alternate protected audio. The file's browser/phone playback support must be checked. MOV/QuickTime is not accepted. The MP4 header check is not a full codec or malware scan; moderation must review every video.
- A single private bucket (not public or signed sharing URLs). The gateway uses the existing Firebase project and the caller's Firebase ID token to verify a verified, admitted, non-banned member on every request. Only non-muted owners may upload to an uploading post. Only owner/admin may see a pending video; members can see approved posts. The client never receives a Supabase service key.
- Initial conservative quotas: 400 MiB reserved storage, 120 upload attempts/month, three attempts/member/day, 2 GiB attempted video downloads/month, 20/day/member. Monthly budget is charged even for failed transfers to avoid counting too little; this is **not a provider-wide spending cap**. Inspect Supabase usage and Firestore reads; the free plan's actual allowance is shared with any other project/services in the organization. Use a separate dedicated Free project for this pilot.
- Uncertain uploads retain quota reservations to avoid an upload/delete race. Inspect old reserved or deleting rows and actual objects manually before reclaiming capacity. Never release a reservation until the provider operation is known complete and the object definitely removed. No automatic public lifecycle policy.
- No public endpoint for storage objects, and no Firebase administrative service-account key. Firebase Rules already published in V2.2.12 control metadata. No edits needed for this branch's photo pilot.
- Existing video storage template for Firebase remains unused. Do not adopt or activate it with this Supabase setup.

## Owner commissioning checklist (must be completed before enabling)

1. Create or choose a dedicated Supabase project in a **Free** organization. Confirm the plan is Free and do not enable billing/upgrades. If another project shares the allowance, choose explicit lower quotas or stop.
2. Apply `supabase/migrations/202612250001_private_vip_reels_video.sql` using a trusted migration environment. Verify bucket `vip-reels-video` is private and all direct anon/authenticated reads and writes are denied. Verify quota RPCs can only be executed by the service role.
3. Configure Edge Function environment:
   - `FIREBASE_PROJECT_ID=ma-production-vip`
   - `FIREBASE_WEB_API_KEY`: Firebase web API key from the existing project (not a Firebase Admin credential). Ensure any Google API key restrictions permit the required Identity Toolkit endpoint, without weakening unrelated restrictions.
   - `VIP_REELS_ALLOWED_ORIGINS=https://mashaheerelarabvip-cell.github.io` (add only verified backup origin(s) if deployed).
   - `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` available only to the hosted function. Never paste a service role key into GitHub, Flutter, URLs, or chat.
   - Leave `VIP_REELS_VIDEO_ENABLED` false initially.
4. Deploy the Edge Function `vip-reels-video` with both source files and `verify_jwt=false` because callers use Firebase ID tokens; the function itself performs mandatory token and membership verification. Do not deploy it without the authorization logic; no other functions have JWT verification changed.
5. Run the real database migration tests in a non-production project, test the function with the exact Firebase project and account scopes, confirm an authenticated unverified / nonmember / banned / muted / owner / moderator / viewer matrix, verify direct Storage access denial, concurrency and quotas, and use a real own-rights MP4 with sound on iPhone and Android. Validate cleanup and corrupt/oversize media. Enable the function only for this restricted pilot after the above succeeds.
6. Only after commissioning, set GitHub repository **variables** (not secrets) `VIP_REELS_VIDEO_ENDPOINT=https://<project-ref>.supabase.co/functions/v1/vip-reels-video`, `VIP_REELS_VIDEO_PUBLIC_KEY=sb_publishable_...`, and lastly `VIP_REELS_VIDEO_ENABLED=true`. The Flutter client validates the URL shape and publishable-key prefix. Never enter a service role or secret key. Normal GitHub Pages build then publishes the approved client. Roll back by setting the flag false and redeploying; also disable the function.
7. Monitor storage, monthly egress and Firebase usage. An inactive Free project can pause. Stop publishing and disable the gateway if quotas or costs are uncertain.

## Tests

`node --test tests/supabase-video/gateway.test.mjs` tests the mocked authorization gateway, limits, origin constraints, deletion ordering and Firebase role lookups. It does not contact Supabase, Firebase or real Storage. Run real SQL, API, storage, codec/device and Flutter web build tests before any activation.

## GitHub commissioning
The owner ran the baseline migration in SQL Editor and linked a dedicated Free project. Automatic migration application is disabled in config to avoid applying the baseline twice; verify the existing schema and migration history before enabling it. The backend-only deployment leaves the runtime video flag unset and the website unchanged. Frontend activation remains a separate reviewed release.

## Commissioning status
Supabase project `musjzqdgsoiwvfixeekx` was verified as Free; the private bucket and RPC grants were inspected, and `vip-reels-video` was deployed and its Firebase connection settings saved with the runtime flag **false**. This PR adds a disposable PostgreSQL CI test, not a live-database test. The main Pages build can use the project's public endpoint and **publishable** key defaults; no privileged credentials are included. On owner approval, the client flag defaults to true for the **administrator-only pilot**; the server flag remains false until the reviewed admin-only gateway is deployed. Setting the repository variable to false disables the client again. Backup-origin video is disabled until its origin is separately verified. Real authenticated Firebase account matrix, live storage upload/download and iPhone/Android playback are still required before general release.

### Administrator-only phone pilot (owner approved)
- The deployed entrypoint explicitly enforces `adminOnly:true`. A verified, admitted, non-banned admin is required for every video request, regardless of post status; muted admins cannot upload. The client hides video cards and upload selection from ordinary members, and disables approving video posts so test uploads stay pending. Photos remain unchanged.
- To test: enable runtime only after the reviewed restricted gateway is deployed and CI passes; publish the admin-only client, upload a single own-rights MP4 under 6 MiB as an admin, play it from My Posts or Review, observe it remains pending, verify an ordinary member has no video upload or playback, then delete the test if desired. Monitor quota and logs. Keep public/member publishing off until real device and account checks pass and owner approves a separate release. If any issue, set runtime flag false immediately.
