import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_post_likes.dart';

bool can({bool correct=true,bool own=false,bool busy=false,bool inConfirmed=true,
  bool outConfirmed=true,bool incoming=false,bool given=false}) =>
    vipAudiencePostLikeCanToggle(correctAccount:correct,ownPost:own,busy:busy,
      incomingConfirmed:inConfirmed,givenConfirmed:outConfirmed,
      incomingExists:incoming,givenExists:given);
void main(){
  test('bounded count is transparent and unavailable is not zero',(){
    expect(vipAudiencePostLikeCount(null),'—');
    expect(vipAudiencePostLikeCount(0),'0');
    expect(vipAudiencePostLikeCount(17),'17');
    expect(vipAudiencePostLikeCount(5000),'5000+');
  });
  test('only confirmed matching pairs can toggle',(){
    expect(can(),isTrue);
    expect(can(incoming:true,given:true),isTrue);
    expect(can(incoming:true,given:false),isFalse);
    expect(can(incoming:false,given:true),isFalse);
    expect(can(inConfirmed:false),isFalse);
    expect(can(outConfirmed:false),isFalse);
    expect(can(correct:false),isFalse);
    expect(can(own:true),isFalse);
    expect(can(busy:true),isFalse);
  });
}
