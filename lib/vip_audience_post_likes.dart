import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';

const vipAudiencePostLikeLimit = 5000;

String vipAudiencePostLikeCount(int? count) {
  if (count == null || count < 0) return '—';
  return count >= vipAudiencePostLikeLimit ? '${vipAudiencePostLikeLimit}+' : '$count';
}

/// At most one active count request per mounted control. Repeated manual taps
/// coalesce. An acknowledged write during a request queues one fresh count.
class VipAudienceCountRefresh {
  final Future<int?> Function() load;
  final VoidCallback onChanged;
  VipAudienceCountRefresh({required this.load,required this.onChanged});
  bool _loading=false,_afterWrite=false,_disposed=false;
  bool get loading=>_loading;
  int? value;
  void refresh({bool afterWrite=false}) {
    if(_disposed)return;
    if(_loading){if(afterWrite)_afterWrite=true;return;}
    _loading=true;value=null;
    onChanged();
    _run();
  }
  Future<void> _run() async {
    int? result;
    try{result=await load();}catch(_){result=null;}
    if(_disposed)return;
    if(_afterWrite){_afterWrite=false;await _run();return;}
    _loading=false;value=result;onChanged();
  }
  void dispose(){_disposed=true;value=null;}
}

/// A pair must be server-confirmed and agree before enabling a toggle.
bool vipAudiencePostLikeCanToggle({
  required bool correctAccount,
  required bool ownPost,
  required bool busy,
  required bool incomingConfirmed,
  required bool givenConfirmed,
  required bool incomingExists,
  required bool givenExists,
}) => correctAccount && !ownPost && !busy && incomingConfirmed &&
      givenConfirmed && incomingExists == givenExists;

typedef _Data = Map<String, dynamic>;
typedef _Doc = DocumentSnapshot<_Data>;
FirebaseFirestore get _db => FirebaseFirestore.instance;
bool _confirmed(SnapshotMetadata metadata) =>
    !metadata.isFromCache && !metadata.hasPendingWrites;
bool _sameViewer(String uid) {
  final user = FirebaseAuth.instance.currentUser;
  return user?.uid == uid && user?.emailVerified == true;
}

/// Mounted only for an already authorized audience post. The author profile
/// is checked before showing controls; database rules independently enforce
/// every write, including current actor and author eligibility.
class VipAudiencePostLikes extends StatefulWidget {
  final String viewer, author, postId;
  const VipAudiencePostLikes({super.key, required this.viewer,
    required this.author, required this.postId});
  @override State<VipAudiencePostLikes> createState() => _VipAudiencePostLikesState();
}
class _VipAudiencePostLikesState extends State<VipAudiencePostLikes> {
  late final _author = _db.collection('vipAudienceMembersV1').doc(widget.author)
      .snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) {
    if (!_sameViewer(widget.viewer) || widget.author.isEmpty || widget.postId.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<_Doc>(stream: _author, builder: (context, state) {
      if (state.hasError || !state.hasData || !_confirmed(state.data!.metadata) ||
          state.data!.data()?['active'] != true || !_sameViewer(widget.viewer)) {
        return const SizedBox.shrink();
      }
      return _PostLikesControl(
        key: ValueKey('${widget.viewer}:${widget.postId}'),
        viewer: widget.viewer, author: widget.author, postId: widget.postId);
    });
  }
}
class _PostLikesControl extends StatefulWidget {
  final String viewer, author, postId;
  const _PostLikesControl({super.key, required this.viewer,
    required this.author, required this.postId});
  @override State<_PostLikesControl> createState() => _PostLikesControlState();
}
class _PostLikesControlState extends State<_PostLikesControl> {
  bool busy = false;
  String error = '';
  bool get own => widget.viewer == widget.author;
  late final CollectionReference<_Data> _likes = _db
      .collection('vipAudiencePostsV1').doc(widget.postId).collection('likes');
  late final DocumentReference<_Data> _incoming = _likes.doc(widget.viewer);
  late final DocumentReference<_Data> _given = _db
      .collection('vipAudiencePostLikesV1').doc(widget.viewer)
      .collection('given').doc(widget.postId);
  late final _incomingStream = _incoming.snapshots(includeMetadataChanges: true);
  late final _givenStream = _given.snapshots(includeMetadataChanges: true);
  late final _counter=VipAudienceCountRefresh(load:_loadCount,onChanged:(){if(mounted)setState((){});});
  @override void initState(){super.initState();_counter.refresh();}
  @override void dispose(){_counter.dispose();super.dispose();}
  Future<int?> _loadCount() async {
    try {
      if (!_sameViewer(widget.viewer)) return null;
      final snapshot = await _likes.limit(vipAudiencePostLikeLimit).count().get();
      if (!_sameViewer(widget.viewer)) return null;
      return snapshot.count;
    } catch (_) { return null; }
  }
  void _refresh({bool afterWrite=false}) {
    if(mounted&&_sameViewer(widget.viewer))_counter.refresh(afterWrite:afterWrite);
  }

  Future<void> _toggle(bool enabled) async {
    if (busy || own || !_sameViewer(widget.viewer)) return;
    setState(() { busy = true; error = ''; });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != widget.viewer || !user.emailVerified) {
        throw StateError('account changed');
      }
      await user.getIdToken(true);
      await _db.runTransaction<void>((t) async {
        final incoming = await t.get(_incoming), given = await t.get(_given);
        if (!_sameViewer(widget.viewer)) throw StateError('account changed');
        if (incoming.exists != given.exists) throw StateError('inconsistent reaction');
        if (incoming.exists == enabled) return;
        if (enabled) {
          t.set(_incoming, {'createdAt': FieldValue.serverTimestamp()});
          t.set(_given, {'createdAt': FieldValue.serverTimestamp()});
        } else {
          t.delete(_incoming);
          t.delete(_given);
        }
      });
      _refresh(afterWrite:true);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذّر تأكيد الإعجاب. تحقّق من الاتصال والصلاحية.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Widget _button() {
    if (own) return const Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.favorite_border, size: 18), SizedBox(width: 4), Text('إعجابات منشورك')]);
    return StreamBuilder<_Doc>(stream: _incomingStream, builder: (context, incoming) =>
      StreamBuilder<_Doc>(stream: _givenStream, builder: (context, given) {
        final inConfirmed = !incoming.hasError && incoming.hasData && _confirmed(incoming.data!.metadata);
        final outConfirmed = !given.hasError && given.hasData && _confirmed(given.data!.metadata);
        final inExists = inConfirmed && incoming.data!.exists;
        final outExists = outConfirmed && given.data!.exists;
        final canToggle = vipAudiencePostLikeCanToggle(
          correctAccount: _sameViewer(widget.viewer), ownPost: own, busy: busy,
          incomingConfirmed: inConfirmed, givenConfirmed: outConfirmed,
          incomingExists: inExists, givenExists: outExists);
        final liked = inExists && outExists;
        return OutlinedButton.icon(
          onPressed: canToggle ? () => _toggle(!liked) : null,
          icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? VipAuroraLuxury.red : null),
          label: Text(liked ? 'إلغاء الإعجاب' : 'إعجاب'),
        );
      }));
  }

  @override Widget build(BuildContext context) {
    if (!_sameViewer(widget.viewer)) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _button(),
          Text(_counter.loading?'…':vipAudiencePostLikeCount(_counter.value),
            style:const TextStyle(fontWeight:FontWeight.bold,color:VipAuroraLuxury.gold)),
          IconButton(onPressed:busy||_counter.loading?null:()=>_refresh(),
            tooltip: 'تحديث عدد الإعجابات', icon: const Icon(Icons.refresh, size: 18)),
          if (busy) const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
      if (error.isNotEmpty) Text(error, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
