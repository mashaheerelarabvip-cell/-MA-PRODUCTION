/// The unsigned iOS preview deliberately cannot initialize live production.
/// A separately reviewed, isolated iOS Firebase registration is required.
class VipIosPreviewConfig {
  static const stagingProject='ma-vip-update-34-test';
  static const bundleId='com.mashaheerelarabvip.preview';
  final bool enableStaging;
  final String projectId,appId,apiKey,senderId,storageBucket,iosBundleId;
  const VipIosPreviewConfig({required this.enableStaging,required this.projectId,
    required this.appId,required this.apiKey,required this.senderId,
    required this.storageBucket,required this.iosBundleId});
  static const environment=VipIosPreviewConfig(
    enableStaging:bool.fromEnvironment('IOS_ENABLE_ISOLATED_STAGING'),
    projectId:String.fromEnvironment('IOS_FIREBASE_PROJECT_ID'),
    appId:String.fromEnvironment('IOS_FIREBASE_APP_ID'),
    apiKey:String.fromEnvironment('IOS_FIREBASE_API_KEY'),
    senderId:String.fromEnvironment('IOS_FIREBASE_SENDER_ID'),
    storageBucket:String.fromEnvironment('IOS_FIREBASE_STORAGE_BUCKET'),
    iosBundleId:String.fromEnvironment('IOS_FIREBASE_BUNDLE_ID'),
  );
  bool get canInitialize {
    if(!enableStaging||projectId!=stagingProject||iosBundleId!=bundleId)return false;
    if(!RegExp(r'^[0-9]+$').hasMatch(senderId)||
      !RegExp('^1:$senderId:ios:[A-Za-z0-9]+' r'$').hasMatch(appId)||
      apiKey.trim().isEmpty)return false;
    return storageBucket=='${stagingProject}.appspot.com'||
      storageBucket=='${stagingProject}.firebasestorage.app';
  }
}
