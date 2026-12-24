# VIP Reels V2.2.12 – closed pilot, no payment enabled

- Photos: store a compressed JPEG in Firestore (max 220,000 Base64 characters; author confirms rights). No Firebase Storage billing required for photos, but Firestore operation quotas still apply. The pilot displays up to 20 posts per feed/review/my-posts query, sorted locally by creation time. Not a globally chronological production feed yet.
- Each photo starts pending, only owner and verified member-admin see it. Approval publishes to verified authorized members. Caption edits return to moderation. Deleting hides the post and clears caption/photo; associated likes/comments remain inaccessible.
- Likes, comments, private follow relationships, post reports and review controls are backed by Firestore. Comments from authorized non-muted members are visible immediately; admin/authors can remove comments.
- MP4 selection and local preview have a 15 MiB size cap. Video upload is OFF in all existing build workflows (compile-time default false); no billing is activated. Do not change this until an owner approves storage commissioning, cross-service access, and cost safeguards. No music catalog/tracks are added; member-supplied audio requires rights.
- The live pilot now displays the actual locally connected viewer count (0 or 1); unchanged one-host/one-viewer limit.

## Activate photo publishing (required)
1. Back up the full existing production Firestore security rules. In Firebase Console → Firestore Database → Rules, merge ONLY the functions and match blocks from `firebase/vip_reels.rules.txt` inside existing `match /databases/{database}/documents { ... }`. Do not replace the existing rules; never use a broad public allow. Audit broader wildcard allows, because matching rules are ORed.
2. Confirm `chatAccess`, `chatSanctions`, `chatAdmins`, and `chatProfiles` use the existing schema. A moderator must be a verified, authorized member with an enabled chatAdmins doc.
3. Publish rules and test using a verified member and admin on separate phones. Confirm unapproved photos are hidden, admin can approve, another member can see/like/comment, and unauthorized users cannot read. No Storage changes needed for the photo pilot.
4. Watch Firestore usage quotas. No billing changes made. Escalation to a high-volume feed needs server-side quotas, pagination/indexes, abuse prevention and moderation.

## Video — NOT active
Firebase Storage currently requires Blaze; do not activate without owner approval. The video upload/SDK playback path is prepared but intentionally disabled. Use the future restrictive Storage template `firebase/vip_reels.storage.rules.txt` only after implementing a trusted backend to maintain `vipReelStorageGrantsV1/{uid}` from the existing access/sanctions/admin roles, including immediate revocation. Storage cross-service rules are limited to two document reads; the consolidated grant and post record keep the checks within that limit. No client may edit the grant. Configure private bucket CORS for the authorized web origins, test authenticated downloads, content validation, malware/moderation, deletion/cleanup, limits and billing safeguards first. Then opt in with --dart-define=VIP_REELS_VIDEO_ENABLED=true in approved build commands. Never store public bearer download URLs. Authenticated SDK downloads are bounded in memory; browser blob URL is revoked, native temporary file is cleaned up.

## Tests
The isolated Firestore emulator tests do not access the production project. Run `cd tests/reels && npm install && npm test` or the GitHub Actions security workflow. This does not publish rules. The production Firebase configuration, video backend and browser device tests remain separate steps.

## Alternative free video pilot (not yet enabled)
See [VIP_REELS_SUPABASE_SETUP.md](VIP_REELS_SUPABASE_SETUP.md). This pilot uses private Supabase Storage and the existing Firebase membership/metadata rules. Firebase Storage billing remains off.
