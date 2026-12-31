import 'vip_professions.dart';

class VipAdmissionPolicy {
  static const reapplyAfter=Duration(days:7);
  static bool valid({required String name,required String email,required String profession,
    required String region,required String bio,required bool consent}){
    return consent&&name.trim().isNotEmpty&&name.length<=80
      &&email.isNotEmpty&&email.length<=254&&vipProfessions.contains(profession)
      &&region.trim().isNotEmpty&&region.length<=80&&bio.length<=500;
  }
  static bool mayApply({required bool admitted,required String? status,DateTime? reviewedAt,required DateTime now}){
    if(admitted)return false;
    if(status==null)return true;
    return status=='rejected'&&reviewedAt!=null&&!now.isBefore(reviewedAt.add(reapplyAfter));
  }
  static String label(String? status)=>switch(status){
    'pending'=>'بانتظار موافقة الإدارة',
    'approved'=>'تمت الموافقة على الطلب',
    'rejected'=>'لم تتم الموافقة على الطلب',
    _=>'لم ترسل طلب انتساب بعد',
  };
}
