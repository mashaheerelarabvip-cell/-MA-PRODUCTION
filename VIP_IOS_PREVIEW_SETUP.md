# MA Production — iPhone preview

This separate draft is based on the unmerged Update 46 release candidate.
It adds a macOS CI job that generates a Flutter iOS project, prepares the existing logo, checks the isolated configuration gate and compiles a device build without code signing. The job archives the app in an unsigned IPA container for build review only.

- Provisional bundle identifier: `com.mashaheerelarabvip.preview` (not an Apple registration).
- Provisional minimum supported version: iOS 15.0, subject to native dependency and device verification.
- The IPA is **not installable as delivered**. No Apple signing, provisioning, App Store Connect upload, TestFlight release, production deployment, or merge is performed.
- The dedicated `lib/main_ios.dart` entry point does not invoke the web app's production Firebase initializer. With the default build, Firebase is not initialized and the app shows an Arabic hold screen.
- The gate only accepts explicitly enabled staging configuration with the expected test project, native iOS app ID, matching sender ID, provisional bundle ID, nonempty API key, and expected staging storage bucket. Syntax checks are not proof that a supplied registration belongs to the real test project. A separately verified registration and environment review remain mandatory.
- Do not use the production web app's Firebase options or live data. The existing release-46 staging/rule review gates still apply. Before enabling any application functionality, verify **all** backend and media endpoints and credentials, storage rules, authentication methods, and isolation.
- The web-specific video converter and browser OAuth popup flows still require device-specific implementation and validation as applicable. Full native feature parity, iOS permission behavior, notifications, background audio, and other hardware interactions are not established by compilation.

## Verification and next steps

The pull-request workflow uses the native entry point, no staging defines, no secrets, and no signing. Its output is a build-only review artifact with checksums, not a distribution package.

Before a testable release:
1. Confirm the desired permanent iOS bundle ID, Apple developer/team ownership and native app registration.
2. Verify isolated Firebase configuration and the release-46 rules baseline; review native application endpoints and supported authentication.
3. Verify the device build, privacy usage descriptions, native plugins and feature behavior on real iPhones.
4. Use authorized Apple distribution signing/provisioning and TestFlight (or an appropriate authorized test distribution method) after approval.

Never add signing credentials or private keys to the repository.

## macOS runner retry
The initial macos-latest job was cancelled before any steps ran and had no build logs. Retry uses the explicit macos-15 runner; availability and successful native compilation are still unverified.
