import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_admission_policy.dart';
import '../lib/vip_professions.dart';
void main(){
  test('requires private review consent and a valid professional category',(){
    bool check({String name='عضو',String email='a@example.test',String job='موسيقيون',String region='لبنان',String bio='',bool consent=true})=>
      VipAdmissionPolicy.valid(name:name,email:email,profession:job,region:region,bio:bio,consent:consent);
    for(final p in vipProfessions)expect(check(job:p),true);
    expect(check(name:' '),false);
    expect(check(email:''),false);
    expect(check(region:''),false);
    expect(check(job:'unknown'),false);
    expect(check(bio:List.filled(501,'x').join()),false);
    expect(check(consent:false),false);
  });
  test('only non-admitted new applicants or rejected applicants after cooldown',(){
    final t=DateTime.utc(2026,12,31);
    bool may(String? status,{bool admitted=false,DateTime? reviewedAt})=>VipAdmissionPolicy.mayApply(admitted:admitted,status:status,reviewedAt:reviewedAt,now:t);
    expect(may(null),true);
    expect(may(null,admitted:true),false);
    expect(may('pending'),false);
    expect(may('approved'),false);
    expect(may('rejected',reviewedAt:t.subtract(const Duration(days:6))),false);
    expect(may('rejected',reviewedAt:t.subtract(const Duration(days:7))),true);
    expect(may('rejected'),false);
  });
}
