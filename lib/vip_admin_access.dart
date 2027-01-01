import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// This is an additional UI gate, never a grant of Firestore permissions.
bool vipAdminIdentityMatches({required String expectedUid, required String? uid,
  required bool emailVerified, required String? email}) =>
    expectedUid.isNotEmpty && uid == expectedUid && emailVerified && (email?.isNotEmpty ?? false);

bool vipAdminServerRoleAllowed({required bool confirmed, required bool accessEnabled,
  required bool adminEnabled, required bool sanctionExists}) =>
    confirmed && accessEnabled && adminEnabled && !sanctionExists;

typedef _Doc = DocumentSnapshot<Map<String, dynamic>>;
bool _confirmed(SnapshotMetadata metadata) => !metadata.isFromCache && !metadata.hasPendingWrites;

/// Bind the entry and every launched administrative route to the same account.
/// Cached or pending role snapshots cannot expose administrative UI.
class VipAdminAccessBoundary extends StatefulWidget {
  final String uid;
  final WidgetBuilder builder;
  final bool hideWhenUnavailable, standaloneRoute;
  const VipAdminAccessBoundary({super.key, required this.uid, required this.builder, this.hideWhenUnavailable=false,this.standaloneRoute=false});
  @override State<VipAdminAccessBoundary> createState() => _VipAdminAccessBoundaryState();
}
class _VipAdminAccessBoundaryState extends State<VipAdminAccessBoundary> {
  late final _auth = FirebaseAuth.instance.userChanges();
  Widget unavailable({bool pending=false}) => _unavailable(widget.hideWhenUnavailable,widget.standaloneRoute,pending);
  @override Widget build(BuildContext context) => StreamBuilder<User?>(stream:_auth,builder:(c,s) {
    if(s.hasError) return unavailable();
    if(s.connectionState==ConnectionState.waiting) return unavailable(pending:true);
    final u=s.data, current=FirebaseAuth.instance.currentUser;
    if(!vipAdminIdentityMatches(expectedUid:widget.uid,uid:u?.uid,emailVerified:u?.emailVerified==true,email:u?.email)
        || !vipAdminIdentityMatches(expectedUid:widget.uid,uid:current?.uid,emailVerified:current?.emailVerified==true,email:current?.email)) return unavailable();
    return _RoleGate(key:ValueKey(widget.uid),uid:widget.uid,hideWhenUnavailable:widget.hideWhenUnavailable,standaloneRoute:widget.standaloneRoute,builder:widget.builder);
  });
}
class _RoleGate extends StatefulWidget {
  final String uid;
  final bool hideWhenUnavailable, standaloneRoute;
  final WidgetBuilder builder;
  const _RoleGate({super.key,required this.uid,required this.hideWhenUnavailable,required this.standaloneRoute,required this.builder});
  @override State<_RoleGate> createState()=>_RoleGateState();
}
class _RoleGateState extends State<_RoleGate> {
  Stream<_Doc> watch(String collection)=>FirebaseFirestore.instance.collection(collection).doc(widget.uid).snapshots(includeMetadataChanges:true);
  late final _access=watch('chatAccess'),_admin=watch('chatAdmins'),_sanction=watch('chatSanctions');
  Widget unavailable({bool pending=false})=>_unavailable(widget.hideWhenUnavailable,widget.standaloneRoute,pending);
  Widget gate(Stream<_Doc> stream,Widget Function(_Doc) next)=>StreamBuilder<_Doc>(stream:stream,builder:(c,s){
    if(s.hasError)return unavailable();
    if(!s.hasData||!_confirmed(s.data!.metadata))return unavailable(pending:true);
    return next(s.data!);
  });
  @override Widget build(BuildContext context)=>gate(_access,(a){
    if(a.data()?['enabled']!=true)return unavailable();
    return gate(_admin,(m){
      if(m.data()?['enabled']!=true)return unavailable();
      return gate(_sanction,(s){
        if(!vipAdminServerRoleAllowed(confirmed:true,accessEnabled:a.data()?['enabled']==true,
          adminEnabled:m.data()?['enabled']==true,sanctionExists:s.exists))return unavailable();
        return widget.builder(context);
      });
    });
  });
}

Widget _unavailable(bool hide,bool standalone,bool pending) {
  if(hide)return const SizedBox.shrink();
  final body=Center(child:Padding(padding:const EdgeInsets.all(24),child:pending?const CircularProgressIndicator():
    const Text('لا تتوفر صلاحية الإدارة. تحقق من الحساب والاتصال.',textAlign:TextAlign.center)));
  return standalone?Scaffold(appBar:AppBar(title:const Text('مركز الإدارة')),body:body):body;
}
