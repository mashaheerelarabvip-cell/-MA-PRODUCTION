import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_follow_feed.dart';

bool visible({String viewer='viewer',String author='author',bool correctAccount=true,
  bool edgeConfirmed=true,bool edgeExists=true,bool profileConfirmed=true,
  bool profileActive=true,String? name='عضو'}) => vipAudienceFollowedPostVisible(
    viewer:viewer,author:author,correctAccount:correctAccount,
    edgeConfirmed:edgeConfirmed,edgeExists:edgeExists,
    profileConfirmed:profileConfirmed,profileActive:profileActive,name:name);

void main(){
  test('only a confirmed active followed audience author appears',(){
    expect(visible(),isTrue);
    expect(visible(edgeExists:false),isFalse);
    expect(visible(edgeConfirmed:false),isFalse);
    expect(visible(profileConfirmed:false),isFalse);
    expect(visible(profileActive:false),isFalse);
    expect(visible(correctAccount:false),isFalse);
    expect(visible(name:null),isFalse);
    expect(visible(name:'  '),isFalse);
  });
  test('hide self and invalid endpoint identifiers',(){
    expect(visible(author:'viewer'),isFalse);
    expect(visible(viewer:''),isFalse);
    expect(visible(author:''),isFalse);
  });
}
