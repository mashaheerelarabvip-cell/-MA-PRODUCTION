import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/vip_ios_preview_config.dart';

VipIosPreviewConfig config({bool enable=true,String project=VipIosPreviewConfig.stagingProject,
  String app='1:123:ios:abc123',String key='synthetic',String sender='123',
  String bucket='ma-vip-update-34-test.appspot.com',String bundle=VipIosPreviewConfig.bundleId})=>
  VipIosPreviewConfig(enableStaging:enable,projectId:project,appId:app,apiKey:key,
    senderId:sender,storageBucket:bucket,iosBundleId:bundle);
void main(){
  test('only explicit isolated native registration is accepted',(){
    expect(config().canInitialize,isTrue);
    expect(config(bucket:'ma-vip-update-34-test.firebasestorage.app').canInitialize,isTrue);
    expect(config(enable:false).canInitialize,isFalse);
    expect(config(project:'ma-production-vip').canInitialize,isFalse);
    expect(config(app:'1:123:web:abc123').canInitialize,isFalse);
    expect(config(app:'1:999:ios:abc123').canInitialize,isFalse);
    expect(config(sender:'not-a-number').canInitialize,isFalse);
    expect(config(key:'').canInitialize,isFalse);
    expect(config(bucket:'ma-production-vip.firebasestorage.app').canInitialize,isFalse);
    expect(config(bundle:'com.other.app').canInitialize,isFalse);
    expect(VipIosPreviewConfig.environment.canInitialize,isFalse);
  });
}
