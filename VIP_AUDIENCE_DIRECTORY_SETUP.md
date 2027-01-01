# Update 38 draft — audience directory and display-name editing

The existing audience member directory adds a local search field that matches loaded, individually server-confirmed display names (Arabic alef/diacritic and Latin case tolerance). The UID-only stub, server page size 30, and existing role gate are retained. Search never writes a name index, does not expose raw UIDs or cached/unavailable names, and does not search the entire database; participants may load additional pages. The actual display-name spelling remains unchanged.

An active ordinary participant can edit only their own display name in the existing profile. A validated, trimmed 1–80-character name is saved through a single Firestore transaction, retaining the active flag and original creation timestamp and updating the name-free directory timestamp. The existing rules reject edits by other accounts, unverified, sanctioned, official and promoted accounts. No new rules, collections, custom roles, indexes, migrations, or credentials are added.

Validation: offline emulator exact paged queries and atomic rename, Flutter search/validation unit tests, and a web build. Live staged access, mobile UX and previous complete-rule release gates remain pending. This draft is stacked on Update 37; do not merge or publish until separately authorized.
