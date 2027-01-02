# MA Production — Android preview APK

This independent Android draft uses the same unmerged Update 46 candidate as the iOS preview (#47). It is not a release or deployment.

- CI generates the Android Flutter project and app icon from the existing logo.
- Provisional application ID: `com.mashaheerelarabvip.preview`.
- Provisional Android minimum: API 24 (Android 7), subject to native plugin and device verification.
- The debug-mode APK is signed with the generated disposable Android Debug key for private testing only. Do not distribute it as a production release. A later test APK with a different key may require uninstalling this preview before installation.
- The native entry point does not invoke the existing web application's production Firebase initializer. With no staging defines, the APK opens the Arabic hold screen without initializing Firebase.
- The gate accepts only an explicitly enabled isolated Android registration with the expected staging project, Android Firebase app ID, sender, provisional package, and storage bucket. Syntax checks do not establish that the actual registration is authorized or that all existing endpoints are isolated. Full environment review and verified private staging rules remain required before enabling the app.
- The prior release-mode build passed the WebRTC compile SDK correction, but the Android lint tool crashed inside image_picker_android. This build uses debug mode strictly for installation preview; release lint and production validation remain mandatory.
- The workflow verifies the package ID and APK's debug signature and retains the APK with hashes and build metadata. No production credentials, deployment, merge, or Play Store upload are included.
- Native camera/audio flows, permissions, editor behavior, authentication, all existing endpoints, and the release candidate's complete functionality still require isolated real-device tests. Browser-only functionality remains subject to native porting.

## Remaining gates

Confirm the final package name and desired supported Android versions; verify the native staging registration and exact approved staging rules baseline; review all backend endpoints and real-device behavior. Production signing and distribution require a separate authorized release process.
