/// Android preview uses only an explicitly enabled, separately verified
/// isolated Firebase registration, never the web application's live options.
class VipAndroidPreviewConfig {
  static const stagingProject = 'ma-vip-update-34-test';
  static const applicationId = 'com.mashaheerelarabvip.preview';

  final bool enableStaging;
  final String projectId, appId, apiKey, senderId, storageBucket, packageName;
  const VipAndroidPreviewConfig({
    required this.enableStaging,
    required this.projectId,
    required this.appId,
    required this.apiKey,
    required this.senderId,
    required this.storageBucket,
    required this.packageName,
  });

  static const environment = VipAndroidPreviewConfig(
    enableStaging: bool.fromEnvironment('ANDROID_ENABLE_ISOLATED_STAGING'),
    projectId: String.fromEnvironment('ANDROID_FIREBASE_PROJECT_ID'),
    appId: String.fromEnvironment('ANDROID_FIREBASE_APP_ID'),
    apiKey: String.fromEnvironment('ANDROID_FIREBASE_API_KEY'),
    senderId: String.fromEnvironment('ANDROID_FIREBASE_SENDER_ID'),
    storageBucket: String.fromEnvironment('ANDROID_FIREBASE_STORAGE_BUCKET'),
    packageName: String.fromEnvironment('ANDROID_FIREBASE_PACKAGE_NAME'),
  );

  bool get canInitialize {
    if (!enableStaging ||
        projectId != stagingProject ||
        packageName != applicationId ||
        apiKey.trim().isEmpty ||
        !RegExp(r'^[0-9]+$').hasMatch(senderId)) {
      return false;
    }
    final parts = appId.split(':');
    if (parts.length != 4 ||
        parts[0] != '1' ||
        parts[1] != senderId ||
        parts[2] != 'android' ||
        !RegExp(r'^[A-Za-z0-9]+$').hasMatch(parts[3])) {
      return false;
    }
    return storageBucket == '${stagingProject}.appspot.com' ||
        storageBucket == '${stagingProject}.firebasestorage.app';
  }
}
