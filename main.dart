import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'news.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyCJwkFN-Xsn2OC3cMNyElr4yIJOW-y-_44",
      authDomain: "ma-production-vip.firebaseapp.com",
      projectId: "ma-production-vip",
      storageBucket: "ma-production-vip.firebasestorage.app",
      messagingSenderId: "349108812867",
      appId: "1:349108812867:web:26bb8ddaaec30926b5e8f6",
    ),
  );
  runApp(const VIP());
}

const gold = Color(0xffe5c477);
const wine = Color(0xff710b20);
const ink = Color(0xff14090e);

class VIP extends StatelessWidget {
  const VIP({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'مشاهير العرب VIP',
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates:
          GlobalMaterialLocalizations.delegates,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: ink,
        colorScheme: const ColorScheme.dark(
          primary: gold,
          secondary: gold,
          surface: Color(0xff28131c),
        ),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  bool follow = false;
  bool like = false;
  bool booked = false;
  bool joined = false;

  final requests = <String>{};

  final sections = <String, IconData>{
    'الدعم الإعلامي': Icons.newspaper,
    'الأكاديمية الفنية': Icons.music_note,
    'الإنتاج الفني': Icons.movie_creation_outlined,
    'حملة بسمة أمل': Icons.volunteer_activism,
    'سفراء السلام': Icons.public,
    'نجم الشهر': Icons.emoji_events,
    'المهرجانات': Icons.event,
    'الامتيازات': Icons.card_giftcard,
    'السوشيل ميديا': Icons.share,
    'مجتمع الأعضاء': Icons.groups,
    'القناة التلفزيونية': Icons.tv,
    'المحادثات Chat': Icons.chat,
  };

  Widget panel(Widget child) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xff3c1320),
              Color(0xff211019),
            ],
          ),
          border: Border.all(
            color: gold.withOpacity(.35),
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );

  Widget action(String text, VoidCallback f) =>
      FilledButton(
        onPressed: f,
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
        ),
        child: Text(text),
      );

  Widget heading(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: gold,
        ),
      );

  void openAccount() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AccountPage(),
      ),
    );
  }

  void detail(String name) {
    if (name == 'المحادثات Chat') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipChat()));
      return;
    }
    if (name == 'الدعم الإعلامي') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const NewsPage(),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => Scaffold(
            appBar: AppBar(title: Text(name)),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Image.asset(
                  'assets/logo.png',
                  height: 130,
                ),
                panel(
                  Column(
                    children: [
                      Icon(
                        sections[name],
                        size: 52,
                        color: gold,
                      ),
                      heading(name),
                      const SizedBox(height: 12),
                      Text(
                        name == 'لوحة الإدارة التجريبية'
                            ? 'طلبات تجريبية محلية: ${requests.length}'
                            : name == 'المحادثات Chat'
                                ? 'المحادثات غير مفعلة بعد. التفعيل بعد تجهيز الحماية والإشراف.'
                                : 'خدمة مقترحة ضمن منصة مشاهير العرب VIP.',
                      ),
                      if (name != 'لوحة الإدارة التجريبية' &&
                          name != 'المحادثات Chat')
                        action(
                          requests.contains(name)
                              ? 'تم تسجيل الاهتمام'
                              : 'تسجيل اهتمام تجريبي',
                          () {
                            setState(() => requests.add(name));
                            update(() {});
                          },
                        ),
                    ],
                  ),
                ),
                const Text(
                  'نموذج تجريبي — لا ترسل أموالاً أو بيانات شخصية.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget tiles() => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.65,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        children: sections.entries
            .map(
              (e) => InkWell(
                onTap: () => detail(e.key),
                child: panel(
                  Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Icon(e.value, color: gold),
                      const SizedBox(height: 5),
                      Text(
                        e.key,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      );

  Widget home() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/cover.png',
              height: 310,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          heading('من كل البلدان... إنسانية واحدة'),
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.userChanges(),
            builder: (context, snapshot) {
              final user = snapshot.data;
              return panel(
                Column(
                  children: [
                    const Icon(
                      Icons.account_circle,
                      size: 45,
                      color: gold,
                    ),
                    Text(
                      user == null
                          ? 'انضم إلى مشاهير العرب VIP'
                          : 'أهلاً ${user.displayName ?? "بك"}',
                    ),
                    action(
                      user == null
                          ? 'تسجيل الدخول / إنشاء حساب'
                          : 'حسابي',
                      openAccount,
                    ),
                  ],
                ),
              );
            },
          ),
          action(
            'أخبار الموقع الرسمي',
            () => detail('الدعم الإعلامي'),
          ),
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('VIP LIVE'),
                const Text(
                  'مهرجان الفن والسلام — عرض توضيحي',
                ),
                Row(
                  children: [
                    action(
                      follow ? 'تتابع' : 'متابعة',
                      () => setState(() => follow = !follow),
                    ),
                    IconButton(
                      onPressed: () =>
                          setState(() => like = !like),
                      icon: Icon(
                        like
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: gold,
                      ),
                    ),
                    Text(like ? '1' : '0'),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(() => tab = 2),
                      child: const Text('الحفلات'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          tiles(),
        ],
      );

  Widget stars() => Column(
        children: [
          heading('عالم النجوم'),
          const Text('ملفات افتراضية للمعاينة'),
          for (final role in [
            'فنان غنائي',
            'إعلامي',
            'موسيقي',
            'ممثل',
          ])
            panel(
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(role),
                subtitle: const Text('ملف فني نموذجي'),
                trailing: const Icon(
                  Icons.star_border,
                  color: gold,
                ),
              ),
            ),
        ],
      );

  Widget live() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading('VIP LIVE'),
          panel(
            Column(
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  size: 100,
                  color: gold,
                ),
                heading('ليلة مع النجوم'),
                const Text('البث المباشر غير مفعل بعد'),
                const Text('تذكرة مقترحة: 10 دولار'),
                action(
                  booked
                      ? 'تم الحجز التجريبي'
                      : 'حجز تجريبي',
                  () => setState(() => booked = true),
                ),
                const Text('لا يوجد بث أو دفع فعلي.'),
              ],
            ),
          ),
        ],
      );

  Widget membership() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          panel(
            Column(
              children: [
                Image.asset(
                  'assets/logo.png',
                  height: 150,
                ),
                heading('عضوية VIP'),
                const Text(
                  '100 دولار سنوياً',
                  style: TextStyle(
                    fontSize: 32,
                    color: gold,
                  ),
                ),
                const Text(
                  'الدعم الإعلامي • التدريب • الإنتاج • الامتيازات',
                ),
                action(
                  'تسجيل الدخول / حسابي',
                  openAccount,
                ),
                action(
                  joined
                      ? 'تم تسجيل الاهتمام'
                      : 'طلب انتساب تجريبي',
                  () => setState(() => joined = true),
                ),
              ],
            ),
          ),
          panel(
            const Text(
              'الجمهور: مجاني\n'
              'نجم VIP: عضوية فخرية بالدعوة\n'
              'العضويات المدفوعة غير مفعلة بعد.',
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: ink,
          actions: [
            IconButton(
              icon: const Icon(
                Icons.account_circle,
                color: gold,
              ),
              tooltip: 'حسابي',
              onPressed: openAccount,
            ),
          ],
          title: Row(
            children: [
              Image.asset(
                'assets/logo.png',
                height: 48,
                width: 48,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'مشاهير العرب VIP',
                  style: TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'نسخة تجريبية • الحسابات قيد الاختبار',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 10),
              [home, stars, live, tiles, membership][tab](),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) =>
              setState(() => tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.star_outline),
              label: 'النجوم',
            ),
            NavigationDestination(
              icon: Icon(Icons.live_tv),
              label: 'لايف',
            ),
            NavigationDestination(
              icon: Icon(Icons.apps),
              label: 'الخدمات',
            ),
            NavigationDestination(
              icon: Icon(Icons.workspace_premium),
              label: 'VIP',
            ),
          ],
        ),
      );
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final username = TextEditingController();

  bool register = false;
  bool busy = false;
  bool hidePassword = true;
  String message = '';

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    username.dispose();
    super.dispose();
  }

  Future<void> perform(
    Future<void> Function() task,
  ) async {
    if (busy) return;

    setState(() {
      busy = true;
      message = '';
    });

    try {
      await task();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          message = e.code == 'weak-password'
              ? 'اختر كلمة مرور أقوى.'
              : e.code == 'invalid-email'
                  ? 'البريد الإلكتروني غير صالح.'
                  : e.code == 'too-many-requests'
                      ? 'حاول مجدداً في وقت لاحق.'
                      : 'تعذر إتمام العملية. تحقق من البيانات.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          message = 'تعذر الاتصال. حاول مجدداً.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  void submit() {
    if (email.text.trim().isEmpty ||
        password.text.isEmpty ||
        (register && (username.text.trim().isEmpty || username.text.trim().length > 80))) {
      setState(() => message = 'يرجى تعبئة جميع الخانات.');
      return;
    }

    perform(() async {
      final auth = FirebaseAuth.instance;

      if (register) {
        final result =
            await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );

        await result.user?.updateDisplayName(
          username.text.trim(),
        );

        await result.user?.sendEmailVerification();
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }

      if (mounted) password.clear();
    });
  }

  void resetPassword() {
    if (email.text.trim().isEmpty) {
      setState(() => message = 'أدخل بريدك الإلكتروني.');
      return;
    }

    perform(() async {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.text.trim(),
      );

      if (mounted) {
        setState(() {
          message = 'إذا كان الحساب موجوداً، تحقق من بريدك.';
        });
      }
    });
  }

  InputDecoration decoration(
    String label,
    IconData icon,
  ) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: gold),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ink,
        title: const Text('حسابي'),
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Image.asset(
                'assets/logo.png',
                height: 160,
              ),
              const SizedBox(height: 20),
              const Text(
                'مشاهير العرب VIP',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: gold,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'MA PRODUCTION',
                textAlign: TextAlign.center,
                style: TextStyle(color: gold),
              ),
              const SizedBox(height: 24),
              if (user != null) ...[
                const Icon(
                  Icons.account_circle,
                  size: 80,
                  color: gold,
                ),
                Text(
                  user.displayName ?? 'عضو جديد',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    color: gold,
                  ),
                ),
                Text(
                  user.email ?? '',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),
                Text(
                  user.emailVerified
                      ? 'البريد الإلكتروني مؤكد'
                      : 'يرجى تأكيد البريد الإلكتروني',
                  textAlign: TextAlign.center,
                ),
                if (!user.emailVerified) ...[
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => perform(() async {
                              await user.sendEmailVerification();
                              if (mounted) {
                                setState(() {
                                  message = 'تحقق من بريدك.';
                                });
                              }
                            }),
                    child: const Text('إرسال رسالة التأكيد'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => perform(() async {
                              await user.reload();
                              await FirebaseAuth.instance.currentUser?.getIdToken(true);
                            }),
                    child: const Text('تحديث حالة التأكيد'),
                  ),
                ],
                if (user.emailVerified)
                  MemberProfile(key: ValueKey(user.uid), user: user)
                else
                  const Text('أكد بريدك لتفعيل الملف الشخصي.'),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => perform(() async {
                            await FirebaseAuth.instance.signOut();
                            if (mounted) {
                              password.clear();
                              email.clear();
                              username.clear();
                              setState(() => register = false);
                            }
                          }),
                  child: const Text('تسجيل الخروج'),
                ),
              ] else ...[
                if (register) ...[
                  TextField(
                    controller: username,
                    decoration: decoration(
                      'اسم المستخدم',
                      Icons.person,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: decoration(
                    'البريد الإلكتروني',
                    Icons.email,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  decoration: decoration(
                    'كلمة المرور',
                    Icons.lock,
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () => setState(
                        () => hidePassword = !hidePassword,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: busy ? null : submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: ink,
                    minimumSize: const Size(0, 52),
                  ),
                  child: Text(
                    register
                        ? 'إنشاء حساب جديد'
                        : 'تسجيل الدخول',
                  ),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                            register = !register;
                            message = '';
                            password.clear();
                          }),
                  child: Text(
                    register
                        ? 'لدي حساب بالفعل'
                        : 'إنشاء حساب جديد',
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : resetPassword,
                  child: const Text('نسيت كلمة المرور؟'),
                ),
              ],
              if (busy) const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: gold),
              ),
            ],
          );
        },
      ),
    );
  }
}

class MemberProfile extends StatefulWidget {
  final User user;
  const MemberProfile({super.key, required this.user});
  @override
  State<MemberProfile> createState() => _MemberProfileState();
}

class _MemberProfileState extends State<MemberProfile> {
  late final DocumentReference<Map<String, dynamic>> ref;
  late final Future<void> ready;
  bool saving = false;
  String message = '';

  @override
  void initState() {
    super.initState();
    ref = FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
    ready = initializeProfile();
  }

  Future<void> initializeProfile() async {
    await widget.user.getIdToken(true);
    final raw = (widget.user.displayName ?? '').trim();
    final name = raw.isNotEmpty && raw.length <= 80 ? raw : 'عضو جديد';
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        transaction.set(ref, {'name': name, 'role': 'audience', 'verified': false});
      }
    });
  }

  Future<void> editName(String current) async {
    String draft = current;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اسم العرض'),
        content: TextFormField(initialValue: current, maxLength: 80,
          onChanged: (value) => draft = value,
          decoration: const InputDecoration(labelText: 'اسم العرض')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, draft.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    if (!mounted || name == null || name.isEmpty || name.length > 80) return;
    setState(() { saving = true; message = ''; });
    try {
      await ref.update({'name': name});
      await widget.user.updateDisplayName(name);
      if (mounted) setState(() => message = 'تم حفظ الاسم');
    } catch (_) {
      if (mounted) setState(() => message = 'تعذر إكمال التحديث. حاول مجدداً.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, state) {
      if (state.hasError) return const Text('تعذر تحميل الملف الشخصي. أعد فتح حسابي وتحقق من الاتصال والقواعد.');
      if (state.connectionState != ConnectionState.done) return const LinearProgressIndicator();
      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('تعذر قراءة الملف الشخصي.');
          final data = snapshot.data?.data();
          if (data == null) return const LinearProgressIndicator();
          final name = data['name'] as String? ?? 'عضو جديد';
          final role = data['role'];
          final label = role == 'vip' ? 'عضو VIP' : role == 'star' ? 'نجم' : role == 'admin' ? 'إدارة' : 'جمهور مجاني';
          return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            const Text('الملف الشخصي', style: TextStyle(color: gold, fontSize: 22)),
            Text(name),
            ChatProfileEditor(uid: widget.user.uid, initialName: name),
            Text('نوع العضوية: $label'),
            Text(data['verified'] == true ? 'الملف موثق' : 'الملف غير موثق'),
            TextButton(onPressed: saving ? null : () => editName(name), child: const Text('تعديل اسم العرض')),
            if (saving) const LinearProgressIndicator(),
            Text(message),
          ])));
        },
      );
    },
  );
}

class VipChat extends StatefulWidget {
  const VipChat({super.key});
  @override State<VipChat> createState() => _VipChatState();
}
class _VipChatState extends State<VipChat> {
  final text = TextEditingController();
  final db = FirebaseFirestore.instance;
  bool busy = false;
  @override void dispose() { text.dispose(); super.dispose(); }
  void notice(String s) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s))); }
  Future<void> run(Future<void> Function() f) async {
    try { await f(); notice('تم تنفيذ العملية'); } catch (_) { notice('تعذر تنفيذ العملية. تحقق من الصلاحيات.'); }
  }
  Future<void> send(User u) async {
    final v=text.text.trim(); if(busy || v.isEmpty || v.length>500) return;
    setState(()=>busy=true);
    await run(() async { await db.collection('chatMessages').add({'uid':u.uid,'text':v,'createdAt':FieldValue.serverTimestamp(),'hidden':false}); if(mounted && text.text.trim()==v) text.clear(); });
    if(mounted) setState(()=>busy=false);
  }
  Future<bool> confirm(String label) async => await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(label),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد'))])) ?? false;
  CollectionReference<Map<String,dynamic>> blocks(User u)=>db.collection('chatBlocks').doc(u.uid).collection('members');
  void manage(User u, bool admin) {
    Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(admin?'إدارة الشات':'الأعضاء المحجوبون')),body:ListView(children:[
      const ListTile(title:Text('البلوك الشخصي')),
      StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:blocks(u).snapshots(),builder:(c,s)=>Column(children:[for(final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) ListTile(title:Text('عضو محجوب ${d.id.length > 6 ? d.id.substring(0,6) : d.id}'),trailing:TextButton(onPressed:()=>run(()=>d.reference.delete()),child:const Text('فك البلوك')))])),
      if(admin) ...[
        const ListTile(title:Text('الحظر والكتم')),
        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('chatSanctions').snapshots(),builder:(c,s)=>Column(children:[for(final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) ListTile(title:Text(d.data()['mode']=='ban'?'محظور':'مكتوم'),subtitle:Text(d.id),trailing:TextButton(onPressed:()=>run(()=>d.reference.delete()),child:const Text('إلغاء العقوبة')))])),
        const ListTile(title:Text('البلاغات')),
        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collectionGroup('reports').limit(50).snapshots(),builder:(c,s)=>Column(children:[if(s.hasError) const Text('تعذر تحميل البلاغات'),for(final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) ListTile(title:const Text('بلاغ عن رسالة'),subtitle:Text(d.reference.parent.parent?.id ?? ''),onTap:()=>run(() async { final id=d.reference.parent.parent!.id; final msg=await db.collection('chatMessages').doc(id).get(); if(!mounted)return; await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('مراجعة البلاغ'),content:Text(msg.data()?['text'] as String? ?? 'الرسالة غير متاحة'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))])); }))]))
      ]
    ]))));
  }
  Widget room(User u,bool admin,bool muted) => Column(children:[
    ListTile(title:const Text('غرفة اختبار مغلقة'),subtitle:const Text('لا تشارك معلومات شخصية'),trailing:IconButton(icon:const Icon(Icons.settings,color:gold),onPressed:()=>manage(u,admin))),
    Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:blocks(u).snapshots(),builder:(c,b){
      if(b.hasError)return const Center(child:Text('تعذر تحميل البلوك'));
      if(!b.hasData)return const Center(child:CircularProgressIndicator());
      final blocked=b.data!.docs.map((d)=>d.id).toSet();
      final query=admin?db.collection('chatMessages').orderBy('createdAt',descending:true).limit(50):db.collection('chatMessages').where('hidden',isEqualTo:false).orderBy('createdAt',descending:true).limit(50);
      return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:query.snapshots(),builder:(c,s){
        if(s.hasError)return const Center(child:Text('تعذر تحميل الرسائل. تحقق من القواعد والفهرس.'));
        if(!s.hasData)return const Center(child:CircularProgressIndicator());
        final docs=s.data!.docs.where((d)=>!blocked.contains(d.data()['uid'])).toList();
        return ListView.builder(reverse:true,itemCount:docs.length,itemBuilder:(c,i){final d=docs[i];final a=d.data();final uid=a['uid'] as String;final mine=uid==u.uid;final hidden=a['hidden']==true;
          return Card(color:mine?wine:const Color(0xff28131c),child:ListTile(title:ChatIdentity(uid: uid, mine: mine),subtitle:Text('${hidden?'[مخفية] ':''}${a['text']}'),trailing:PopupMenuButton<String>(onSelected:(v) async {
            if(v=='report') await run(() async {await db.collection('chatReports').doc(d.id).collection('reports').doc(u.uid).set({'createdAt':FieldValue.serverTimestamp()});});
            if(v=='block') await run(()=>blocks(u).doc(uid).set({'blocked':true}));
            if(v=='hide') await run(()=>d.reference.update({'hidden':!hidden}));
            if(v=='delete' && await confirm('حذف الرسالة نهائياً؟')) await run(()=>d.reference.delete());
            if((v=='ban'||v=='mute') && await confirm('تأكيد العقوبة؟')) await run(()=>db.collection('chatSanctions').doc(uid).set({'mode':v}));
          },itemBuilder:(_)=>[if(!mine) ...[const PopupMenuItem(value:'report',child:Text('إبلاغ')),const PopupMenuItem(value:'block',child:Text('بلوك شخصي'))],if(admin)...[PopupMenuItem(value:'hide',child:Text(hidden?'إظهار للجميع':'إخفاء عن الجميع')),const PopupMenuItem(value:'delete',child:Text('حذف للجميع')),if(!mine)...[const PopupMenuItem(value:'ban',child:Text('حظر العضو')),const PopupMenuItem(value:'mute',child:Text('كتم العضو'))]]])));
        });
      });
    })),
    if(muted) const Text('تم إيقاف إرسال الرسائل') else ...[
      Wrap(children:['😀','❤️','👏','😂','🌹','🎵','👍'].map((e)=>TextButton(onPressed:(){if(text.text.length+e.length<=500)text.text+=e;},child:Text(e))).toList()),
      SafeArea(top:false,child:Row(children:[Expanded(child:TextField(controller:text,maxLength:500,decoration:const InputDecoration(hintText:'اكتب رسالة'))),IconButton(onPressed:busy?null:()=>send(u),icon:const Icon(Icons.send,color:gold))]))
    ]
  ]);
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('VIP CHAT • V1.6')),body:StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(c,a){
    final u=a.data;if(u==null||!u.emailVerified)return const Center(child:Text('سجل الدخول وأكد بريدك'));
    return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('chatAccess').doc(u.uid).snapshots(),builder:(c,x){
      if(x.hasError)return const Center(child:Text('تعذر التحقق من الدخول'));
      if(!x.hasData)return const Center(child:CircularProgressIndicator());
      if(x.data!.data()?['enabled']!=true)return const Center(child:Text('الغرفة مغلقة'));
      return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('chatAdmins').doc(u.uid).snapshots(),builder:(c,m){
        if(m.hasError)return const Center(child:Text('تعذر التحقق من الإدارة'));
        if(!m.hasData)return const Center(child:CircularProgressIndicator());
        final admin=m.data!.data()?['enabled']==true;
        return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('chatSanctions').doc(u.uid).snapshots(),builder:(c,t){
          if(t.hasError)return const Center(child:Text('تعذر التحقق من الحظر'));
          if(!t.hasData)return const Center(child:CircularProgressIndicator());
          final mode=t.data!.data()?['mode'];if(mode=='ban')return const Center(child:Text('تم حظرك من الشات'));
          return room(u,admin,mode=='mute');
        });
      });
    });
  }));
}

DocumentReference<Map<String,dynamic>> chatProfile(String uid) =>
    FirebaseFirestore.instance.collection('chatProfiles').doc(uid);

Widget profileAvatar(dynamic photo) {
  if (photo is String && photo.isNotEmpty && photo.length <= 40000) {
    try {
      return ClipOval(child: Image.memory(base64Decode(photo), width: 44,
        height: 44, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
        Image.asset('assets/logo.png', width: 44, height: 44)));
    } catch (_) {}
  }
  return ClipOval(child: Image.asset('assets/logo.png', width: 44, height: 44));
}

class ChatIdentity extends StatelessWidget {
  final String uid;
  final bool mine;
  const ChatIdentity({super.key, required this.uid, this.mine = false});
  @override Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream: chatProfile(uid).snapshots(), builder: (context, snapshot) {
      final data = snapshot.hasError ? null : snapshot.data?.data();
      return Row(children: [profileAvatar(data?['photo']), const SizedBox(width: 8),
        Expanded(child: Text(mine ? 'أنا' : (data?['name'] as String? ?? 'عضو'),
          style: const TextStyle(color: gold), overflow: TextOverflow.ellipsis))]);
    });
}

class ChatProfileEditor extends StatefulWidget {
  final String uid, initialName;
  const ChatProfileEditor({super.key, required this.uid, required this.initialName});
  @override State<ChatProfileEditor> createState() => _ChatProfileEditorState();
}
class _ChatProfileEditorState extends State<ChatProfileEditor> {
  bool busy = false;
  String status = '';
  Future<void> save(String name, String photo) async {
    await chatProfile(widget.uid).set({'name': name, 'photo': photo});
  }
  Future<void> edit(Map<String,dynamic>? data, String action) async {
    if (busy) return;
    setState(() { busy = true; status = ''; });
    try {
      var name = data?['name'] as String? ?? 'عضو';
      var photo = data?['photo'] as String? ?? '';
      if (action == 'name') {
        var draft = name;
        final result = await showDialog<String>(context: context, builder: (c) => AlertDialog(
          title: const Text('اسم مستعار للشات'), content: TextFormField(initialValue: name,
          maxLength: 80, onChanged: (v) => draft = v), actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, draft.trim()), child: const Text('حفظ'))]));
        if (result == null || result.isEmpty || result.length > 80) return;
        name = result;
      } else if (action == 'photo') {
        final consent = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
          title: const Text('خصوصية الصورة'), content: const Text('اختر صورة رمزية لا تكشف هويتك أو معلوماتك الشخصية. أعضاء الغرفة يمكنهم حفظ الصورة.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c,true), child: const Text('متابعة'))]));
        if (consent != true) return;
        final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
        if (file == null) return;
        if (await file.length() > 5000000) throw Exception('size');
        final decoded = img.decodeImage(await file.readAsBytes());
        if (decoded == null) throw Exception('image');
        final resized = img.copyResizeCropSquare(decoded, size: 128);
        final clean = img.Image(width: 128, height: 128);
        img.compositeImage(clean, resized);
        photo = base64Encode(img.encodeJpg(clean, quality: 65));
        if (photo.length > 40000) throw Exception('size');
      } else if (action == 'remove') { photo = ''; }
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
      await save(name, photo);
      if (mounted) setState(() => status = 'تم الحفظ');
    } catch (_) {
      if (mounted) setState(() => status = 'تعذر الحفظ. تحقق من الصورة والصلاحيات.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream: chatProfile(widget.uid).snapshots(), builder: (c,s) {
      if (s.hasError) return const Text('ملف الشات متاح للأعضاء المصرح لهم فقط');
      if (!s.hasData) return const LinearProgressIndicator();
      final data = s.data!.data();
      return Column(children: [const Text('ملف الشات المغلق'), profileAvatar(data?['photo']),
        Text(data?['name'] as String? ?? 'لم يتم إعداد اسم الشات'),
        Wrap(children: [TextButton(onPressed: busy ? null : () => edit(data,'name'), child: const Text('اسم الشات')),
          TextButton(onPressed: busy ? null : () => edit(data,'photo'), child: const Text('اختيار صورة رمزية')),
          TextButton(onPressed: busy ? null : () => edit(data,'remove'), child: const Text('حذف الصورة'))]),
        if (busy) const LinearProgressIndicator(), Text(status)]);
    });
}
