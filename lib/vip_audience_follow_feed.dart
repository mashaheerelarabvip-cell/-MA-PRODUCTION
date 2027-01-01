import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Local rendering predicate, never a substitute for database authorization.
bool vipAudienceFollowedPostVisible({
  required String viewer,
  required String author,
  required bool correctAccount,
  required bool edgeConfirmed,
  required bool edgeExists,
  required bool profileConfirmed,
  required bool profileActive,
  required String? name,
}) => viewer.isNotEmpty && author.isNotEmpty && viewer != author &&
    correctAccount && edgeConfirmed && edgeExists && profileConfirmed &&
    profileActive && name != null && name.trim().isNotEmpty;

typedef _Data = Map<String, dynamic>;
typedef _Doc = DocumentSnapshot<_Data>;

bool _confirmed(SnapshotMetadata metadata) =>
    !metadata.isFromCache && !metadata.hasPendingWrites;

/// A read-only filter for an already authorized, bounded audience feed.
/// Stable per-post listeners check the viewer's existing following edge and
/// resolve an active ordinary audience profile. Cached/missing/error results
/// must not render the filtered post or profile name.
class VipAudienceFollowedPostGate extends StatefulWidget {
  final String viewer;
  final String author;
  final Widget Function(BuildContext, String) builder;
  const VipAudienceFollowedPostGate({
    super.key,
    required this.viewer,
    required this.author,
    required this.builder,
  });

  @override State<VipAudienceFollowedPostGate> createState() =>
      _VipAudienceFollowedPostGateState();
}

class _VipAudienceFollowedPostGateState extends State<VipAudienceFollowedPostGate> {
  late final _edge = FirebaseFirestore.instance
      .collection('vipAudienceSocialV1').doc(widget.viewer)
      .collection('following').doc(widget.author)
      .snapshots(includeMetadataChanges: true);

  late final _profile = FirebaseFirestore.instance
      .collection('vipAudienceMembersV1').doc(widget.author)
      .snapshots(includeMetadataChanges: true);

  bool get _correctAccount {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid == widget.viewer && user?.emailVerified == true;
  }

  @override Widget build(BuildContext context) {
    if (!_correctAccount || widget.viewer == widget.author ||
        widget.viewer.isEmpty || widget.author.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<_Doc>(
      stream: _edge,
      builder: (context, edge) {
        if (edge.hasError || !edge.hasData ||
            !_confirmed(edge.data!.metadata) || !edge.data!.exists) {
          return const SizedBox.shrink();
        }
        return StreamBuilder<_Doc>(
          stream: _profile,
          builder: (context, profile) {
            final data = profile.data?.data();
            final rawName = data?['displayName'];
            final name = rawName is String ? rawName : null;
            final visible = vipAudienceFollowedPostVisible(
              viewer: widget.viewer, author: widget.author,
              correctAccount: _correctAccount,
              edgeConfirmed: !edge.hasError && _confirmed(edge.data!.metadata),
              edgeExists: edge.data!.exists,
              profileConfirmed: !profile.hasError && profile.hasData &&
                  _confirmed(profile.data!.metadata),
              profileActive: data?['active'] == true,
              name: name,
            );
            return visible ? widget.builder(context, name!) : const SizedBox.shrink();
          },
        );
      },
    );
  }
}
