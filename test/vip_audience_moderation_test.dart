import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_moderation.dart';

void main() {
  final post = List.filled(20,'P').join();
  final comment = List.filled(20,'C').join();
  test('only the expected audience target is parsed', () {
    final p = VipAudienceReportTarget.parse('post','${post}_viewer',{'postId':post,'reporterUid':'viewer'});
    expect(p?.postId,post);
    expect(p?.commentId,'');
    expect(p?.collection,'vipAudienceReportsV1');
    final c=VipAudienceReportTarget.parse('comment','${post}_${comment}_viewer',{'postId':post,'commentId':comment,'reporterUid':'viewer'});
    expect(c?.commentId,comment);
    expect(c?.collection,'vipAudienceCommentReportsV1');
    expect(c?.matches(p!),isFalse);
  });
  test('reject malformed, mismatched and arbitrary paths', () {
    expect(VipAudienceReportTarget.parse('other','${post}_viewer',{'postId':post,'reporterUid':'viewer'}),isNull);
    expect(VipAudienceReportTarget.parse('post','wrong',{'postId':post,'reporterUid':'viewer'}),isNull);
    expect(VipAudienceReportTarget.parse('post','../admin_viewer',{'postId':'../admin','reporterUid':'viewer'}),isNull);
    expect(VipAudienceReportTarget.parse('comment','${post}_${comment}_viewer',{'postId':post,'commentId':'bad','reporterUid':'viewer'}),isNull);
    expect(VipAudienceReportTarget.parse('post','${post}_a/b',{'postId':post,'reporterUid':'a/b'}),isNull);
    expect(VipAudienceReportTarget.parse('post','${post}_viewer',null),isNull);
  });
}
