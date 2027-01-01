import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_my_posts.dart';

void main(){
  final earlier=DateTime.utc(2027,1,1,10);
  final later=DateTime.utc(2027,1,1,11);
  test('loaded pages sort newest first with stable tie breaking',(){
    final posts=[
      VipAudienceOwnPost('z','older',earlier),
      VipAudienceOwnPost('b','same time',later),
      VipAudienceOwnPost('a','same time',later),
    ];
    expect(vipAudienceSortOwnPosts(posts).map((p)=>p.id),['a','b','z']);
  });
  test('deduplicate loaded ids and reflect removal',(){
    final posts=[
      VipAudienceOwnPost('a','old payload',earlier),
      VipAudienceOwnPost('a','new payload',later),
      VipAudienceOwnPost('b','other',earlier),
    ];
    final sorted=vipAudienceSortOwnPosts(posts);
    expect(sorted.length,2);
    expect(sorted.first.text,'new payload');
    expect(vipAudienceSortOwnPosts(sorted.where((p)=>p.id!='a')).map((p)=>p.id),['b']);
    expect(vipAudienceSortOwnPosts([]),isEmpty);
  });
}
