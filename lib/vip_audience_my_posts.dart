import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';

class VipAudienceOwnPost {
  final String id;
  final String text;
  final DateTime createdAt;
  const VipAudienceOwnPost(this.id, this.text, this.createdAt);
}

/// Sort only the loaded pages, without claiming a database-wide latest list.
List<VipAudienceOwnPost> vipAudienceSortOwnPosts(Iterable<VipAudienceOwnPost> posts) {
  final byId = <String, VipAudienceOwnPost>{};
  for (final post in posts) {
    if (post.id.isNotEmpty) byId[post.id] = post;
  }
  return byId.values.toList()..sort((a, b) {
    final time = b.createdAt.compareTo(a.createdAt);
    return time == 0 ? a.id.compareTo(b.id) : time;
  });
}

typedef _Data = Map<String, dynamic>;
typedef _Query = QuerySnapshot<_Data>;
typedef _Doc = QueryDocumentSnapshot<_Data>;
FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<_Data> get _posts => _db.collection('vipAudiencePostsV1');
bool _confirmed(SnapshotMetadata m) => !m.isFromCache && !m.hasPendingWrites;
bool _isViewer(String uid) {
  final user = FirebaseAuth.instance.currentUser;
  return user?.uid == uid && user?.emailVerified == true;
}
Widget _notice(String text) => Center(child: Padding(
  padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center)));

/// Own-post management inside the existing ordinary audience authorization.
/// A route opened from an existing profile must independently re-check auth.
class VipAudienceMyPostsPage extends StatefulWidget {
  final String viewer;
  const VipAudienceMyPostsPage({super.key, required this.viewer});

  @override State<VipAudienceMyPostsPage> createState() => _VipAudienceMyPostsPageState();
}
class _VipAudienceMyPostsPageState extends State<VipAudienceMyPostsPage> {
  late final _eligible = _db.collection('vipAudienceDirectoryV1').limit(1)
      .snapshots(includeMetadataChanges: true);
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مشاركاتي')),
    body: StreamBuilder<User?>(stream: FirebaseAuth.instance.userChanges(),
      builder: (context, user) {
        if (user.data?.uid != widget.viewer || user.data?.emailVerified != true) {
          return _notice('هذه الصفحة مخصصة لصاحب حساب الجمهور المؤكّد.');
        }
        return StreamBuilder<_Query>(stream: _eligible, builder: (context, eligibility) {
          if (eligibility.hasError) return _notice('لم تعد صلاحية مجتمع الجمهور متاحة.');
          if (!eligibility.hasData || !_confirmed(eligibility.data!.metadata)) {
            return const Center(child: CircularProgressIndicator());
          }
          return _MyPostsBody(key: ValueKey(widget.viewer), viewer: widget.viewer);
        });
      }),
  );
}

class _MyPostsBody extends StatefulWidget {
  final String viewer;
  const _MyPostsBody({super.key, required this.viewer});
  @override State<_MyPostsBody> createState() => _MyPostsBodyState();
}
class _MyPostsBodyState extends State<_MyPostsBody> {
  static const pageSize = 30;
  final _byId = <String, VipAudienceOwnPost>{};
  _Doc? cursor;
  bool loading = false;
  bool more = true;
  String? deleting;
  String error = '';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load({bool refresh = false}) async {
    if (loading || deleting != null || !_isViewer(widget.viewer)) return;
    setState(() {
      loading = true;
      error = '';
      if (refresh) { _byId.clear(); cursor = null; more = true; }
    });
    try {
      // Equality on authorUid and document-ID pagination avoid requiring
      // an unverified createdAt/authorUid composite index.
      Query<_Data> q = _posts.where('authorUid', isEqualTo: widget.viewer)
          .orderBy(FieldPath.documentId).limit(pageSize);
      final last = cursor;
      if (last != null) q = q.startAfterDocument(last);
      final result = await q.get(const GetOptions(source: Source.server));
      if (!_confirmed(result.metadata) || !_isViewer(widget.viewer)) {
        throw StateError('not server confirmed');
      }
      if (!mounted) return;
      setState(() {
        for (final d in result.docs) {
          final data = d.data();
          final text = data['text'], timestamp = data['createdAt'];
          if (data['authorUid'] == widget.viewer && text is String && timestamp is Timestamp) {
            _byId[d.id] = VipAudienceOwnPost(d.id, text, timestamp.toDate());
          }
        }
        if (result.docs.isNotEmpty) cursor = result.docs.last;
        more = result.docs.length == pageSize;
      });
    } catch (_) {
      if (mounted) setState(() {
        _byId.clear(); cursor = null; more = true;
        error = 'تعذّر تأكيد مشاركاتك. تحقّق من الاتصال والصلاحية ثم حدّث الصفحة.';
      });
    } finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> _delete(VipAudienceOwnPost post) async {
    if (loading || deleting != null || !_isViewer(widget.viewer)) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('حذف المشاركة؟'),
      content: const Text('ستُزال مشاركتك من مجتمع الجمهور. لا يمكن التراجع عن الحذف.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
      ],
    )) ?? false;
    if (!confirmed || !mounted || loading || deleting != null || !_isViewer(widget.viewer)) return;
    setState(() { deleting = post.id; error = ''; });
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      await currentUser!.getIdToken(true);
      await _db.runTransaction<void>((t) async {
        final ref = _posts.doc(post.id);
        final current = await t.get(ref);
        if (!_isViewer(widget.viewer)) throw StateError('account changed');
        if (!current.exists) return;
        if (current.data()?['authorUid'] != widget.viewer) throw StateError('not owner');
        t.delete(ref);
      });
      if (mounted) {
        setState(() => _byId.remove(post.id));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف المشاركة.')));
      }
    } catch (_) {
      if (mounted) setState(() => error = 'تعذّر تأكيد الحذف. حدّث الصفحة ثم حاول مجددًا.');
    } finally { if (mounted) setState(() => deleting = null); }
  }

  @override Widget build(BuildContext context) {
    final posts = vipAudienceSortOwnPosts(_byId.values);
    final busy = loading || deleting != null;
    final locale = MaterialLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(children: [
          Expanded(child: Text('مشاركاتك المحمّلة: ${posts.length}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: VipAuroraLuxury.gold))),
          IconButton(onPressed: busy ? null : () => _load(refresh: true),
            tooltip: 'تحديث المشاركات', icon: const Icon(Icons.refresh)),
        ]),
        const Text('المشاركات تُحمّل على دفعات، وتُرتّب المحمّلة منها من الأحدث.'),
        const SizedBox(height: 8),
        if (loading) const LinearProgressIndicator(),
        if (error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(error)),
        if (posts.isEmpty && !loading && error.isEmpty && !more)
          const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد مشاركات لك بعد.', textAlign: TextAlign.center)),
        for (final post in posts)
          Card(key: ValueKey(post.id), child: Padding(
            padding: const EdgeInsets.all(12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(post.text),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(locale.formatShortDate(post.createdAt.toLocal()),
                    style: Theme.of(context).textTheme.bodySmall)),
                  if (deleting == post.id)
                    const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    TextButton.icon(onPressed: busy ? null : () => _delete(post),
                      icon: const Icon(Icons.delete_outline), label: const Text('حذف')),
                ]),
              ],
            ),
          )),
        if (more && !loading)
          OutlinedButton(onPressed: busy ? null : () => _load(),
            child: Text(cursor == null ? 'تحميل المشاركات' : 'عرض مشاركات إضافية')),
      ],
    );
  }
}
