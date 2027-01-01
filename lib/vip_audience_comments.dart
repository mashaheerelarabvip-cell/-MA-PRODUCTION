import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';

String? vipAudienceCommentText(String input, {int limit = 300}) {
  final value = input.trim();
  return value.isEmpty || value.length > limit ? null : value;
}
bool vipAudienceCommentCanDelete(String? viewer, String? author) =>
    viewer != null && viewer.isNotEmpty && author != null && viewer == author;

typedef _Data = Map<String, dynamic>;
typedef _Doc = DocumentSnapshot<_Data>;
typedef _Query = QuerySnapshot<_Data>;
FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<_Data> get _posts => _db.collection('vipAudiencePostsV1');
CollectionReference<_Data> get _members => _db.collection('vipAudienceMembersV1');
bool _confirmed(SnapshotMetadata metadata) =>
    !metadata.isFromCache && !metadata.hasPendingWrites;
bool _sameViewer(String uid) {
  final u = FirebaseAuth.instance.currentUser;
  return u?.uid == uid && u?.emailVerified == true;
}
Widget _notice(String text) => Center(child: Padding(
  padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center)));

/// Independent route gate: only active ordinary audience accounts can open
/// the social UI, even when a reviewer has separate backend moderation access.
class VipAudienceCommentsPage extends StatefulWidget {
  final String viewer, postId;
  const VipAudienceCommentsPage({super.key, required this.viewer, required this.postId});
  @override State<VipAudienceCommentsPage> createState() => _VipAudienceCommentsPageState();
}
class _VipAudienceCommentsPageState extends State<VipAudienceCommentsPage> {
  late final _eligible = _db.collection('vipAudienceDirectoryV1').limit(1)
      .snapshots(includeMetadataChanges: true);
  late final _post = _posts.doc(widget.postId).snapshots(includeMetadataChanges: true);

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعليقات الجمهور')),
    body: StreamBuilder<User?>(stream: FirebaseAuth.instance.userChanges(), builder: (context, auth) {
      if (auth.data?.uid != widget.viewer || auth.data?.emailVerified != true) {
        return _notice('التعليقات مخصصة لحسابات الجمهور المؤكدة.');
      }
      return StreamBuilder<_Query>(stream: _eligible, builder: (context, eligible) {
        if (eligible.hasError) return _notice('لم تعد صلاحية مجتمع الجمهور متاحة.');
        if (!eligible.hasData || !_confirmed(eligible.data!.metadata)) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<_Doc>(stream: _post, builder: (context, post) {
          if (post.hasError) return _notice('تعذّر عرض المنشور.');
          if (!post.hasData || !_confirmed(post.data!.metadata)) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = post.data!.data();
          final author = data?['authorUid'], text = data?['text'];
          if (author is! String || text is! String) return _notice('المنشور لم يعد متاحًا.');
          return _CommentAuthorGate(
            key: ValueKey('${widget.viewer}:${widget.postId}:$author'),
            viewer: widget.viewer, author: author,
            child: _CommentsBody(key: ValueKey('${widget.viewer}:${widget.postId}'),
              viewer: widget.viewer, postId: widget.postId, postText: text),
          );
        });
      });
    }),
  );
}

class _CommentAuthorGate extends StatefulWidget {
  final String viewer, author;
  final Widget child;
  const _CommentAuthorGate({super.key, required this.viewer, required this.author, required this.child});
  @override State<_CommentAuthorGate> createState() => _CommentAuthorGateState();
}
class _CommentAuthorGateState extends State<_CommentAuthorGate> {
  late final _profile = _members.doc(widget.author).snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) => StreamBuilder<_Doc>(
    stream: _profile, builder: (context, state) {
      if (state.hasError || !_sameViewer(widget.viewer)) return _notice('صاحب المنشور غير متاح في مجتمع الجمهور.');
      if (!state.hasData || !_confirmed(state.data!.metadata)) {
        return const Center(child: CircularProgressIndicator());
      }
      return state.data!.data()?['active'] == true
          ? widget.child : _notice('صاحب المنشور غير متاح في مجتمع الجمهور.');
    });
}

class _CommentsBody extends StatefulWidget {
  final String viewer, postId, postText;
  const _CommentsBody({super.key, required this.viewer, required this.postId, required this.postText});
  @override State<_CommentsBody> createState() => _CommentsBodyState();
}
class _CommentsBodyState extends State<_CommentsBody> {
  final _text = TextEditingController();
  bool sending = false, acting = false;
  String status = '';
  late final _comments = _posts.doc(widget.postId).collection('comments');
  late final _stream = _comments.orderBy('createdAt', descending: true)
      .limit(50).snapshots(includeMetadataChanges: true);
  @override void dispose() { _text.dispose(); super.dispose(); }

  Future<void> _send() async {
    final value = vipAudienceCommentText(_text.text);
    final user = FirebaseAuth.instance.currentUser;
    if (sending || acting || value == null || user == null ||
        user.uid != widget.viewer || !user.emailVerified) return;
    setState(() { sending = true; status = ''; });
    try {
      await user.getIdToken(true);
      final comment = _comments.doc();
      final state = _db.collection('vipAudienceCommentStateV1').doc(widget.viewer);
      await _db.runTransaction<void>((t) async {
        await t.get(state);
        if (!_sameViewer(widget.viewer)) throw StateError('account changed');
        t.set(comment, {'authorUid': widget.viewer, 'text': value,
          'createdAt': FieldValue.serverTimestamp()});
        t.set(state, {'lastPostId': widget.postId, 'lastCommentId': comment.id,
          'lastAt': FieldValue.serverTimestamp()});
      });
      if (mounted) _text.clear();
    } catch (_) {
      if (mounted) setState(() => status =
          'تعذّر تأكيد التعليق. انتظر 10 ثوانٍ بين التعليقات وتحقّق من الاتصال والصلاحية.');
    } finally { if (mounted) setState(() => sending = false); }
  }

  Future<void> _delete(String commentId, String author) async {
    if (sending || acting || !_sameViewer(widget.viewer) ||
        !vipAudienceCommentCanDelete(widget.viewer, author)) return;
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف تعليقك؟'),
      content: const Text('سيُحذف التعليق من المنشور.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
      ])) ?? false;
    if (!ok || !mounted || sending || acting || !_sameViewer(widget.viewer)) return;
    setState(() { acting = true; status = ''; });
    try {
      await _db.runTransaction<void>((t) async {
        final ref = _comments.doc(commentId);
        final current = await t.get(ref);
        if (!_sameViewer(widget.viewer)) throw StateError('account changed');
        if (!current.exists) return;
        if (current.data()?['authorUid'] != widget.viewer) throw StateError('not owner');
        t.delete(ref);
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف التعليق.')));
    } catch (_) {
      if (mounted) setState(() => status = 'تعذّر تأكيد حذف التعليق.');
    } finally { if (mounted) setState(() => acting = false); }
  }

  Future<void> _report(String commentId) async {
    if (sending || acting || !_sameViewer(widget.viewer)) return;
    String reason = '';
    final result = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('إبلاغ الإدارة عن تعليق'),
      content: TextField(maxLength: 200, maxLines: 3,
        decoration: const InputDecoration(labelText: 'سبب البلاغ'),
        onChanged: (value) => reason = value),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, reason), child: const Text('إرسال البلاغ')),
      ]));
    final value = result == null ? null : vipAudienceCommentText(result, limit: 200);
    if (value == null || !mounted || sending || acting || !_sameViewer(widget.viewer)) return;
    setState(() { acting = true; status = ''; });
    try {
      await FirebaseAuth.instance.currentUser!.getIdToken(true);
      if (!_sameViewer(widget.viewer)) throw StateError('account changed');
      await _db.collection('vipAudienceCommentReportsV1')
          .doc('${widget.postId}_${commentId}_${widget.viewer}')
          .set({'postId': widget.postId, 'commentId': commentId, 'reporterUid': widget.viewer,
            'reason': value, 'createdAt': FieldValue.serverTimestamp()});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيل البلاغ للإدارة.')));
    } catch (_) {
      if (mounted) setState(() => status = 'تعذّر إرسال البلاغ أو سبق تسجيله.');
    } finally { if (mounted) setState(() => acting = false); }
  }

  @override Widget build(BuildContext context) => Column(children: [
    Card(margin: const EdgeInsets.fromLTRB(12, 8, 12, 6), child: Padding(
      padding: const EdgeInsets.all(12), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('المنشور', style: TextStyle(color: VipAuroraLuxury.gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(widget.postText, maxLines: 3, overflow: TextOverflow.ellipsis),
        ]))),
    Expanded(child: StreamBuilder<_Query>(stream: _stream, builder: (context, s) {
      if (s.hasError) return _notice('تعذّر عرض التعليقات.');
      if (!s.hasData || !_confirmed(s.data!.metadata) || !_sameViewer(widget.viewer)) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.data!.docs.isEmpty) return _notice('لا توجد تعليقات بعد.');
      return ListView.builder(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        itemCount: s.data!.docs.length, itemBuilder: (context, i) {
          final d = s.data!.docs[i], data = d.data();
          final nameId = data['authorUid'], body = data['text'], time = data['createdAt'];
          if (nameId is! String || body is! String || time is! Timestamp) {
            return const SizedBox.shrink();
          }
          return _CommentTile(key: ValueKey('${d.id}:$nameId'),
            viewer: widget.viewer, author: nameId, text: body, timestamp: time,
            onReport: sending || acting ? null : () => _report(d.id),
            onDelete: !vipAudienceCommentCanDelete(widget.viewer,nameId) || sending || acting
              ? null : () => _delete(d.id,nameId));
        });
    })),
    SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min,
        children: [
          if (status.isNotEmpty) Text(status, style: Theme.of(context).textTheme.bodySmall),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: TextField(controller: _text, maxLength: 300, maxLines: 2,
              enabled: !sending && !acting, onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'اكتب تعليقك'))),
            const SizedBox(width: 8),
            FilledButton(onPressed: sending || acting || vipAudienceCommentText(_text.text) == null
                ? null : _send, child: const Text('إرسال')),
          ]),
          if (sending || acting) const LinearProgressIndicator(),
          const Text('آخر 50 تعليقًا • مهلة 10 ثوانٍ بين التعليقات', style: TextStyle(fontSize: 12)),
        ]))),
  ]);
}

class _CommentTile extends StatefulWidget {
  final String viewer, author, text;
  final Timestamp timestamp;
  final VoidCallback? onReport, onDelete;
  const _CommentTile({super.key, required this.viewer, required this.author,
    required this.text, required this.timestamp, required this.onReport, required this.onDelete});
  @override State<_CommentTile> createState() => _CommentTileState();
}
class _CommentTileState extends State<_CommentTile> {
  late final _profile = _members.doc(widget.author).snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) => StreamBuilder<_Doc>(
    stream: _profile, builder: (context, s) {
      if (s.hasError || !s.hasData || !_confirmed(s.data!.metadata) ||
          s.data!.data()?['active'] != true || !_sameViewer(widget.viewer)) {
        return const SizedBox.shrink();
      }
      final name = s.data!.data()?['displayName'];
      if (name is! String || name.trim().isEmpty) return const SizedBox.shrink();
      final locale = MaterialLocalizations.of(context);
      return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const CircleAvatar(child: Icon(Icons.person_outline)), const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, color: VipAuroraLuxury.gold)),
              Text(locale.formatShortDate(widget.timestamp.toDate().toLocal()),
                style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
          const SizedBox(height: 8),
          Text(widget.text),
          Wrap(alignment: WrapAlignment.end, children: [
            TextButton.icon(onPressed: widget.onReport, icon: const Icon(Icons.flag_outlined),
              label: const Text('بلاغ')),
            if (vipAudienceCommentCanDelete(widget.viewer,widget.author))
              TextButton.icon(onPressed: widget.onDelete, icon: const Icon(Icons.delete_outline),
                label: const Text('حذف')),
          ]),
        ])));
    });
}
