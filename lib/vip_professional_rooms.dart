
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';
import 'vip_professions.dart';
import 'vip_admin_access.dart';

final _roomsDb = FirebaseFirestore.instance;
const _gold = VipAuroraLuxury.gold;
typedef _Data = Map<String, dynamic>;
DocumentReference<_Data> _doc(String collection, String uid) =>
    _roomsDb.collection(collection).doc(uid);
DocumentReference<_Data> _membership(String uid) =>
    _doc('vipProfessionMembershipsV1', uid);
bool _confirmed(SnapshotMetadata m) => !m.isFromCache && !m.hasPendingWrites;
Set<String> _values(_Data? d, String key) =>
    (d?[key] as List? ?? const []).whereType<String>().where(vipProfessions.contains).toSet();
String? _primary(_Data? d) => d?['state'] == 'approved' &&
    vipProfessions.contains(d?['profession']) ? d!['profession'] as String : null;
bool _memberOf(String room, String? primary, _Data? d) =>
    !_values(d, 'blocked').contains(room) &&
    (primary == room || _values(d, 'grants').contains(room));

Widget _status(String message) => Center(child: Padding(
  padding: const EdgeInsets.all(24), child: Text(message, textAlign: TextAlign.center),
));

/// All reads of private content additionally require Firestore server rules.
/// Do not derive access from a self-edited member card.
class VipProfessionalRoomsEntry extends StatelessWidget {
  final String uid;
  const VipProfessionalRoomsEntry({super.key, required this.uid});
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<_Data>>(
    stream: _doc('chatAccess', uid).snapshots(includeMetadataChanges: true),
    builder: (context, s) {
      if (FirebaseAuth.instance.currentUser?.uid != uid ||
          FirebaseAuth.instance.currentUser?.emailVerified != true ||
          s.hasError || !s.hasData || !_confirmed(s.data!.metadata) ||
          s.data!.data()?['enabled'] != true) return const SizedBox.shrink();
      return FilledButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => const VipProfessionalRoomsPage())),
        icon: const Icon(Icons.groups_rounded),
        label: const Text('الغرف المهنية الذكية'),
      );
    });
}

class VipProfessionalRoomsPage extends StatelessWidget {
  const VipProfessionalRoomsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الغرف المهنية الذكية')),
    body: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final u = s.data;
        if (u == null || !u.emailVerified) return _status('سجّل الدخول وأكّد بريدك الإلكتروني.');
        return _RoomDirectory(key: ValueKey(u.uid), uid: u.uid);
      },
    ),
  );
}

class _RoomDirectory extends StatefulWidget {
  final String uid;
  const _RoomDirectory({super.key, required this.uid});
  @override State<_RoomDirectory> createState() => _RoomDirectoryState();
}
class _RoomDirectoryState extends State<_RoomDirectory> {
  late final access = _doc('chatAccess', widget.uid).snapshots(includeMetadataChanges: true);
  late final sanctions = _doc('chatSanctions', widget.uid).snapshots(includeMetadataChanges: true);
  late final admin = _doc('chatAdmins', widget.uid).snapshots(includeMetadataChanges: true);
  late final admission = _doc('vipAdmissionRequestsV1', widget.uid).snapshots(includeMetadataChanges: true);
  late final membership = _membership(widget.uid).snapshots(includeMetadataChanges: true);
  bool busy = false;
  String notice = '';

  Future<void> requestRoom(String room) async {
    if (busy) return;
    setState(() { busy = true; notice = ''; });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user?.uid != widget.uid || user?.emailVerified != true) throw StateError('auth');
      await user!.getIdToken(true);
      await _roomsDb.runTransaction((tx) async {
        final ref = _membership(widget.uid);
        final s = await tx.get(ref);
        final d = s.data();
        final grants = _values(d, 'grants'), pending = _values(d, 'pending'), blocked = _values(d, 'blocked');
        if (grants.contains(room) || pending.contains(room) || blocked.contains(room)) throw StateError('membership');
        pending.add(room);
        tx.set(ref, {'uid': widget.uid, 'grants': grants.toList(), 'pending': pending.toList(),
          'blocked': blocked.toList(), 'updatedAt': FieldValue.serverTimestamp()});
      }).timeout(const Duration(seconds: 20));
      if (mounted) setState(() => notice = 'تم إرسال الطلب إلى الإدارة.');
    } catch (_) {
      if (mounted) setState(() => notice = 'تعذّر تأكيد الطلب. تحقق من الاتصال والصلاحيات.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Widget watch(Stream<DocumentSnapshot<_Data>> stream, Widget Function(DocumentSnapshot<_Data>) content) =>
    StreamBuilder<DocumentSnapshot<_Data>>(stream: stream, builder: (context, s) {
      if (s.hasError) return _status('لا يمكن التحقق من صلاحية الغرف حالياً. تواصل مع الإدارة.');
      if (!s.hasData || !_confirmed(s.data!.metadata)) return _status('بانتظار التحقق من الخادم…');
      return content(s.data!);
    });

  @override Widget build(BuildContext context) => watch(access, (a) {
    if (a.data()?['enabled'] != true) return _status('الغرف متاحة بعد موافقة الإدارة على العضوية.');
    return watch(sanctions, (s) {
      if (s.exists) return _status('هذا الحساب مقيّد حالياً.');
      return watch(admin, (m) => watch(admission, (r) => watch(membership, (g) {
        final boss = m.data()?['enabled'] == true;
        final d = g.data(), primary = _primary(r.data());
        return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
              const Icon(Icons.workspace_premium_rounded, color: _gold, size: 46),
              const Text('مجتمع VIP المهني', style: TextStyle(fontSize: 23, color: _gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(boss ? 'Boss • إدارة جميع الاختصاصات' : primary == null
                ? 'اطلب الانضمام إلى اختصاصك من الإدارة.' : 'اختصاصك المعتمد: $primary',
                textAlign: TextAlign.center),
              const Text('الدخول والدردشة للأعضاء المخوّلين فقط.', textAlign: TextAlign.center),
            ]))),
            if (notice.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(notice, style: const TextStyle(color: _gold))),
            if (busy) const LinearProgressIndicator(),
            for (final room in vipProfessions)
              Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(boss || _memberOf(room, primary, d) ? Icons.meeting_room : Icons.lock_outline, color: _gold),
                    const SizedBox(width: 10), Expanded(child: Text(room, style: const TextStyle(fontSize: 18, color: _gold, fontWeight: FontWeight.bold))),
                  ]),
                  const SizedBox(height: 8),
                  if (boss || _memberOf(room, primary, d))
                    FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => _RoomChatPage(room: room, uid: widget.uid))),
                      icon: const Icon(Icons.chat_bubble_outline), label: const Text('فتح الدردشة الخاصة'))
                  else if (_values(d, 'blocked').contains(room))
                    const Text('الدخول موقوف من الإدارة')
                  else if (_values(d, 'pending').contains(room))
                    const Text('طلب الانضمام قيد المراجعة')
                  else OutlinedButton(onPressed: busy ? null : () => requestRoom(room), child: const Text('طلب الانضمام')),
                  if (boss) OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => _RoomAdminPage(room: room))),
                    icon: const Icon(Icons.admin_panel_settings_outlined), label: const Text('إدارة أعضاء الغرفة')),
                ],
              ))),
          ]),
        ));
      })));
    });
  });
}

class _RoomChatPage extends StatefulWidget {
  final String room, uid;
  const _RoomChatPage({required this.room, required this.uid});
  @override State<_RoomChatPage> createState() => _RoomChatPageState();
}
class _RoomChatPageState extends State<_RoomChatPage> {
  final input = TextEditingController();
  late final messages = _roomsDb.collection('vipProfessionRoomsV1').doc(widget.room).collection('messages');
  late final stream = messages.orderBy('createdAt', descending: true).limit(100).snapshots(includeMetadataChanges: true);
  late final admin = _doc('chatAdmins', widget.uid).snapshots(includeMetadataChanges: true);
  bool sending = false;
  String notice = '';
  @override void dispose() { input.dispose(); super.dispose(); }

  Future<void> send() async {
    final text = input.text.trim();
    if (sending || text.isEmpty || text.length > 1000) return;
    setState(() { sending = true; notice = ''; });
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u?.uid != widget.uid || u?.emailVerified != true) throw StateError('auth');
      await u!.getIdToken(true);
      await messages.add({'senderUid': widget.uid, 'text': text, 'createdAt': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 20));
      if (mounted && input.text.trim() == text) input.clear();
    } catch (_) {
      if (mounted) setState(() => notice = 'لم يتم تأكيد الإرسال. تحقق من الاتصال وعضويتك في الغرفة.');
    } finally { if (mounted) setState(() => sending = false); }
  }
  Future<void> remove(DocumentReference<_Data> ref) async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('حذف الرسالة؟'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف'))],
    ));
    if (yes != true || !mounted) return;
    try { await ref.delete().timeout(const Duration(seconds: 20)); }
    catch (_) { if (mounted) setState(() => notice = 'تعذّر حذف الرسالة.'); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.room)),
    body: StreamBuilder<User?>(stream: FirebaseAuth.instance.userChanges(), builder: (context, auth) {
      if (auth.data?.uid != widget.uid || auth.data?.emailVerified != true) return _status('انتهت جلسة الدخول.');
      return StreamBuilder<QuerySnapshot<_Data>>(stream: stream, builder: (context, s) {
        if (s.hasError) return _status('لا تملك صلاحية الدخول إلى هذه الغرفة حالياً.');
        if (!s.hasData || !_confirmed(s.data!.metadata)) return _status('بانتظار التحقق من الخادم…');
        return StreamBuilder<DocumentSnapshot<_Data>>(stream: admin, builder: (context, a) {
          final boss = a.hasData && !a.hasError && _confirmed(a.data!.metadata) && a.data!.data()?['enabled'] == true;
          return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(children: [
            const Padding(padding: EdgeInsets.all(10), child: Text('دردشة خاصة • لا تشارك معلومات حساسة', style: TextStyle(color: _gold))),
            Expanded(child: s.data!.docs.isEmpty ? _status('لا توجد رسائل بعد.') : ListView.builder(
              reverse: true, padding: const EdgeInsets.all(12), itemCount: s.data!.docs.length,
              itemBuilder: (context, i) {
                final doc = s.data!.docs[i], d = doc.data();
                final uid = d['senderUid'] as String? ?? '';
                final own = uid == widget.uid;
                final label = own ? 'أنت' : 'عضو • ${uid.length > 8 ? uid.substring(uid.length - 8) : uid}';
                return Align(alignment: own ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                  child: Card(color: own ? VipAuroraLuxury.velvet : VipAuroraLuxury.surface, child: Padding(
                    padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: Text(label, style: const TextStyle(color: _gold, fontWeight: FontWeight.bold))),
                        if (boss) IconButton(tooltip: 'حذف الرسالة', onPressed: () => remove(doc.reference), icon: const Icon(Icons.delete_outline)),
                      ]),
                      Text(d['text'] as String? ?? ''),
                    ]),
                  )));
              },
            )),
            if (notice.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(notice)),
            SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
              Expanded(child: TextField(controller: input, enabled: !sending, maxLength: 1000, minLines: 1, maxLines: 3,
                decoration: const InputDecoration(hintText: 'اكتب رسالة', counterText: ''))),
              IconButton.filled(tooltip: 'إرسال', onPressed: sending ? null : send, icon: const Icon(Icons.send)),
            ]))),
          ])));
        });
      });
    }),
  );
}

/// A direct admin-only directory: no need to enter a professional chat first.
class VipProfessionalRoomAdminDirectory extends StatefulWidget {
  final String uid;
  const VipProfessionalRoomAdminDirectory({super.key,required this.uid});
  @override State<VipProfessionalRoomAdminDirectory> createState()=>_VipProfessionalRoomAdminDirectoryState();
}
class _VipProfessionalRoomAdminDirectoryState extends State<VipProfessionalRoomAdminDirectory> {
  String search='';
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('إدارة الغرف المهنية')),
    body:VipAdminAccessBoundary(uid:widget.uid,builder:(c)=>Center(child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:640),child:ListView(padding:const EdgeInsets.all(12),children:[
        TextField(onChanged:(v)=>setState(()=>search=v.trim()),decoration:const InputDecoration(
          labelText:'البحث عن اختصاص',prefixIcon:Icon(Icons.search))),
        const SizedBox(height:12),
        for(final room in vipProfessions.where((r)=>r.contains(search)))Card(child:ListTile(
          leading:const Icon(Icons.meeting_room_outlined,color:_gold),title:Text(room),trailing:const Icon(Icons.chevron_left),
          onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>VipAdminAccessBoundary(
            uid:widget.uid,standaloneRoute:true,builder:(_)=>_RoomAdminPage(room:room)))),
        )),
        if(!vipProfessions.any((r)=>r.contains(search)))const Padding(padding:EdgeInsets.all(16),child:Text('لا يوجد اختصاص مطابق.')),
      ]),
    ))),
  );
}

class _RoomAdminPage extends StatefulWidget {
  final String room;
  const _RoomAdminPage({required this.room});
  @override State<_RoomAdminPage> createState() => _RoomAdminPageState();
}
class _RoomAdminPageState extends State<_RoomAdminPage> {
  final uidInput = TextEditingController();
  late final primary = _roomsDb.collection('vipAdmissionRequestsV1')
    .where('profession', isEqualTo: widget.room).where('state', isEqualTo: 'approved').limit(50)
    .snapshots(includeMetadataChanges: true);
  Stream<QuerySnapshot<_Data>> by(String field) => _roomsDb.collection('vipProfessionMembershipsV1')
    .where(field, arrayContains: widget.room).limit(50).snapshots(includeMetadataChanges: true);
  late final pending = by('pending'), granted = by('grants'), blocked = by('blocked');
  bool busy = false;
  String notice = '';
  @override void dispose() { uidInput.dispose(); super.dispose(); }

  Future<void> change(String uid, String action) async {
    if (busy || uid.isEmpty || uid.length > 128 || uid.contains('/')) return;
    final yes = await showDialog<bool>(context: context, builder:(c) => AlertDialog(
      title: Text(switch(action) {'grant'=>'منح صلاحية الدخول؟','deny'=>'رفض طلب الانضمام؟','block'=>'إيقاف دخول هذا العضو؟',_=>'رفع الإيقاف؟'}),
      content: Text('الغرفة: ${widget.room}\nمعرّف العضو: $uid'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد'))],
    ));
    if (yes != true || !mounted || busy) return;
    setState(() { busy = true; notice = ''; });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || !user.emailVerified) throw StateError('auth');
      await user.getIdToken(true);
      await _roomsDb.runTransaction((tx) async {
        final ref = _membership(uid);
        final s = await tx.get(ref), d = s.data();
        final grants = _values(d, 'grants'), pending = _values(d, 'pending'), blocked = _values(d, 'blocked');
        final room = widget.room;
        switch (action) {
          case 'grant': grants.add(room); pending.remove(room); blocked.remove(room); break;
          case 'deny': pending.remove(room); break;
          case 'block': grants.remove(room); pending.remove(room); blocked.add(room); break;
          case 'unblock': blocked.remove(room); break;
          default: throw StateError('action');
        }
        tx.set(ref, {'uid': uid, 'grants': grants.toList(), 'pending': pending.toList(),
          'blocked': blocked.toList(), 'updatedAt': FieldValue.serverTimestamp()});
      }).timeout(const Duration(seconds: 20));
      if (mounted) setState(() => notice = 'تم حفظ القرار.');
    } catch (_) {
      if (mounted) setState(() => notice = 'تعذّر تأكيد القرار. تحقق من صلاحية الإدارة وعضوية الحساب.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Widget section(String title, Stream<QuerySnapshot<_Data>> stream, List<String> actions) =>
    StreamBuilder<QuerySnapshot<_Data>>(stream: stream, builder: (context, s) {
      if (s.hasError) return const Text('لا يمكن عرض السجل أو لا تتوفر صلاحية الإدارة.');
      if (!s.hasData || !_confirmed(s.data!.metadata)) return const LinearProgressIndicator();
      final docs = s.data!.docs;
      return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(color: _gold, fontSize: 18, fontWeight: FontWeight.bold)),
        if (docs.isEmpty) const Text('لا توجد سجلات.'),
        if (docs.length == 50) const Text('أول 50 سجلاً؛ يمكن إدارة أي عضو بمعرّفه أدناه.'),
        for (final doc in docs) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (doc.data()['name'] is String) Text(doc.data()['name'] as String),
          SelectableText(doc.id, textDirection: TextDirection.ltr),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final a in actions) OutlinedButton(onPressed: busy ? null : () => change(doc.id, a),
              child: Text(switch(a) {'grant'=>'موافقة','deny'=>'رفض','block'=>'إيقاف الدخول',_=>'رفع الإيقاف'})),
          ]),
        ])),
      ])));
    });
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Boss • ${widget.room}')),
    body: StreamBuilder<QuerySnapshot<_Data>>(stream: pending, builder: (context, s) {
      if (s.hasError) return _status('هذه الصفحة مخصصة للإدارة.');
      if (!s.hasData || !_confirmed(s.data!.metadata)) return _status('بانتظار التحقق من صلاحية الإدارة…');
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: ListView(
        padding: const EdgeInsets.all(16), children: [
          const Text('إدارة الاختصاص والأعضاء', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 23)),
          if (notice.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(notice)),
          if (busy) const LinearProgressIndicator(),
          section('طلبات الانضمام', pending, ['grant','deny']),
          section('قبول تلقائي حسب الاختصاص', primary, ['block','unblock']),
          section('اختصاصات إضافية معتمدة', granted, ['block']),
          section('أعضاء موقوفون عن الغرفة', blocked, ['unblock','grant']),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('إدارة عضو بالمعرّف', style: TextStyle(color: _gold, fontSize: 18)),
            TextField(controller: uidInput, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'UID')),
            Wrap(spacing: 6, children: [
              FilledButton(onPressed: busy ? null : () => change(uidInput.text.trim(),'grant'), child: const Text('منح الدخول')),
              OutlinedButton(onPressed: busy ? null : () => change(uidInput.text.trim(),'block'), child: const Text('إيقاف الدخول')),
              OutlinedButton(onPressed: busy ? null : () => change(uidInput.text.trim(),'unblock'), child: const Text('رفع الإيقاف')),
            ]),
          ]))),
        ],
      )));
    }),
  );
}
