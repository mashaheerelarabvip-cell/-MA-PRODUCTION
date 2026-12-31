# VIP PK & Games – V2 weekly league
- One shared stage and two voluntarily seated players, for verified admitted members, created/started/cancelled by a non-muted administrator.
- Audience vote: 120 seconds, one private immutable ballot per non-player, atomic score increment; 500 vote cap.
- XO: 180 seconds, alternating turns, locked occupied cells, finish on win or tie.
- Rock paper scissors: 60 seconds, sealed immutable choices revealed only after both players choose.
- The existing one-host/one-viewer WebRTC live pilot is not modified or expanded. No prizes, payments, wagering, camera access, gifts, or persistent wallet.
- Weekly league: UTC Monday–Sunday, 3 points for a win, 1 for a draw, 0 for loss. The current and previous week are available. Virtual medals only, shared ranks for equal points and wins. Up to 300 results per week are loaded per view; when exceeded, the visible list is explicitly partial and medals are not awarded.
- A non-muted administrator records each completed outcome from the protected stage. Results are immutable and must match the actual stage, including sealed RPS choices. Unfinished games and zero-vote rounds do not award points. A completed scoring round cannot be cancelled or replaced until recorded.
- Use the existing production Firestore console: open current published Rules, save a backup; REPLACE the entire existing VIP PK fragment (all pk functions and matches for vipPkArenaV1 and vipPkRoundsV1) with the content of `firebase/vip_pk.rules.txt`, inside the existing database document match. If PK V1 was never installed, insert the fragment once. Never append duplicate PK rules. Do not replace chat, private messages, live or Reels rules. Make sure no broader allowed wildcard grants access to the new collections. Publish only after review/testing.
- The GitHub workflow uses a disposable Firestore emulator to exercise membership, role checks, private ballots, atomic scoring, turn rules, concealed choices and expiry. It does not deploy production Firestore rules.
- If V2 rules are not enabled, the app reports that the league is unavailable; existing V1 PK can continue. No simulated scores. After installing V2, reload the app and test a full round with an administrator and two approved participants.

