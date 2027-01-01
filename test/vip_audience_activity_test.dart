import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_activity.dart';

void main() {
  final earlier = DateTime.utc(2027, 1, 1, 10);
  final later = DateTime.utc(2027, 1, 1, 11);
  test('merges likes and follows by newest first, preserving both kinds', () {
    final events = [
      VipAudienceActivityEvent('a', VipAudienceActivityKind.follow, earlier),
      VipAudienceActivityEvent('a', VipAudienceActivityKind.like, later),
    ];
    expect(vipAudienceActivityEvents(events).map((e) => e.key),
        ['like:a', 'follow:a']);
    expect(vipAudienceActivityEvents(events, kind: VipAudienceActivityKind.follow)
        .map((e) => e.key), ['follow:a']);
    expect(vipAudienceActivityEvents(events, kind: VipAudienceActivityKind.like)
        .map((e) => e.key), ['like:a']);
  });
  test('deduplicates a repeated edge, skips malformed empty ids, stable ties', () {
    final events = [
      VipAudienceActivityEvent('a', VipAudienceActivityKind.follow, earlier),
      VipAudienceActivityEvent('a', VipAudienceActivityKind.follow, later),
      VipAudienceActivityEvent('b', VipAudienceActivityKind.follow, later),
      VipAudienceActivityEvent('', VipAudienceActivityKind.like, later),
    ];
    final result = vipAudienceActivityEvents(events);
    expect(result.map((e) => e.key), ['follow:a', 'follow:b']);
    expect(result.first.createdAt, later);
  });
  test('empty data produces an empty list', () {
    expect(vipAudienceActivityEvents([]), isEmpty);
  });
}
