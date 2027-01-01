import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'vip_aurora_luxury.dart';

enum VipAudienceActivityKind { follow, like }

class VipAudienceActivityEvent {
  final String memberUid;
  final VipAudienceActivityKind kind;
  final DateTime createdAt;
  const VipAudienceActivityEvent(this.memberUid, this.kind, this.createdAt);
  String get key => '${kind.name}:$memberUid';
}

/// Merge current incoming edges, not a permanent notification history.
/// The caller supplies bounded, server-confirmed snapshots.
List<VipAudienceActivityEvent> vipAudienceActivityEvents(
  Iterable<VipAudienceActivityEvent> events, {
  VipAudienceActivityKind? kind,
}) {
  final byKey = <String, VipAudienceActivityEvent>{};
  for (final event in events) {
    if (event.memberUid.isEmpty || (kind != null && event.kind != kind)) continue;
    final previous = byKey[event.key];
    if (previous == null || event.createdAt.isAfter(previous.createdAt)) {
      byKey[event.key] = event;
    }
  }
  return byKey.values.toList()
    ..sort((a, b) {
      final recent = b.createdAt.compareTo(a.createdAt);
      return recent == 0 ? a.key.compareTo(b.key) : recent;
    });
}

typedef _Data = Map<String, dynamic>;
typedef _Query = QuerySnapshot<_Data>;
typedef _Doc = DocumentSnapshot<_Data>;
const _activityLimit = 20;
bool _confirmed(SnapshotMetadata metadata) =>
    !metadata.isFromCache && !metadata.hasPendingWrites;
bool _currentViewer(String uid) {
  final user = FirebaseAuth.instance.currentUser;
  return user?.uid == uid && user?.emailVerified == true;
}
Widget _notice(String message) => Center(
    child: Padding(padding: const EdgeInsets.all(20),
      child: Text(message, textAlign: TextAlign.center)));

/// Mounted only inside Update 36's active ordinary-audience gate.
/// Reads existing incoming edges. No new Firestore collections or writes.
class VipAudienceActivity extends StatefulWidget {
  final String viewer;
  final void Function(BuildContext, String) onOpenMember;
  const VipAudienceActivity({super.key, required this.viewer,
    required this.onOpenMember});

  @override
  State<VipAudienceActivity> createState() => _VipAudienceActivityState();
}

class _VipAudienceActivityState extends State<VipAudienceActivity> {
  VipAudienceActivityKind? selected;
  Stream<_Query> _incoming(String kind) => FirebaseFirestore.instance
      .collection('vipAudienceSocialV1')
      .doc(widget.viewer)
      .collection(kind)
      .orderBy('createdAt', descending: true)
      .limit(_activityLimit)
      .snapshots(includeMetadataChanges: true);

  late final _followers = _incoming('followers');
  late final _likes = _incoming('likes');

  Iterable<VipAudienceActivityEvent> _events(
      _Query snapshot, VipAudienceActivityKind kind) sync* {
    for (final document in snapshot.docs) {
      final timestamp = document.data()['createdAt'];
      if (timestamp is Timestamp && document.id != widget.viewer) {
        yield VipAudienceActivityEvent(document.id, kind, timestamp.toDate());
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, user) {
        if (user.data?.uid != widget.viewer || user.data?.emailVerified != true) {
          return _notice('نشاط الجمهور غير متاح لهذا الحساب.');
        }
        return StreamBuilder<_Query>(
          stream: _followers,
          builder: (context, followers) => StreamBuilder<_Query>(
            stream: _likes,
            builder: (context, likes) {
              if (followers.hasError || likes.hasError) {
                return _notice('تعذّر تأكيد النشاط أو لم تعد الصلاحية متاحة.');
              }
              if (!followers.hasData || !likes.hasData ||
                  !_confirmed(followers.data!.metadata) ||
                  !_confirmed(likes.data!.metadata)) {
                return const Center(child: CircularProgressIndicator());
              }
              final events = vipAudienceActivityEvents([
                ..._events(followers.data!, VipAudienceActivityKind.follow),
                ..._events(likes.data!, VipAudienceActivityKind.like),
              ], kind: selected);
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('آخر نشاط لحسابك', style: Theme.of(context)
                          .textTheme.titleLarge?.copyWith(
                          color: VipAuroraLuxury.gold, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('آخر 20 متابعة و20 إعجابًا حاليًا، وليس سجلًا دائمًا.'),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        _filter('الكل', null),
                        _filter('المتابعات', VipAudienceActivityKind.follow),
                        _filter('الإعجابات', VipAudienceActivityKind.like),
                      ]),
                    ]),
                ),
                Expanded(child: events.isEmpty
                  ? _notice('لا توجد تفاعلات حالية في هذه القائمة.')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      itemCount: events.length,
                      itemBuilder: (context, index) => _ActivityTile(
                        key: ValueKey(events[index].key),
                        viewer: widget.viewer,
                        event: events[index],
                        onOpenMember: widget.onOpenMember,
                      ),
                    )),
                const Padding(padding: EdgeInsets.fromLTRB(12, 4, 12, 10),
                  child: Text('تظهر ملفات أعضاء الجمهور المؤهلين فقط.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12))),
              ]);
            },
          ),
        );
      });

  Widget _filter(String label, VipAudienceActivityKind? kind) => ChoiceChip(
    label: Text(label),
    selected: selected == kind,
    onSelected: (_) => setState(() => selected = kind),
  );
}

class _ActivityTile extends StatefulWidget {
  final String viewer;
  final VipAudienceActivityEvent event;
  final void Function(BuildContext, String) onOpenMember;
  const _ActivityTile({super.key, required this.viewer, required this.event,
    required this.onOpenMember});
  @override State<_ActivityTile> createState() => _ActivityTileState();
}

class _ActivityTileState extends State<_ActivityTile> {
  // The existing Update 36 rules re-check both endpoints before resolving
  // a display name. Never render an edge UID or an unavailable/cached name.
  late final Stream<_Doc> _profile = FirebaseFirestore.instance
      .collection('vipAudienceMembersV1').doc(widget.event.memberUid)
      .snapshots(includeMetadataChanges: true);

  @override Widget build(BuildContext context) => StreamBuilder<_Doc>(
    stream: _profile,
    builder: (context, profile) {
      if (!_currentViewer(widget.viewer) || profile.hasError ||
          !profile.hasData || !_confirmed(profile.data!.metadata) ||
          profile.data!.data()?['active'] != true) {
        return const SizedBox.shrink();
      }
      final name = profile.data!.data()?['displayName'];
      if (name is! String || name.trim().isEmpty) return const SizedBox.shrink();
      final follow = widget.event.kind == VipAudienceActivityKind.follow;
      final local = widget.event.createdAt.toLocal();
      final localization = MaterialLocalizations.of(context);
      return Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: VipAuroraLuxury.gold.withOpacity(.12),
            child: Icon(follow ? Icons.person_add_alt_1 : Icons.favorite,
                color: follow ? VipAuroraLuxury.gold : VipAuroraLuxury.red)),
          title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${follow ? 'يتابع حسابك' : 'أعجب بملفك'}\n'
              '${localization.formatShortDate(local)} • '
              '${localization.formatTimeOfDay(TimeOfDay.fromDateTime(local))}'),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            if (_currentViewer(widget.viewer)) {
              widget.onOpenMember(context, widget.event.memberUid);
            }
          },
        ),
      );
    },
  );
}
