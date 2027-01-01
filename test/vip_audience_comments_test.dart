import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_comments.dart';

void main(){
  test('trim and enforce the comment and report limits',(){
    expect(vipAudienceCommentText('  تعليق  '),'تعليق');
    expect(vipAudienceCommentText(' '),isNull);
    expect(vipAudienceCommentText(List.filled(300,'x').join()),isNotNull);
    expect(vipAudienceCommentText(List.filled(301,'x').join()),isNull);
    expect(vipAudienceCommentText(List.filled(201,'x').join(),limit:200),isNull);
  });
  test('own comment deletion only',(){
    expect(vipAudienceCommentCanDelete('owner','owner'),isTrue);
    expect(vipAudienceCommentCanDelete('owner','other'),isFalse);
    expect(vipAudienceCommentCanDelete(null,'owner'),isFalse);
    expect(vipAudienceCommentCanDelete('',''),isFalse);
  });
}
