# Update 37 draft — ordinary audience activity
Adds three tabs (posts, members, activity) inside the existing server-gated ordinary audience hub. Activity is a read-only view of up to 20 current incoming follower edges and 20 current received-like edges, ordered newest first, with filters for each kind. No fabricated unread badges, push notifications, new collections, counters or writes; removing an edge removes its activity item. Historical edges can persist after a member promotion, but the UI resolves names through the existing individually gated audience profile reads and hides unavailable/cached names and raw UIDs. The current rules already permit eligible ordinary participants to see each other's social lists; this feature does not create a new private server-side inbox ACL or weaken that model.

The activity tab is available only inside the Update 36 eligibility gate. Official members, sanctioned users, and reviewers outside the ordinary hub do not get an activity tab. The new UI uses the existing audience-only namespace and does not read professional social data or Reel follows. No Firebase rule changes, credentials, migrations, deployment or production access are required by this draft.

## Validation
- Run the offline Firestore activity-query tests using a local emulator (demo-vip-admission).
- Run the Flutter activity model tests and web build in CI. Test a narrow mobile layout and verify actual staging access, source/recipient role transitions and revoked profiles before release.
- Keep stacked on `update-36-free-audience`. The earlier full-staging verification and separately authorized production release gates are still pending. Do not merge/publish this update until those gates are satisfied.
