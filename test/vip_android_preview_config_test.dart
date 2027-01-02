import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_android_preview_config.dart';

VipAndroidPreviewConfig config({
  bool enable = true,
  String project = VipAndroidPreviewConfig.stagingProject,
  String app = '1:123:android:abc123',
  String key = 'synthetic',
  String sender = '123',
  String bucket = 'ma-vip-update-34-test.appspot.com',
  String packageName = VipAndroidPreviewConfig.applicationId,
}) => VipAndroidPreviewConfig(
  enableStaging: enable,
  projectId: project,
  appId: app,
  apiKey: key,
  senderId: sender,
  storageBucket: bucket,
  packageName: packageName,
);

void main() {
  test('default APK does not initialize Firebase', () {
    expect(VipAndroidPreviewConfig.environment.canInitialize, isFalse);
  });
  test('only an explicit isolated Android registration is accepted', () {
    expect(config().canInitialize, isTrue);
    expect(config(bucket: 'ma-vip-update-34-test.firebasestorage.app').canInitialize, isTrue);
    expect(config(enable: false).canInitialize, isFalse);
    expect(config(project: 'production-project').canInitialize, isFalse);
    expect(config(app: '1:123:web:abc123').canInitialize, isFalse);
    expect(config(app: '1:123:ios:abc123').canInitialize, isFalse);
    expect(config(app: '1:999:android:abc123').canInitialize, isFalse);
    expect(config(app: '1:123:android:abc:def').canInitialize, isFalse);
    expect(config(sender: 'invalid').canInitialize, isFalse);
    expect(config(key: ' ').canInitialize, isFalse);
    expect(config(bucket: 'production-project.appspot.com').canInitialize, isFalse);
    expect(config(packageName: 'com.other.app').canInitialize, isFalse);
  });
}
