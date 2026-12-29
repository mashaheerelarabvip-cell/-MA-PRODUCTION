# VIP PK & Games – pilot
- One shared stage and two voluntarily seated players, for verified admitted members, created/started/cancelled by a non-muted administrator.
- Audience vote: 120 seconds, one private immutable ballot per non-player, atomic score increment; 500 vote cap.
- XO: 180 seconds, alternating turns, locked occupied cells, finish on win or tie.
- Rock paper scissors: 60 seconds, sealed immutable choices revealed only after both players choose.
- The existing one-host/one-viewer WebRTC live pilot is not modified or expanded. No prizes, payments, wagering, camera access, gifts, or persistent wallet.
- Use the existing production Firestore console: open current published Rules, save a backup; insert ONLY the content of `firebase/vip_pk.rules.txt` inside the existing database document match before its closing brace. Do not replace chat, private messages, live or Reels rules. Make sure no broader allowed wildcard grants access to the new collections. Publish only after review/testing.
- The GitHub workflow uses a disposable Firestore emulator to exercise membership, role checks, private ballots, atomic scoring, turn rules, concealed choices and expiry. It does not deploy production Firestore rules.
- If rules are not enabled, the app reports that PK is unavailable; no simulated scores.
