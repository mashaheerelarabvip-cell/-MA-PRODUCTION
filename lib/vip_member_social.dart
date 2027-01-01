import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';

const _gold = VipAuroraLuxury.gold;
const _pageSize = 30;
const _maxCount = 5000;
const _kinds = ['likes', 'followers', 'following'];
const _labels = ['إعجابات', 'المتابعون', 'يتابع'];
const _english = ['Likes', 'Followers', 'Following'];
FirebaseFirestore get _db => FirebaseFirestore.instance;
typedef _Doc = DocumentSnapshot<Map<String, dynamic>>;
typedef _Data = Map<String, dynamic>;
typedef VipOpenSocialMember = void Function(BuildContext context, String uid);
CollectionReference<_Data> _connections(String owner, String kind, [bool audience = false]) =>
    _db.collection(audience ? 'vipAudienceSocialV1' : 'vipMemberSocialV1').doc(owner).collection(kind);
DocumentReference<_Data> _edge(String owner, String kind, String other, [bool audience = false]) =>
    _connections(owner, kind, audience).doc(other);
bool _confirmed(SnapshotMetadata m) => !m.isFromCache && !m.hasPendingWrites;
String _countText(int n) => n >= _maxCount ? '$_maxCount+' : '$n';

/// Server-authoritative member gate. Cached permissions never expose controls.
class _SocialGate extends StatelessWidget {
  final String viewer, owner;
  final bool audience;
  final Widget child;
  final Widget unavailable;
  const _SocialGate({required this.viewer, required this.owner, required this.child, required this.unavailable, this.audience = false});
  @override Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.userChanges(),
    builder: (context, u) {
      if (u.data?.uid != viewer || u.data?.emailVerified != true) return unavailable;
      return StreamBuilder<_Doc>(
        stream: _db.collection(audience ? 'vipAudienceMembersV1' : 'chatAccess').doc(viewer).snapshots(includeMetadataChanges: true),
        builder: (context, a) {
          if (a.hasError || !a.hasData || !_confirmed(a.data!.metadata) || a.data!.data()?[audience ? 'active' : 'enabled'] != true) return unavailable;
          return StreamBuilder<_Doc>(
            stream: _db.collection('chatSanctions').doc(viewer).snapshots(includeMetadataChanges: true),
            builder: (context, s) {
              if (s.hasError || !s.hasData || !_confirmed(s.data!.metadata) || s.data!.exists) return unavailable;
              return StreamBuilder<QuerySnapshot<_Data>>(
                stream: _connections(owner, 'followers', audience).limit(1).snapshots(includeMetadataChanges: true),
                builder: (context, q) => q.hasError || !q.hasData || !_confirmed(q.data!.metadata) ? unavailable : child,
              );
            },
          );
        },
      );
    },
  );
}

/// Separate profile connections: never reveal/migrate private Reel follows.
class VipMemberSocialPanel extends StatelessWidget {
  final String owner, name;
  final bool audience;
  final VipOpenSocialMember onOpenMember;
  const VipMemberSocialPanel({super.key, required this.owner, required this.name, required this.onOpenMember, this.audience = false});
  @override Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) return const SizedBox.shrink();
    return _SocialGate(viewer: user.uid, owner: owner, audience: audience, unavailable: const SizedBox.shrink(), child:
      _SocialPanel(key: ValueKey('${user.uid}:$owner'), viewer: user.uid, owner: owner, name: name, audience: audience, onOpenMember: onOpenMember));
  }
}

class _SocialPanel extends StatefulWidget {
  final String viewer, owner, name;
  final bool audience;
  final VipOpenSocialMember onOpenMember;
  const _SocialPanel({super.key, required this.viewer, required this.owner, required this.name, required this.onOpenMember, required this.audience});
  @override State<_SocialPanel> createState() => _SocialPanelState();
}
class _SocialPanelState extends State<_SocialPanel> {
  late Future<List<int>> counts;
  late final Stream<_Doc> liked = _edge(widget.owner, 'likes', widget.viewer, widget.audience).snapshots(includeMetadataChanges: true);
  late final Stream<_Doc> followed = _edge(widget.viewer, 'following', widget.owner, widget.audience).snapshots(includeMetadataChanges: true);
  bool busy = false;
  String status = '';
  bool get mine => widget.viewer == widget.owner;
  @override void initState() { super.initState(); counts = _loadCounts(); }
  Future<List<int>> _loadCounts() async {
    final result = await Future.wait(_kinds.map((k) => _connections(widget.owner, k, widget.audience).limit(_maxCount).count().get()));
    return result.map((v) { final n = v.count; if (n == null) throw StateError('count unavailable'); return n; }).toList();
  }
  void refresh() { if (mounted) setState(() => counts = _loadCounts()); }
  Future<void> openList(int index) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => VipSocialConnectionsPage(
      owner: widget.owner, name: widget.name, viewer: widget.viewer, initialIndex: index, audience: widget.audience, onOpenMember: widget.onOpenMember)));
    refresh();
  }
  Future<void> _change({required bool follow, required bool enable}) async {
    if (busy || mine || FirebaseAuth.instance.currentUser?.uid != widget.viewer) return;
    setState(() { busy = true; status = ''; });
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || !u.emailVerified || u.uid != widget.viewer) throw StateError('auth');
      await u.getIdToken(true);
      await _db.runTransaction<void>((t) async {
        if (follow) {
          final out = _edge(widget.viewer, 'following', widget.owner, widget.audience);
          final incoming = _edge(widget.owner, 'followers', widget.viewer, widget.audience);
          final a = await t.get(out); final b = await t.get(incoming);
          if (a.exists != b.exists) throw StateError('inconsistent connection');
          if (a.exists == enable) return;
          if (enable) {
            t.set(out, {'createdAt': FieldValue.serverTimestamp()});
            t.set(incoming, {'createdAt': FieldValue.serverTimestamp()});
          } else { t.delete(out); t.delete(incoming); }
        } else {
          final target = _edge(widget.owner, 'likes', widget.viewer, widget.audience);
          final a = await t.get(target);
          if (widget.audience) {
            final given = _edge(widget.viewer, 'givenLikes', widget.owner, true);
            final b = await t.get(given);
            if (a.exists != b.exists) throw StateError('inconsistent audience like');
            if (a.exists == enable) return;
            if (enable) {
              t.set(target, {'createdAt': FieldValue.serverTimestamp()});
              t.set(given, {'createdAt': FieldValue.serverTimestamp()});
            } else { t.delete(target); t.delete(given); }
          } else {
            if (a.exists == enable) return;
            if (enable) { t.set(target, {'createdAt': FieldValue.serverTimestamp()}); }
            else { t.delete(target); }
          }
        }
      });
      refresh();
    } catch (_) {
      if (mounted) setState(() => status = 'تعذّر تأكيد العملية. تحقق من الاتصال وصلاحية العضوية.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Widget _action(bool follow) => StreamBuilder<_Doc>(
    stream: follow ? followed : liked,
    builder: (context, s) {
      final ready = !s.hasError && s.hasData && _confirmed(s.data!.metadata);
      final active = ready && s.data!.exists;
      final label = follow ? (active ? 'إلغاء المتابعة' : 'متابعة') : (active ? 'إلغاء الإعجاب' : 'إعجاب');
      return OutlinedButton.icon(
        onPressed: ready && !busy ? () => _change(follow: follow, enable: !active) : null,
        icon: Icon(follow ? (active ? Icons.person_remove_outlined : Icons.person_add_alt_1) : (active ? Icons.favorite : Icons.favorite_border), color: !follow && active ? VipAuroraLuxury.red : null),
        label: Text(label, textAlign: TextAlign.center),
      );
    },
  );
  @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [const Icon(Icons.group_outlined, color: _gold), const SizedBox(width: 8),
        const Expanded(child: Text('مجتمع العضو', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 17))),
        IconButton(onPressed: busy ? null : refresh, tooltip: 'تحديث العدادات', icon: const Icon(Icons.refresh))]),
      FutureBuilder<List<int>>(future: counts, builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(14), child: LinearProgressIndicator());
        if (s.hasError || !s.hasData) return const Padding(padding: EdgeInsets.all(8), child: Text('العدادات غير متاحة حالياً. حاول التحديث.', textAlign: TextAlign.center));
        return Row(children: [for (var i = 0; i < _kinds.length; i++) Expanded(child: InkWell(
          borderRadius: BorderRadius.circular(14), onTap: () => openList(i), child: Padding(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Column(children: [Text(_countText(s.data![i]), style: const TextStyle(color: _gold, fontSize: 23, fontWeight: FontWeight.w800)),
            Text(_labels[i], textAlign: TextAlign.center, maxLines: 1), Text(_english[i], textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall)]))))]);
      }),
      if (!mine) ...[const SizedBox(height: 6), Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [_action(true), _action(false)])],
      if (busy) const LinearProgressIndicator(),
      if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(status, textAlign: TextAlign.center)),
      Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.audience ? 'مخصص للأعضاء العاديين فقط • منفصل عن الأعضاء الرسميين والريلز' : 'مرئي للأعضاء المقبولين فقط • روابط الملف المهني مستقلة عن متابعات الريلز', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
    ],
  )));
}

class VipSocialConnectionsPage extends StatelessWidget {
  final String owner, viewer, name;
  final bool audience;
  final int initialIndex;
  final VipOpenSocialMember onOpenMember;
  const VipSocialConnectionsPage({super.key, required this.owner, required this.viewer, required this.name, required this.initialIndex, required this.onOpenMember, this.audience = false});
  @override Widget build(BuildContext context) => DefaultTabController(length: 3, initialIndex: initialIndex,
    child: Scaffold(appBar: AppBar(title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis), bottom: TabBar(
      tabs: [for (var i = 0; i < _kinds.length; i++) Tab(text: _english[i])])),
      body: _SocialGate(viewer: viewer, owner: owner, audience: audience, unavailable: const Center(child: Text('هذه القائمة متاحة للأعضاء المقبولين فقط.')), child: TabBarView(children: [for (var i = 0; i < _kinds.length; i++)
        _ConnectionList(key: ValueKey('${owner}:${_kinds[i]}'), owner: owner, viewer: viewer, kind: _kinds[i], audience: audience, onOpenMember: onOpenMember)]))));
}
class _ConnectionList extends StatefulWidget {
  final String owner, viewer, kind;
  final bool audience;
  final VipOpenSocialMember onOpenMember;
  const _ConnectionList({super.key, required this.owner, required this.viewer, required this.kind, required this.onOpenMember, required this.audience});
  @override State<_ConnectionList> createState() => _ConnectionListState();
}
class _ConnectionListState extends State<_ConnectionList> {
  final _docs = <QueryDocumentSnapshot<_Data>>[];
  bool fetching = false, more = true;
  String error = '';
  @override void initState() { super.initState(); _fetch(); }
  Future<void> _fetch({bool reset = false}) async {
    if (fetching) return;
    setState(() { if (reset) { _docs.clear(); more = true; } fetching = true; error = ''; });
    try {
      Query<_Data> q = _connections(widget.owner, widget.kind, widget.audience).orderBy(FieldPath.documentId).limit(_pageSize);
      if (_docs.isNotEmpty) q = q.startAfterDocument(_docs.last);
      final snapshot = await q.get(const GetOptions(source: Source.server));
      if (FirebaseAuth.instance.currentUser?.uid != widget.viewer || !_confirmed(snapshot.metadata)) throw StateError('unconfirmed');
      if (mounted) setState(() { _docs.addAll(snapshot.docs); more = snapshot.docs.length == _pageSize; });
    } catch (_) { if (mounted) setState(() { _docs.clear(); more = false; error = 'تعذّر تحميل القائمة أو لم تعد الصلاحية متاحة.'; }); }
    finally { if (mounted) setState(() => fetching = false); }
  }
  Future<void> _remove(String other) async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('إزالة العلاقة؟'),
      content: const Text('سيتم إزالة العلاقة من هذه القائمة، من دون حظر العضو أو تعديل عضويته.'), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('إزالة'))])) ?? false;
    if (!ok || !mounted || widget.viewer != widget.owner || FirebaseAuth.instance.currentUser?.uid != widget.viewer) return;
    try {
      await _db.runTransaction<void>((t) async {
        final current = _edge(widget.owner, widget.kind, other, widget.audience);
        final a = await t.get(current);
        if (!a.exists) return;
        t.delete(current);
        if (widget.kind == 'following') t.delete(_edge(other, 'followers', widget.owner, widget.audience));
        if (widget.kind == 'followers') t.delete(_edge(other, 'following', widget.owner, widget.audience));
        if (widget.audience && widget.kind == 'likes') t.delete(_edge(other, 'givenLikes', widget.owner, true));
      });
      if (mounted) await _fetch(reset: true);
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر تأكيد الإزالة.'))); }
  }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(12), children: [
    Row(children: [Expanded(child: Text(_labels[_kinds.indexOf(widget.kind)], style: const TextStyle(color: _gold, fontSize: 18, fontWeight: FontWeight.bold))), IconButton(onPressed: fetching ? null : () => _fetch(reset: true), icon: const Icon(Icons.refresh), tooltip: 'تحديث القائمة')]),
    if (_docs.isEmpty && !fetching && error.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(30), child: Text('لا توجد علاقات بعد.'))),
    for (final d in _docs) _SocialMemberRow(key: ValueKey(d.id), uid: d.id, audience: widget.audience, onOpen: widget.onOpenMember,
      onRemove: widget.viewer == widget.owner && !fetching ? () => _remove(d.id) : null),
    if (fetching) const LinearProgressIndicator(),
    if (error.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(error, textAlign: TextAlign.center)),
    if (more && !fetching && _docs.isNotEmpty) OutlinedButton(onPressed: () => _fetch(), child: const Text('عرض المزيد')),
  ]);
}
class _SocialMemberRow extends StatelessWidget {
  final String uid;
  final bool audience;
  final VipOpenSocialMember onOpen;
  final VoidCallback? onRemove;
  const _SocialMemberRow({super.key, required this.uid, required this.onOpen, required this.onRemove, required this.audience});
  Widget _unavailable() => ListTile(leading: const CircleAvatar(child: Icon(Icons.person_off_outlined)), title: const Text('عضو غير متاح'), trailing: onRemove == null ? null : IconButton(tooltip: 'إزالة', icon: const Icon(Icons.close), onPressed: onRemove));
  @override Widget build(BuildContext context) {
    if (audience) return StreamBuilder<_Doc>(
      stream: _db.collection('vipAudienceMembersV1').doc(uid).snapshots(includeMetadataChanges: true), builder: (context, s) {
        if (s.hasError || !s.hasData || !_confirmed(s.data!.metadata) || s.data!.data()?['active'] != true) return onRemove == null ? const SizedBox.shrink() : _unavailable();
        final raw = s.data!.data()?['displayName'];
        return ListTile(leading: const CircleAvatar(child: Icon(Icons.person_outline)), title: Text(raw is String ? raw : 'عضو الجمهور'),
          onTap: () => onOpen(context, uid), trailing: onRemove == null ? const Icon(Icons.chevron_right) : IconButton(tooltip: 'إزالة', icon: const Icon(Icons.close), onPressed: onRemove));
      });
    return StreamBuilder<_Doc>(
    stream: _db.collection('vipMemberProfilesV1').doc(uid).snapshots(includeMetadataChanges: true), builder: (context, p) {
      if (p.hasError || !p.hasData || !_confirmed(p.data!.metadata)) return _unavailable();
      return StreamBuilder<_Doc>(stream: _db.collection('chatProfiles').doc(uid).snapshots(includeMetadataChanges: true), builder: (context, s) {
        if (s.hasError || !s.hasData || !_confirmed(s.data!.metadata)) return _unavailable();
        final d = s.data!.data(); final rawName = d?['name']; final name = rawName is String && rawName.trim().isNotEmpty ? rawName : 'عضو VIP';
        final photo = d?['photo']; ImageProvider? image;
        if (photo is String && photo.isNotEmpty && photo.length <= 40000) { try { image = MemoryImage(base64Decode(photo)); } catch (_) {} }
        return ListTile(leading: CircleAvatar(backgroundImage: image, onBackgroundImageError: image == null ? null : (_, __) {}, child: image == null ? const Icon(Icons.person_outline) : null),
          title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis), onTap: () => onOpen(context, uid),
          trailing: onRemove == null ? const Icon(Icons.chevron_right) : IconButton(tooltip: 'إزالة', icon: const Icon(Icons.close), onPressed: onRemove));
      });
    });
  }
}
