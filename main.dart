import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart' hide Source;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:record/record.dart';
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
        scaffoldBackgroundColor: const Color(0xff10070c),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xff310914), foregroundColor: gold, centerTitle: true),
        navigationBarTheme: const NavigationBarThemeData(backgroundColor:Color(0xff250b14),indicatorColor:Color(0xff8e1531)),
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
              Color(0xff661329),
              Color(0xff2a0b17),
              Color(0xff16090f),
            ],
          ),
          border: Border.all(
            color: gold.withOpacity(.65),
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xffd51c40).withOpacity(.18), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        child: child,
      );

  Widget action(String text, VoidCallback f) =>
      FilledButton(
        onPressed: f,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xffa91938),
          foregroundColor: Colors.white,
          side: const BorderSide(color: gold),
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

  Widget jewel(IconData icon, String label, VoidCallback tap) => InkWell(
    borderRadius: BorderRadius.circular(18), onTap: tap,
    child: Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xff5a1929), Color(0xff211018), Color(0xff10070c)]),
      border: Border.all(color: gold.withOpacity(.48)),
      boxShadow: [BoxShadow(color: const Color(0xffb21b3c).withOpacity(.22), blurRadius: 12)]),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xff754329), Color(0xff30101a)]),
          border: Border.all(color: gold.withOpacity(.55))), child: Icon(icon, color: gold, size: 25)),
        const SizedBox(height: 6), Flexible(child: Text(label, textAlign: TextAlign.center,
          maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.white))) ])));

  Widget sectionTitle(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [heading(title), Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12))]));

  Widget tiles() => GridView.count(crossAxisCount: 2, shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.45,
    crossAxisSpacing: 10, mainAxisSpacing: 10,
    children: sections.entries.map((e) => jewel(e.value, e.key, () => detail(e.key))).toList());

  Widget shortcut(IconData icon, String label, VoidCallback tap) => Expanded(child: InkWell(
    onTap: tap, borderRadius: BorderRadius.circular(16), child: Padding(padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(children: [Container(width: 46, height: 46, decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xff80502e), Color(0xff451322), Color(0xff180b13)]),
      border: Border.all(color: gold.withOpacity(.7)), boxShadow: const [BoxShadow(color: Color(0x55ed3455), blurRadius: 12)]),
      child: Icon(icon, color: gold, size: 23)), const SizedBox(height: 5), Text(label, textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 10, color: Colors.white70))]))));

  Widget home() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Stack(children: [
      SizedBox(width: double.infinity, child: Image.asset('assets/cover.png', fit: BoxFit.fitWidth)),
      Positioned.fill(child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0x330b0509), Colors.transparent, const Color(0xff10070c)], stops: const [0,.67,1]))))),
      Positioned(bottom: 8, left: 12, right: 12, child: Row(children: [
        const Expanded(child: Text('من كل البلدان... إنسانية واحدة', style: TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.bold))),
        Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(border: Border.all(color: gold), borderRadius: BorderRadius.circular(20), color: ink), child: const Text('VIP', style: TextStyle(color: gold, fontSize: 10))) ]))]),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [shortcut(Icons.chat_bubble_outline,'المحادثات',()=>detail('المحادثات Chat')), shortcut(Icons.newspaper,'الأخبار',()=>detail('الدعم الإعلامي')), shortcut(Icons.star_outline,'النجوم',()=>setState(()=>tab=1)), shortcut(Icons.live_tv,'اللايف',()=>setState(()=>tab=2)), shortcut(Icons.event,'الحفلات',()=>setState(()=>tab=2)), shortcut(Icons.workspace_premium,'VIP',()=>setState(()=>tab=4))]),
      const SizedBox(height: 12),
      Row(children: [const Icon(Icons.auto_awesome,color:gold,size:19), const SizedBox(width:6), const Expanded(child: Text('على المسرح',style:TextStyle(color:gold,fontSize:19,fontWeight:FontWeight.bold))), TextButton(onPressed:()=>setState(()=>tab=2),child:const Text('عرض الكل'))]),
      InkWell(onTap:()=>setState(()=>tab=2), borderRadius:BorderRadius.circular(18), child: Container(height:120, decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),border:Border.all(color:gold.withOpacity(.6))), child:ClipRRect(borderRadius:BorderRadius.circular(17),child:Stack(fit:StackFit.expand,children:[
        Image.asset('assets/cover.png',fit:BoxFit.cover,alignment:Alignment.bottomCenter), const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0x3310070c),Color(0xf510070c)]))),
        const Positioned(right:12,top:12,bottom:12,left:58,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text('VIP LIVE  •  عرض توضيحي',style:TextStyle(color:gold,fontSize:11)),Text('مهرجان الفن والسلام',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),Text('الرعاية والبث قيد التطوير',style:TextStyle(fontSize:11,color:Colors.white70))])),
        const Positioned(left:12,top:43,child:Icon(Icons.play_circle_outline,color:gold,size:36))])))),
      Row(children:[const Expanded(child:Text('عالم النجوم',style:TextStyle(color:gold,fontSize:19,fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('عرض الكل'))]),
      Row(children:[for(final item in ['غناء','إعلام','موسيقى','تمثيل']) Expanded(child:InkWell(onTap:()=>setState(()=>tab=1),child:Column(children:[Container(padding:const EdgeInsets.all(3),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:gold),boxShadow:const [BoxShadow(color:Color(0x66ad2345),blurRadius:12)]),child:const CircleAvatar(radius:23,backgroundColor:Color(0xff35101d),child:Icon(Icons.person_outline,color:gold))),const SizedBox(height:4),Text(item,style:const TextStyle(fontSize:11)),const Text('نموذج',style:TextStyle(fontSize:9,color:Colors.white54))])))]),
      const SizedBox(height:14),
      InkWell(onTap:()=>setState(()=>tab=2),child:panel(const Row(children:[Icon(Icons.calendar_month,color:gold,size:30),SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('الجولات والحفلات',style:TextStyle(color:gold,fontWeight:FontWeight.bold)),Text('المواعيد والرعاة بعد الاعتماد الرسمي',style:TextStyle(fontSize:11))])),Icon(Icons.chevron_left,color:gold)]))),
      sectionTitle('خدماتنا','MA PRODUCTION'),tiles(),
      const Center(child:Text('AURORA LUXURY • V2.0.2 تجريبي',style:TextStyle(fontSize:10,color:Colors.white54)))
    ]))
  ]);

  Widget stars() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    sectionTitle('عالم النجوم', 'ملفات افتراضية للمعاينة'),
    GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: .95, crossAxisSpacing: 10, mainAxisSpacing: 10, children: [
      for (final role in ['فنان غنائي', 'إعلامي', 'موسيقي', 'ممثل'])
        panel(Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 2)),
            child: const CircleAvatar(radius: 27, backgroundColor: Color(0xff39101e), child: Icon(Icons.person, color: gold, size: 32))),
          const SizedBox(height: 8), Text(role, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
          const Text('ملف نموذجي', style: TextStyle(fontSize: 11, color: Colors.white60))]))])]);

  Widget live() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    sectionTitle('VIP LIVE & TOURS', 'الحفلات والجولات الفنية'),
    panel(Column(children: [const Icon(Icons.play_circle_outline, size: 72, color: gold), heading('ليلة مع النجوم'),
      const Text('عرض توضيحي • البث غير مفعل'), const SizedBox(height: 10),
      action(booked ? 'تم الحجز التجريبي' : 'حجز تجريبي', () => setState(() => booked = true)),
      const Text('لا يوجد بث أو دفع فعلي.') ])),
    panel(Column(children: [const Icon(Icons.handshake_outlined, color: gold, size: 36), heading('الرعاة الرسميون'),
      const Text('مساحة مخصصة لشعار راعي البث بعد اعتماد الرعاية رسمياً.', textAlign: TextAlign.center)])),
    panel(Column(children: [const Icon(Icons.calendar_month, color: gold, size: 36), heading('الجولات القادمة'),
      const Text('لم تُعلن مواعيد مؤكدة بعد.')]))]);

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
          backgroundColor: const Color(0xff250b14),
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
                height: 38,
                width: 38,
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
        body: DecoratedBox(decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment.topRight,radius:1.25,colors:[Color(0xff481020),Color(0xff10070c),Color(0xff090609)])), child: SafeArea(
          child: ListView(key: ValueKey(tab), padding: EdgeInsets.all(tab==0?0:12), children: [
            if(tab!=0) const Text('AURORA LUXURY • V2.0.2 تجريبي',style:TextStyle(color:Colors.white54,fontSize:11)),
            [home,stars,live,tiles,membership][tab](),
          ]))),
        bottomNavigationBar: SafeArea(top:false,child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:7),decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff32101e),Color(0xff10070c)]),border:Border(top:BorderSide(color:Color(0xff987040)))),child:Row(children:[
          for(var i=0;i<5;i++) Expanded(child:InkWell(onTap:()=>setState(()=>tab=i),borderRadius:BorderRadius.circular(15),child:Column(mainAxisSize:MainAxisSize.min,children:[
            Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),gradient:tab==i?const LinearGradient(colors:[Color(0xffa52340),Color(0xff4b1325)]):null,border:tab==i?Border.all(color:gold.withOpacity(.65)):null),child:Icon([Icons.home_outlined,Icons.star_outline,Icons.live_tv,Icons.apps,Icons.workspace_premium][i],color:tab==i?gold:Colors.white70,size:23)),
            const SizedBox(height:3),Text(['الرئيسية','النجوم','لايف','الخدمات','VIP'][i],style:TextStyle(fontSize:10,color:tab==i?gold:Colors.white70))])))
        ]))),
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
  bool rememberMe = false;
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
          message = e.code == 'network-request-failed'
              ? 'تعذر الاتصال بالإنترنت. تحقق من الشبكة.'
              : e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found'
                  ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
                  : e.code == 'weak-password'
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
      if (kIsWeb) {
        await auth.setPersistence(rememberMe ? Persistence.LOCAL : Persistence.SESSION);
      }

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

      TextInput.finishAutofillContext(shouldSave: true);
      if (mounted) { password.clear(); setState(() => hidePassword = true); }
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
                AutofillGroup(onDisposeAction: AutofillContextAction.cancel, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  decoration: decoration(
                    'البريد الإلكتروني',
                    Icons.email,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: password,
                  autofillHints: [register ? AutofillHints.newPassword : AutofillHints.password],
                  autocorrect: false,
                  enableSuggestions: false,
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
                if (kIsWeb) CheckboxListTile(
                  value: rememberMe,
                  onChanged: busy ? null : (v) => setState(() => rememberMe = v ?? false),
                  title: const Text("تذكّر تسجيل دخولي – Remember Me"),
                  subtitle: const Text("على جهازك الشخصي فقط"),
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
                            hidePassword = true;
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
                ])),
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
  String? replyId;
  int chatTheme = 0;
  static const palettes = <List<Color>>[
    [Color(0xff180910), Color(0xff38101d), Color(0xffa91c3c)],
    [Color(0xff101116), Color(0xff272932), Color(0xff65512b)],
    [Color(0xff101528), Color(0xff252d49), Color(0xff5143a0)],
    [Color(0xff09201e), Color(0xff173733), Color(0xff21665c)],
    [Color(0xff24101d), Color(0xff392536), Color(0xff793653)],
  ];
  void themePicker() {
    showModalBottomSheet<void>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      const ListTile(title:Text('VIP THEMES'),subtitle:Text('اختر مظهر المحادثة')),
      for(var i=0;i<palettes.length;i++) ListTile(leading:CircleAvatar(backgroundColor:palettes[i][2]),title:Text(['Aurora Red','Midnight Gold','Neon Violet','Emerald Glass','Rose Cinema'][i]),trailing:chatTheme==i?const Icon(Icons.check,color:gold):null,onTap:(){setState(()=>chatTheme=i);Navigator.pop(ctx);}),
    ])));
  }

  static const stickers = <String, String>{'👑 VIP':'👑 VIP','⭐ نجم':'⭐ نجم','🏆 مبروك':'🏆 مبروك','🌹 تحية':'🌹 تحية','👏 برافو':'👏 برافو','🕊️ سلام':'🕊️ سلام'};
  Future<void> stickerPicker(User u) async {
    final ref = db.collection('chatStickerFavorites').doc(u.uid);
    final chosen = await showModalBottomSheet<String>(context:context,builder:(ctx)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:ref.snapshots(),builder:(c,s){
      final favorites = s.data?.data() ?? <String,dynamic>{};
      final keys = stickers.keys.toList()..sort((a,b)=>(favorites[b]==true?1:0).compareTo(favorites[a]==true?1:0));
      return SafeArea(child:ListView(shrinkWrap:true,children:[const ListTile(title:Text('VIP STICKERS',style:TextStyle(color:gold))),if(s.hasError) const Text('تعذر تحميل المفضلة'),for(final k in keys) ListTile(title:Text(k,style:const TextStyle(color:gold,fontSize:25)),onTap:()=>Navigator.pop(ctx,k),trailing:IconButton(icon:Icon(favorites[k]==true?Icons.star:Icons.star_border,color:gold),onPressed:()=>run(()=>ref.set({k:favorites[k]!=true},SetOptions(merge:true)))))]));
    }));
    if(!mounted || chosen==null || busy || FirebaseAuth.instance.currentUser?.uid!=u.uid)return;
    setState(()=>busy=true);
    await run(() async {await db.collection('chatMessages').add({'uid':u.uid,'text':chosen,'createdAt':FieldValue.serverTimestamp(),'hidden':false,if(replyId!=null)'replyTo':replyId});if(mounted)setState(()=>replyId=null);await playTone('send');});
    if(mounted)setState(()=>busy=false);
  }
  Widget stickerBody(String value,bool hidden) => stickers.containsKey(value) ? Container(margin:const EdgeInsets.symmetric(vertical:6),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:wine,border:Border.all(color:gold),borderRadius:BorderRadius.circular(18)),child:Text('${hidden?'[مخفية] ':''}$value',style:const TextStyle(fontSize:28,color:gold,fontWeight:FontWeight.bold))) : Text('${hidden?'[مخفية] ':''}$value');
  Future<void> voicePicker(User u) async {
    if (busy) return;
    setState(()=>busy=true);
    try {
      final audio = await showDialog<Uint8List>(context:context,
        barrierDismissible:false, builder:(_)=>const VipVoiceDraft());
      if (!mounted || audio==null || FirebaseAuth.instance.currentUser?.uid!=u.uid) return;
      final ref=db.collection('chatMessages').doc();
      final batch=db.batch();
      batch.set(ref,{'uid':u.uid,'text':'🎙️ رسالة صوتية','kind':'voice',
        'createdAt':FieldValue.serverTimestamp(),'hidden':false,
        if(replyId!=null)'replyTo':replyId});
      batch.set(ref.collection('voice').doc('audio'),{'audio':base64Encode(audio)});
      await batch.commit();
      if(mounted) {setState(()=>replyId=null); notice('تم إرسال التسجيل');}
    } catch (_) {notice('تعذر إرسال التسجيل');}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> playVoice(String id) async {
    try {
      final doc=await db.collection('chatMessages').doc(id).collection('voice').doc('audio').get(const GetOptions(source:Source.server));
      final audio=doc.data()?['audio'];
      if(!mounted || audio is! String || audio.length>430000)return;
      await player.stop();
      await player.play(BytesSource(base64Decode(audio),mimeType:'audio/wav'));
    } catch (_) {notice('التسجيل غير متاح');}
  }
  bool busy = false;
  final player = AudioPlayer();
  bool soundEnabled = false;
  String receiveTone = 'receive';
  Set<String>? seenMessages;
  Future<void> playTone(String tone) async {
    if (!soundEnabled || !mounted) return;
    try { await player.stop(); await player.play(BytesSource(base64Decode(vipTones[tone]! ), mimeType: 'audio/wav')); } catch (_) { if (mounted) notice('تعذر تشغيل الصوت'); }
  }
  void soundSettings() {
    showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('إعدادات الصوت'), content: Column(mainAxisSize: MainAxisSize.min, children: [
        SwitchListTile(title: const Text('تشغيل الأصوات'), value: soundEnabled, onChanged: (v) { setState(() => soundEnabled = v); update(() {}); if (!v) player.stop(); }),
        DropdownButton<String>(value: receiveTone, items: const [DropdownMenuItem(value:'receive', child:Text('رنّة الرسائل')), DropdownMenuItem(value:'vip', child:Text('رنّة VIP'))], onChanged: (v) { if(v != null) { setState(() => receiveTone = v); update(() {}); } }),
        TextButton(onPressed: soundEnabled ? () => playTone(receiveTone) : null, child: const Text('معاينة الاستقبال')),
        TextButton(onPressed: soundEnabled ? () => playTone('send') : null, child: const Text('معاينة الإرسال')),
      ]), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))])));
  }
  @override void dispose() { player.dispose(); text.dispose(); super.dispose(); }
  void notice(String s) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s))); }
  Future<void> run(Future<void> Function() f) async {
    try { await f(); notice('تم تنفيذ العملية'); } catch (_) { notice('تعذر تنفيذ العملية. تحقق من الصلاحيات.'); }
  }
  Future<void> send(User u) async {
    final v=text.text.trim(); if(busy || v.isEmpty || v.length>500) return;
    setState(()=>busy=true);
    await run(() async { await db.collection('chatMessages').add({'uid':u.uid,'text':v,'createdAt':FieldValue.serverTimestamp(),'hidden':false, if(replyId != null) 'replyTo':replyId}); if(mounted && text.text.trim()==v) { text.clear(); setState(()=>replyId=null); } await playTone('send'); });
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
        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collectionGroup('reports').limit(50).snapshots(),builder:(c,s)=>Column(children:[if(s.hasError) const Text('تعذر تحميل البلاغات'),for(final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) ListTile(title:const Text('بلاغ عن رسالة'),subtitle:Text(d.reference.parent.parent?.id ?? ''),onTap:()=>run(() async { final id=d.reference.parent.parent!.id; final msg=await db.collection('chatMessages').doc(id).get(); if(!mounted)return; await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('مراجعة البلاغ'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text(msg.data()?['text'] as String? ?? 'الرسالة غير متاحة'),if(msg.data()?['kind']=='voice') TextButton(onPressed:()=>playVoice(id),child:const Text('استماع للتسجيل'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))])); }))]))
      ]
    ]))));
  }
  Widget referencedMessage(String id, Set<String> blocked, String label) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:db.collection('chatMessages').doc(id).snapshots(),builder:(c,s){
      final a=s.data?.data();
      return Text('$label: ${s.hasError || a==null || a['hidden']==true || blocked.contains(a['uid']) ? 'رسالة غير متاحة' : a['text']}',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:gold,fontSize:12));
    });
  Widget reactions(String id) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('chatMessages').doc(id).collection('reactions').limit(100).snapshots(),builder:(c,s){
    final counts=<String,int>{};
    for(final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) { final e=d.data()['emoji']; if(e is String) counts[e]=(counts[e]??0)+1; }
    return Text(counts.entries.map((e)=>'${e.key} ${e.value}').join('  '));
  });
  String messageTime(dynamic t) { if(t is! Timestamp)return ''; final d=t.toDate().toLocal(); return '${d.day}/${d.month}/${d.year} • ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}'; }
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
        if (!s.data!.metadata.isFromCache) {
          final ids = docs.map((d) => d.id).toSet();
          final previous = seenMessages;
          seenMessages = ids;
          if (previous != null && docs.any((d) => !previous.contains(d.id) && d.data()['uid'] != u.uid && d.data()['hidden'] != true && d.data()['createdAt'] is Timestamp && DateTime.now().difference((d.data()['createdAt'] as Timestamp).toDate()).abs() < const Duration(seconds: 15))) {
            WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && ModalRoute.of(context)?.isCurrent == true) playTone(receiveTone); });
          }
        }
        return Column(children:[StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('chatMeta').doc('pin').snapshots(),builder:(c,p){final id=p.data?.data()?['messageId']; if(p.hasError || id is! String)return const SizedBox.shrink(); return ListTile(leading:const Icon(Icons.push_pin,color:gold),title:referencedMessage(id,blocked,'مثبتة'),trailing:admin?IconButton(onPressed:()=>run(()=>db.collection('chatMeta').doc('pin').delete()),icon:const Icon(Icons.close)):null);}),Expanded(child:ListView.builder(reverse:true,itemCount:docs.length,itemBuilder:(c,i){final d=docs[i];final a=d.data();final uid=a['uid'] as String;final mine=uid==u.uid;final hidden=a['hidden']==true;
          return Align(alignment:mine?AlignmentDirectional.centerEnd:AlignmentDirectional.centerStart,child:ConstrainedBox(constraints:BoxConstraints(maxWidth:MediaQuery.sizeOf(context).width*.88),child:Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),color:palettes[chatTheme][mine?2:1],child:ListTile(title:ChatIdentity(uid: uid, mine: mine),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(a['replyTo'] is String) referencedMessage(a['replyTo'] as String,blocked,'رد على'),if(a['kind']=='voice') ...[Text(hidden?'[مخفية] رسالة صوتية':'رسالة صوتية'),TextButton.icon(onPressed:()=>playVoice(d.id),icon:const Icon(Icons.play_arrow),label:const Text('استماع')),TextButton(onPressed:()=>player.stop(),child:const Text('إيقاف'))] else stickerBody(a['text'] as String,hidden),Text(messageTime(a['createdAt']),style:const TextStyle(fontSize:11)),if(!hidden) reactions(d.id)]),trailing:PopupMenuButton<String>(onSelected:(v) async {
            if(v=='copy') { await Clipboard.setData(ClipboardData(text:a['text'] as String)); notice('تم النسخ'); }
            if(v=='reply') setState(()=>replyId=d.id);
            if(v=='pin') await run(()=>db.collection('chatMeta').doc('pin').set({'messageId':d.id}));
            if(v=='unreact') await run(()=>d.reference.collection('reactions').doc(u.uid).delete());
            if(v.startsWith('react:')) await run(()=>d.reference.collection('reactions').doc(u.uid).set({'emoji':v.substring(6)}));
            if(v=='report') await run(() async {await db.collection('chatReports').doc(d.id).collection('reports').doc(u.uid).set({'createdAt':FieldValue.serverTimestamp()});});
            if(v=='block') await run(()=>blocks(u).doc(uid).set({'blocked':true}));
            if(v=='hide') await run(()=>d.reference.update({'hidden':!hidden}));
            if(v=='delete' && await confirm('حذف الرسالة نهائياً؟')) await run(() async {final batch=db.batch(); if(a['kind']=='voice')batch.delete(d.reference.collection('voice').doc('audio'));batch.delete(d.reference);await batch.commit();});
            if((v=='ban'||v=='mute') && await confirm('تأكيد العقوبة؟')) await run(()=>db.collection('chatSanctions').doc(uid).set({'mode':v}));
          },itemBuilder:(_)=>[const PopupMenuItem(value:'copy',child:Text('نسخ')),if(!hidden && !muted)...[const PopupMenuItem(value:'reply',child:Text('رد')),for(final e in ['❤️','👍','😂','👏']) PopupMenuItem(value:'react:$e',child:Text(e)),const PopupMenuItem(value:'unreact',child:Text('إزالة التفاعل'))],if(admin && !hidden) const PopupMenuItem(value:'pin',child:Text('تثبيت')),if(!mine) ...[const PopupMenuItem(value:'report',child:Text('إبلاغ')),const PopupMenuItem(value:'block',child:Text('بلوك شخصي'))],if(admin)...[PopupMenuItem(value:'hide',child:Text(hidden?'إظهار للجميع':'إخفاء عن الجميع')),const PopupMenuItem(value:'delete',child:Text('حذف للجميع')),if(!mine)...[const PopupMenuItem(value:'ban',child:Text('حظر العضو')),const PopupMenuItem(value:'mute',child:Text('كتم العضو'))]]])))));
        }))]);
      });
    })),
    if(muted) const Text('تم إيقاف إرسال الرسائل') else ...[
      if(replyId!=null) ListTile(title:const Text('الرد على رسالة محددة'),trailing:IconButton(onPressed:()=>setState(()=>replyId=null),icon:const Icon(Icons.close))),
      Wrap(children:['😀','❤️','👏','😂','🌹','🎵','👍'].map((e)=>TextButton(onPressed:(){if(text.text.length+e.length<=500)text.text+=e;},child:Text(e))).toList()),
      SafeArea(top:false,child:Row(children:[IconButton(onPressed:busy?null:()=>stickerPicker(u),icon:const Icon(Icons.emoji_emotions_outlined,color:gold),tooltip:'ملصقات VIP'),IconButton(onPressed:busy?null:()=>voicePicker(u),icon:const Icon(Icons.mic,color:gold),tooltip:'تسجيل صوتي'),Expanded(child:TextField(controller:text,maxLength:500,decoration:const InputDecoration(hintText:'اكتب رسالة'))),IconButton(onPressed:busy?null:()=>send(u),icon:const Icon(Icons.send,color:gold))]))
    ]
  ]);
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:palettes[chatTheme][0],appBar:AppBar(title:const Text('VIP MESSENGER'),actions:[IconButton(onPressed:themePicker,icon:const Icon(Icons.palette_outlined,color:gold),tooltip:'الثيمات'),IconButton(icon:const Icon(Icons.call,color:gold),tooltip:'VIP CALLS',onPressed:(){final u=FirebaseAuth.instance.currentUser;if(u!=null&&u.emailVerified)Navigator.push(context,MaterialPageRoute(builder:(_)=>VipCallPage(uid:u.uid)));}),IconButton(onPressed:soundSettings,icon:const Icon(Icons.volume_up),tooltip:'إعدادات الصوت')]),body:StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(c,a){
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

class VipVoiceDraft extends StatefulWidget {
  const VipVoiceDraft({super.key});
  @override State<VipVoiceDraft> createState()=>_VipVoiceDraftState();
}
class _VipVoiceDraftState extends State<VipVoiceDraft> {
  final recorder=AudioRecorder();
  final preview=AudioPlayer();
  final buffer=BytesBuilder(copy:true);
  StreamSubscription<Uint8List>? subscription;
  Timer? timer;
  Uint8List? wav;
  bool recording=false, working=false;
  String status='سجّل صوتك فقط. لا تذكر معلومات شخصية. يمكن للأعضاء حفظ التسجيل.';
  Future<void> start() async {
    if(working || recording)return;
    setState(()=>working=true);
    try {
      if(!await recorder.hasPermission()) throw Exception('permission');
      buffer.clear();
      final stream=await recorder.startStream(const RecordConfig(encoder:AudioEncoder.pcm16bits,sampleRate:16000,numChannels:1));
      if(!mounted){await recorder.stop();return;}
      subscription=stream.listen((chunk){
        final remaining=320000-buffer.length;
        if(remaining>0)buffer.add(chunk.length<=remaining?chunk:chunk.sublist(0,remaining));
      });
      setState((){recording=true;wav=null;status='جاري التسجيل (10 ثوانٍ كحد أقصى)';});
      timer=Timer(const Duration(seconds:10),()=>stop());
    } catch (_) {if(mounted)setState(()=>status='تعذر التسجيل أو إذن الميكروفون');}
    finally {if(mounted)setState(()=>working=false);}
  }
  Future<void> stop() async {
    if(!recording || working)return;
    timer?.cancel();
    setState(()=>working=true);
    try {
      await recorder.stop();
      await subscription?.cancel();
      final pcm=buffer.takeBytes();
      final n=pcm.length-(pcm.length%2);
      if(n==0)throw Exception('empty');
      final header=ByteData(44);
      void tag(int offset,String value){for(var i=0;i<value.length;i++){header.setUint8(offset+i,value.codeUnitAt(i));}}
      tag(0,'RIFF');header.setUint32(4,36+n,Endian.little);tag(8,'WAVE');tag(12,'fmt ');
      header.setUint32(16,16,Endian.little);header.setUint16(20,1,Endian.little);
      header.setUint16(22,1,Endian.little);header.setUint32(24,16000,Endian.little);
      header.setUint32(28,32000,Endian.little);header.setUint16(32,2,Endian.little);
      header.setUint16(34,16,Endian.little);tag(36,'data');header.setUint32(40,n,Endian.little);
      if(mounted)setState((){wav=Uint8List.fromList([...header.buffer.asUint8List(),...pcm.take(n)]);status='استمع قبل الإرسال';});
    } catch (_) {if(mounted)setState(()=>status='تعذر تجهيز التسجيل');}
    finally {if(mounted)setState((){recording=false;working=false;});}
  }
  @override void dispose(){timer?.cancel();subscription?.cancel();recorder.dispose();preview.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>PopScope(canPop:!recording&&!working,child:AlertDialog(
    title:const Text('VIP VOICE'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(status),
      if(wav==null) TextButton.icon(onPressed:working?null:recording?stop:start,icon:Icon(recording?Icons.stop:Icons.mic),label:Text(recording?'إيقاف':'تسجيل')),
      if(wav!=null) TextButton.icon(onPressed:() async {try{await preview.stop();await preview.play(BytesSource(wav!,mimeType:'audio/wav'));}catch(_){if(mounted)setState(()=>status='تعذر تشغيل المعاينة');}},icon:const Icon(Icons.play_arrow),label:const Text('معاينة')),
    ]),actions:[
      TextButton(onPressed:working?null:() async {if(recording)await stop();if(context.mounted)Navigator.pop(context);},child:const Text('إلغاء')),
      FilledButton(onPressed:working||wav==null?null:()=>Navigator.pop(context,wav),child:const Text('إرسال'))
    ]));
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
        Expanded(child: Text((data?['name'] as String? ?? 'عضو'),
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

const Map<String,String> vipTones = {
  'send': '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',
  'receive': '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',
  'vip': 'UklGRoKGAABXQVZFZm10IBAAAAABAAEAIlYAAESsAAACABAAZGF0YV6GAAAAAAUAFwAyAFQAfACmAM4A8gAPASMBLgEvASYBFAH7ANwAuACQAGUANgAEAM3/kP9L//3+qP5K/uf9gf0b/bz8avwr/AT8/vsb/F/8zPxg/Rf+7f7Z/9EAzQHBAqIDZwQJBYEFzAXrBd4FqQVSBeAEWgTHAy0DkAL0AVkBwAAlAIj/4v4x/nT9qvzV+/j6HPpJ+Yn46vd49z73R/eb9z34Lfln+uL7kv1m/0oBLAP4BJoGAwgkCfcJdQqhCn4KFApwCZ0IqgehBpAFfQRvA2gCZgFmAGb/XP5F/R385Pqb+Ur4+va59Zf0p/P68qLyr/Iq8xr0fvVO9375+vuq/nIBNgTZBj4JTwv4DC8O6w4vDwEPbg6GDVsMAQuJCQUIgAYCBZADKALGAGX/+/2C/PX6Uvmc99r1GfRr8uXwoO+y7jPuOO7N7vzvw/Ea9O/2Kvqr/U4B7wRmCI8LTQ6FECcSLBOUE2cTtBKSERcQXg59DIoKlQirBtAEBANCAYT/vv3o+/v58/fU9aXzd/Fe73Pt1eug6vPp5OmH6uXrAO7O8Dn0Jvht/OIAWQWhCZAN/RDJE+EVNxfNF6wX5RaSFdETvxF6Dx0NvQpoCCYG+QPaAcL/o/10+yv5w/ZA9KnxEe+O7D/qRujG5uHlteVZ5trnOupv7WLx8vXz+jEAdwWOCkAPXxPGFloZCxvaG88b/hqFGXwXBhVWEosPvwwFCmUH4gR3AhoAv/1X+9n4P/aM88fwA+5X6+Poy+Yz5T7kC+Sx5D3msegA7BTwx/Tu+VP/vQT2CcYO/hJ6Fh0Z3BqzG64b4xpuGXIXExV1ErkP+AxGCq0HMQXNAnkAKP7O+1/51fYx9HrxwO4a7Kbphufe5dLkf+T/5GDmpOjE66nvMfQz+Xr+0AP9CMwNDBKZFVQYLxonG0QbmhpEGWMXHBWREuMPLg2ECvMHfQUgA9QAjv5A/OD5ZffR9Cjyee/a7GbqQOiK5mfl9+RS5YnmoOiQ60fvpfOA+Kn96QIJCNUMHRG4FIoXgRmYGtYaTRoVGVAXIRWqEgsQYQ3BCjYIxgVxAy0B8f6v/Fz68fds9dHyLfCV7SPr+Og15/7lcuWq5bjmo+hl6+7uIfPW9+D8CAIbB+MLMBDZE78W0RgHGmUa/BnjGDoXIhW/EjAQkw37CncIDga+A4IBUP8Z/dT6ePgB9nXz3fBN7t7rrung55bm7+UG5u3mrehC653upfI19x/8LwEzBvUKRQ/6EvUVIBhzGfEZpxmtGCAXIRXRElMQwQ0yC7YIUwYKBNUBrP+A/Uj7+viS9hT0iPEA75XsYuqL6C/ncOZn5ijnvugm61XuM/Kc9mX7XABQBQsKXQ4dEioVbRfcGHkZTxlzGAIXGxXgEnIQ7Q1oC/MIlgZTBCUCBADj/bf7d/ke9670LvKv70jtFOs06cnn8ubL5mjn1egS6xbuyfEL9rP6kv9zBCYJeQ1CEV8UuRZEGP8Y9Bg2GOEWEhXsEo8QFw6bCy0J1waaBHMCWQBD/iP88Pml90P10PJb8PjtxOvd6WPoducz563n8+gG697tZ/GC9Qn6zf6cA0UIlwxoEJQTBBapF4EYlRj1F7sWBhX1EqkQPg7MC2YJFgffBL4CrACg/ov8Zfoo+NT1bfMC8aXuceyE6v3o/Oee5/fnFukA667tDfEC9Wf5EP7LAmkHuQuQD8sSTxUNFwIYMxiwF5MW9hT6Er8QYg77C50JUwchBQcD/AD5/u/81vqn+GD2BvSl8U7vHO0q65fphOgL6EXoQOkB64Xtu/CK9M34Wv0AApIG3wq7DgISmRRvFn8XzhdpF2YW4xT9EtMQhA4oDNEJjgdiBU0DSgFP/1D9Qvsh+ef2mvRD8vTvxO3O6zHqDOl86JfobukJ62TtcfAZ9Dr4qvw8AcAFCArnDToR4xPQFfsWZhcdFzcWzBT8EuQQow5SDAQKxwehBZIDlQGi/639q/uW+Wr3KvXe8pbwae5w7Mrqlunu6O3ooukX60rtL/Cw8673Avx9APMENQkXDXMQLBMwFXQW+xbPFgMWshT4EvMQwA56DDUK/gfdBdQD3QHy/wf+EPwI+un3tfV08zXxC+8R7WPrIOpj6Ubp2ukq6zbt9O9P8yv3YfvG/ywEZghIDK0PdhKPFOwVjhZ9Fs0VlRTwEv4Q2g6gDGMKMwgYBhQEJAI/AF3+cvx2+mT4PPYH9M/xqu+v7fvrqura6aLpF+pE6yntwO/28q72xvoU/2kDmwd9C+kOwBHsE2EVHhYpFpMVdBTmEgYR8g7DDJAKZghRBlIEaAKKALH+0Pzg+tr4v/aV9GbyRvBL7pHsNetS6gLqWepj6yPtk++k8jn2M/po/q0C1Qa1CicOCxFJE9UUqxXRFVYVUBTYEgwRBw/lDLoKmAiIBo8EqgLTAAL/K/1G+0z5Pvcf9fny3/Dl7ibtv+vL6mTqnuqH6yPtbu9Z8sz1p/nD/fUBEwbwCWcNVhCmEkgUNxV3FRcVKRTIEg4RGg8EDeMKxwi9BskE6QIZAVD/gv2o+7v5ufel9YnzdPF877rtSexG68jq5+qv6yjtTu8U8mX1Ifkk/UMBVQUuCagMog8CErkTwBQaFdQU/xO0Eg4RKg8gDQkL9QjxBgIFJwNdAZv/1/0H/Cb6L/gn9hT0B/IR8Ezu0+zB6y/rM+vd6zPtNe/X8QX1o/iL/JcAnARwCOwL7w5fESkTSBS7FI4U0ROdEgsRNw87DS4LIQkjBzgFYwOeAeT/KP5j/I36ovil9pz0lvKj8N3uXO097Jfrg+sP7ETtIu+h8a30K/j5+/H/5wO1BzMLPQ67EJkSzRNZFEUUoRODEgURQg9TDVALTAlTB24FnQPeASkAdv67/PD6Efkf9yH1IfMz8Wvv5e257ALs1etF7FrtFu9x8Vv0uvdt+1D/OAP+BnsKjQ0XEAcSURP1E/oTbhNnEv0QSg9pDXALdAmBB6EF1QMbAm0Awv4Q/VD7fPmW96H1qvO/8fjvbO417W3sKux+7HTtD+9H8Q/0T/fn+rT+jQJLBscJ3gx0D3UR1BKPE6wTOBNHEvEQUA98DY8LmwmuB9MFDARXAq8AC/9i/az75PkI+B72L/RJ8oPw8u6y7drsguy87JPtDe8k8crz6/Zo+h7+5wGcBRUJMQzSDuIQVRInE1sT/xIlEuMQUg+NDasLvwnaBwMGQQSRAu4AUv+x/QX8SPp3+Jf2sPTQ8gvxeO8u7kjt3Oz97LftEe8G8Yzzjfbv+Y79RgHwBGcIhgswDk8Q1RG9EgkTxBL/EdIQUw+cDcUL4gkDCDIGdATJAiwBlv/+/Vv8qPrj+A33LvVV85Hx+++q7rbtN+1B7d/tGu/v8FTzNvZ7+QT9qgBJBLsH3AqPDbwPVBFRErMShhLXEb4QUQ+pDd0LAworCF8GpgT/AmcB2P9I/q78BvtL+X/3qfXW8xXyffAl7ybule2H7QvuJ+/c8CHz5fUO+X/8EwCmAxIHNQrvDCkP0hDjEVwSRRKtEacQTA+zDfQLIwpRCIsG1gQzA6EBFwCP/v78YPuv+e73IfZU9Jfy/vCg75Xu9O3R7TvuOu/Q8PXymvWn+AD8gv8HA20GkAlQDJYOUBB0EQMSAhJ/EY4QRQ+7DQgMQAp2CLUGBAVmA9gBVADT/kv9tvsQ+ln4lfbP9BbzffEa8AXvVO4d7m7uUe/I8M7yVfVG+If79f5tAssF7QizCwMOzQ8EEacRvBFPEXIQOw/ADRoMXAqZCN4GMQWYAw4CkAAW/5b9Cvxu+sH4BvdH9ZLz+vGT8HXvtu5r7qTubO/G8K3yFvXr9xP7bf7XAS0FTQgXC3ENSQ+SEEoRdBEdEVQQLw/DDSoMdgq6CAUHXQXHA0ICyQBW/979W/zJ+iX5dPe89Qz0dfIL8eTvGO+77t7ui+/I8JHy3PSW96X66/1FAZIErwd8CuAMxQ4fEOsQKhHoEDMQIA/EDTcMjgraCCoHhwX2A3UCAQGT/yP+qfwg+4b53vcu9oT07vKB8VTwfO8N7xrvru/P8HvyqPRG9zz6bf24APsDFAfkCU8MQQ6sD4oQ3hCxEBAQDw/DDUMMpAr4CE8HsAUjBKYCNwHP/2b+9Px1++T5Rfie9vj0ZfP38cPw3+9h71nv1e/b8GryevT89tn59fwvAGgDfAZNCb8LvA03DygQkBB3EOoP+w6/DU0MuAoVCXEH2AVOBNYCawEIAKb+Pf3G+z/6qfgK92r12vNq8jHxQ/C275vv/+/q8F3yUfS39nv5gvys/9gC5wW4CDALOA3CDsUPQBA7EMIP5Q65DVQMywowCZMH/gV4BAQDnQE/AOT+gv0V/Jf6Cvlz99n1TPTd8p/xqPAM8N/vLPD+8FXyLfR49iL5E/wt/00CVQUmCKIKtQxMDmAP7w/9D5cPzA6xDVoM2wpJCbIHIwahBDADzgF1ACD/xv1h/Oz6aPnZ90b2vfRN8wzyDPFk8CTwXPAV8VLyDvQ+9s/4qvuy/sUBxgSVBxYKMQzWDfoOmw+9D2oPsg6mDV0M6gphCdEHRgbJBFsD/QGpAFr/B/6q/D77w/k8+LD2K/W883jycfG88GzwkPAx8VPy9PMJ9oH4Rvs7/kEBOwQHB4sJrgtfDZMORg97DzsPlQ6aDV4M9wp3Ce4HaAbvBIUDKwLbAJL/Rv7w/I37G/qc+Bf3lvUp9OLy1fEV8bXwxfBP8Vjy3/PZ9Tn45/rJ/cEAsgN7BgEJLAvpDCwO8A43DwoPdQ6LDV0MAguLCQkIiQYUBa4DVwIMAcj/gv40/dr7cfr6+Hv3APaV9EzzOfJv8QDx/fBx8WLyzvOv9fX3jfpc/UYALQPyBXoIqwpyDMMNmA7yDtcOVA55DVsMCwueCSMIqQY4BdUDggI7Afz/vP52/ST8w/pU+d33Z/b+9LTznPLI8UzxOPGW8W/ywvOJ9bb3N/rz/M//qwJsBfQHKgr7C1oNPw6qDqEOMA5mDVYMEguuCTsIxwZaBfwDrAJpAS4A9f61/Wv8Evus+Tz4y/Zm9Rv0//Ij8prxdPG+8YDyuvNn9Xz35/mP/Fz/LQLoBG8HqgmFC/AM5Q1hDmoOCg5RDU8MFwu+CVII5AZ8BSEE1AKVAV4AK//y/bD8X/sB+pj4LffL9YH0YfN98ujxs/Hp8ZTytvNL9Uf3m/kw/Oz+sgFnBO0GLAkPC4YMiQ0WDjEO4g05DUYMGwvLCWgI/wacBUQE+wLAAY0AX/8t/vL8qvtT+vL4jfcu9uX0wvPX8jfy8/EX8qzytvMy9Rf3VPnV+4H+OwHpA20GrwiZChwMLQ3KDfYNuQ0fDTsMHAvXCXwIGge7BWcEIQPpAbsAkv9m/jL98fuj+kn56veQ9kf1IvQx84fyNPJG8sfyuvMe9ev2Efl++xr+xwBtA+8FMwgkCrEL0Ax9DbkNjQ0EDS4MHAvhCY8IMgfZBYkERgMRAucAw/+d/m/9N/zw+p75Rfjv9qj1gfSL89fyd/J48uXywvMO9cP21Pgs+7f9VwD1AnMFuQevCUYLcgwuDXsNXw3mDB8MGgvqCaAISgf1BakEagM4AhIB8v/S/qv9efw7+/D5nfhM9wf23/Tk8yjzu/Ks8gbzzfMD9aD2mvjf+lj97P+AAvoEQAc8CdwKFAzfDDsNMA3GDA4MFgvxCa8IYAcRBsgEjANeAjsBHwAF/+T9uvyD+z/68/im92X2PPU99HnzAfPi8inz2/P79IH2ZfiV+v38hP8OAoMEyQbJCHEKtQuODPoM/gylDPsLEAv2Cb0IdQcrBuYErgODAmMBSwA2/xz++PzI+4z6R/n/98D2l/WV9MrzR/Ma80/z7fP29Gf2NPhQ+qb8H/+fAQ4EUwZXCAcKVgs8DLcMywyBDOYLCAv5CcoIiQdEBgMFzgOmAooBdgBl/1H+NP0M/Nf6mPlV+Br38vXt9Bv0jvNT83fzAvT29FD2CPgP+lT8vf4zAZwD4AXmB50J9grpC3MMlwxcDM8L/wr7CdUImwdcBiAF7gPIAq8BnwCT/4T+bv1N/B/75vmq+HH3SvZD9Wz01fOO86HzGfT49D324PfT+QX8YP7KAC0DbgV3BzQJlwqWCy4MYQw1DLcL9Ar7Cd4IrAdyBjoFDATqAtMBxwC//7b+pv2L/GT7M/r8+Mf3ovaZ9b30HfTJ887zNPT/9C72u/ea+br7Bv5lAMAC/gQIB8sINwpCC+gLKQwNDJ0L5gr6CeYIvAeIBlQFKQQKA/cB7QDq/+b+3P3I/Kj7ffpM+Rv49/bu9Q31ZvQG9PzzUPQI9SP2m/dm+XT7sP0DAFYCkQScBmMI1wntCqAL8AviC4EL2Ar2Ce0IygecBm0FRQQpAxkCEwETABT/EP4C/en7xfqZ+W34TPdB9l31rvRE9Cz0cPQU9Rv2fvc1+TH7Xf2l/+8BJQQwBvwHdwmYClgLtgu3C2MLxwryCfII1wevBoUFYQRHAzoCNwE6AEH/Qv46/Sj8Cvvl+b34nveU9qz19/SD9F70kfQj9Rb2ZvcJ+fL6D/1K/4sBvAPGBZUHGAlCCg4LeguJC0MLtQrrCfUI4wfBBpwFewRlA1oCWgFhAGz/cv5x/WX8Tvsu+gv57/fl9vv1QPXD9JH0tfQ19RX2UPfg+Lf6xPzy/ikBVQNeBTAHuQjtCcQKPQtaCyILoQrjCfcI7QfSBrEFlQSBA3kCfAGGAJX/of6l/aD8j/t1+lj5Pvg190n2ifUD9cX02vRK9Rf2P/e7+ID6fPyd/ssA8QL4BMsGWgiXCXkK/woqCwALiwrZCfgI9gfhBsYFrQScA5cCnQGqAL3/zv7Y/dn8zvu6+qL5jPiE95b20fVE9fv0AvVh9Rv2MPea+Ez6OPxL/m8AjwKTBGgG+wdBCS4KwAr4CtwKdArOCfcI/QfwBtoFxQS3A7QCvAHNAOT/+f4J/g/9C/z++ur52PjR9+L2GvaF9TL1K/V69SP2Jfd8+Bz6+Pv9/RYALwIwBAYGngfqCOIJgArFCrYKWwrBCfQIBAj9BuwF2wTRA9EC2wHvAAgAI/84/kT9Rvw/+zD6Ivkd+C73YfbG9Wn1VvWW9S72Hfdh+PD5u/uz/cH/0gHPA6UFQQeUCJYJPwqRCo8KQQqyCfAICAgJB/0F8QTpA+wC+QEQASwAS/9l/nf9f/x++3T6avlo+Hj3qfYH9qH1gvW09Tv2GfdK+Mf5gvtr/W//dwFwA0YF5QY/CEkJ/glcCmYKJQqiCeoIDAgTBw4GBQUBBAYDFgIwAU8Acv+R/qn9t/y7+7f6sfmx+MH38PZJ9tr1sPXT9Ur2F/c2+KH5TPsn/R//HwETA+gEiQbpB/wIuwklCj0KCAqRCeMIDggdBx0GGQUYBCADMgJOAXEAmP+7/tj97Pz2+/f69vn4+Ar4NveK9hT23/X19Vz2GPcm+H/5Gvvm/NL+yQC4AosELwaUB68IeAnuCREK6Ql9CdsIDgglBysGLAUuBDkDTgJsAZIAvP/k/gb+H/0v/Db7Ofo++VH4e/fM9k72D/YY9nD2HPcY+GH56/qo/Ij+dgBgAjAE1QU/B2EINQm1CeUJyQlpCdEIDggsBzgGPQVEBFEDaAKJAbEA3/8L/zL+Uf1m/HL7evqD+Zb4wPcM94j2P/Y99of2IvcO+EX5v/pu/EH+JgAJAtcDfQXrBhQI8Ah8CbgJpwlTCcYIDAgyB0QGTgVYBGgDggKlAdAAAAAx/13+gf2c/K37ufrG+dv4BPhN98P2cfZj9p/2K/cG+C35lvo2/P392f+1AYADJgWXBscHrAhCCYkJhAk8CbkICAg2B08GXgVsBH8DmgLAAe4AIQBV/4b+r/3P/Ob79/oH+h75R/iN9/72pPaK9rn2NvcB+Bf5cfoC/Lz9jv9jASoD0AREBnkHZwgHCVkJYAkjCasIBAg6B1kGbQV/BJQDsgLaAQoBQAB5/63+3P0B/R78NvtN+mr5mPjh91L39vbX9v32bfcp+Cz5cfrt+5D9S/8LAb4CUwS6BeYGzgdtCMEIzwibCC4IlQfaBggGKwVMBHEDnQLUARMBWACi/+n+LP5n/Zv8yfv2+if6Zfm7+DP41/ey98r3JvjF+Kf5xPoV/Iz9G/+wAD4CsQP9BBYG8gaMB+MH+QfSB3gH8wZNBpIFzAQCBDoDegLDARMBagDG/x//df7F/Q/9UvyU+9j6KPqK+Qv5sfiI+JX43vhk+SX6H/tH/JT9+P5kAMsBHgNOBFIFIAa0BgwHKAcNB8MGUAbABRoFaQS0AwEDUwKtAQ8BdwDk/0//uP4b/nn90fwn/H/73/pQ+tn5hPlY+Vz5lPkD+qj6f/uC/Kb94f4lAGYBmAKsA5oEWgXlBTsGXAZMBg8GrwUyBaEEBARjA8MCKAKUAQcBfwD8/3n/8/5p/tv9R/2x/Bv8jfsM+5/6T/oi+h/6Sfqk+i775vvE/ML91f7z/w8BHwIXA+4DnQQfBXIFlgWOBV4FDQWjBCYEnQMQA4MC+gF3AfoAggAOAJz/KP+w/jT+s/0w/a78MPy9+1z7Evvl+t36/PpF+7f7UfwO/ef91f7N/8QAswGOAk4D7ANjBLEE1gTUBLAEbQQUBKkDNAO6Aj8CyAFVAegAgQAcALr/Vv/v/oX+F/6n/Tf9yvxm/A/8zPui+5b7rPvl+0L8wfxf/Rb+3/6y/4YAVAESAroCRQOvA/cDHAQfBAQEzgOFAysDyQJhAvkBkgExAdMAewAlANL/fv8o/8/+c/4U/rb9Wv0E/br8f/xZ/Ev8WfyE/M78Nf21/Uz+8v6i/1MAAQGiATECqAIFA0UDaANuA1sDMQP2Aq0CXAIGAq8BWgEIAboAcQAqAOX/oP9a/xH/xv55/iz+4P2a/Vv9Kv0I/fr8Av0i/Vv9q/0R/on+D/+d/ywAugA9AbMBFwJlApsCugLCArUClgJoAi4C7QGpAWMBHgHdAJ4AYwAqAPT/vf+G/03/Ev/W/pn+Xv4m/vT9zP2w/aT9qP2//ej9Jf5y/s7+NP+i/xAAfgDlAEEBjwHNAfoBEwIbAhMC/QHaAa8BfgFKARQB4ACuAH4AUQAmAP7/1f+s/4L/V/8q//7+0v6p/oX+Z/5S/kf+Sf5Z/nb+oP7X/hj/Yf+w/wAATQCYANoAEwFAAWABdAF6AXUBZgFOATABDgHpAMQAnwB8AFsAPAAeAAIA6P/M/7D/lP93/1v/Pv8k/w3/+f7s/uX+5v7w/gL/Hf8//2j/lv/G//j/KABVAH4AoQC8AM8A2wDeANsA0QDDALEAnQCHAHEAXABHADQAIwASAAMA9v/n/9n/y/+9/7D/ov+W/4z/hP9//33/fv+E/47/mv+r/73/0f/m//r/DAAeAC0AOQBBAEcASQBIAEUAQAA6ADMAKwAjABwAFgAQAAsABwADAAAA///+//3//P/8//3//v8AAAcAHAA8AGQAjQC0ANMA6ADxAO0A3gDFAKQAfgBUACUA8v+3/3P/Jf/N/mv+Bf6g/UX9/fzU/NP8AP1f/fH9r/6R/4cAgwF0AkkD9QNtBK0EtASHBC8EtgMnA40C7wFTAbgAHQB+/9P+Gv5P/Xf8mfvA+v/5Z/kO+QT5V/kO+if7l/xK/icAEALkA4YF2gbQB1wIfwhBCLAH4AbnBdgEwwOyAqoBpwCl/5n+fP1I/AD7rPlb+Cb3J/Z99UP1j/Vt9t/32Pk//PD+wAGBBAUHJAm+CsMLLQwFDF0LUAr9CIIH+AVyBPgCjAEnAL7+Q/2v+wD6O/h09sT0T/M68q7xyPGf8jr0kPaF+e/8mABGBLoHvAofDcUOog+6DyAP9A1eDIQKjAiRBqQEywICATz/af18+275QvcI9d3y6PBY71zuIO7F7lvw3vI29jf6pP4zA5oHkQvaDkcRwRJEE+ESuhH7D9YNegsOCa0GZQQ0Ag8A5/2n+0L5uPYV9HLx++7j7GPrs+r+6mLs5O5y8uH28PtOAaQGmAvbDzATbxWIFocWixXEE2wRvA7nCxMJWAa8AzcBuf4p/Hb5l/aT84Hwiu3m6tTol+do53DowupW7gbzk/il/tkEyQoUEGoUkBdpGfUZThmlFzcVRxIVD9QLpgibBbIC2//8/AD61fZ78wTwlOxl6bvm4OQb5KPkm+YF6s7utPRR+zoC/ggsD2QUXxjxGhAc0RtjGgUYABWdERsOpQpXBzUENAFA/j37FvjD9E7x1e2H6qTnduVD5EfkrOWA6LLsEvJS+A//2QVCDOIRZhaWGVkbthvPGt0YJRbxEoIPDgy3CI0FigKe/678pPlx9hbzpe9I7DbpteYL5XzkOeVd5+bqsu+B9fv7tQJCCTUPMxT3F1saVhv/GoUZJxcuFN4Qcw0YCuQG2wPxABH+IPsL+M30bvEN7tzqGegL5vbkFeWN5mrpme3o8gr5nv82BmcMzREYFhYZsBrwGvgZARhQFSsS0Q53CzoIKQU9Amb/ivyS+XH2KvPR74/sm+k556/lPOUP5kHozOuO8Eb2nfwpA4AJOg//E48XxRmeGjEarRhRFmMTJRDSDJAJdgaFA7EA5P0F+wP41/SO8UfuMuuN6J/mqOXf5WnnTup57rfzu/klAIwGhgyzEcgVlhgJGi0aJhkrF4EUaxEnDuUKwgfKBPQBMv9n/IH5c/ZA8/7v1uwA6r3nUeb55eLmIOmt7GTxBPc3/ZUDuAk7D8kTJRcxGekZZxnaF4AVnhJ0DzcMDwkNBjMDdAC6/e36/Pfj9LDxge6H6wHpMedW5qbmQegs61LvfvRl+qYA3AagDJURdxUWGGQZbhlYGFwWuROzEIQNWgpQB28ErwEA/0f8cvl29lfzLPAe7WTqP+jx5rPmr+f56YbtMvK698n9+wPrCTcPjxO7Fp4YNxmiGA0XthTgEcgOowuSCKkF5QI6AJP91vr29/D00vG77t3rdOnB5wLnaecT6QTsJPA+9Qf7IAEmB7QMdREjFZYXwRiyGJAXkhX3EgAQ5wzUCeIGGARtAdH+Kfxl+Xr2b/Na8GbtyOrA6I7naed56M3qWu758mn4Vf5aBBcKLg9TE1AWDBiIGOEXRRbyEygRIw4UCxsISQWbAgQAbf3C+vP3//T18fbuM+zm6VDorOco6ODp1uzv8Pf1ovuTAWkHxAxQEc4UFxcgGPsXzRbNFDsSVQ9PDFQJeQbFAy8BpP4O/Fr5gPaI84nwru0r60DpKugd6D7pm+sn77nzEfnZ/rMEPwoiDxUT5RV7F9wXJBeDFTQTdxCEDYsKqQfuBFUC0f9L/a/68PcO9RnyMu+I7Ffq3ehS6OPoqeqj7bTxqfY2/P8BpwfQDCkReBSYFoEXRhcOFg8UhhGvDr4L2QgVBncD9AB7/vT7UPmH9qHzufD27Y7rv+nD6M3o/+lk7O7vc/Sy+Vf/BgVhChIP1BJ5FesWMhdrFsYUfBLLD+sMBwo8B5cEEgKg/yr9nvrv9x/1PvJt793syOpo6fbom+lt62nuc/JV98P8ZQLfB9cM/xAgFBkW5RaWFlQVVhPWEA8OMgtjCLUFLAO8AFP+3PtH+Y/2vPPp8D7u8es86lrpeum86ijtr/Am9Uz6z/9TBX8K/w6SEg0VXRaMFrcVDhTKESYPWAyJCdQGQwTSAXL/DP2P+vD3MfVj8qnvMu036/LpmOlP6izsKu8r8/n3Sv3FAhII2gzTEMgTmxVKFukVnxSiEiwQdQ2sCvIHWgXkAoYALv7G+0D5mPbY8xnxhu5T7Ljq7+kk6nTr5+1q8dL13/o/AJoFmAroDk4SoRTRFegVBxVbEx0Rhg7KCxAJcAb0A5UBRv/v/IH68fdD9Yny5e+H7abreuo26v/q5+zm797zl/jK/R8DQAjZDKQQbxMfFbIVQBXvE/QRiA/gDCsKhgcDBaACVAAL/rL7O/mj9vTzSvHO7rTsM+uC6svqKeyh7iDyefZs+6oA3AWsCs8OCRI1FEYVSBVbFK0SdRDsDUELnAgRBqgDXAEc/9X8dfr091f1sPIi8NztFOwA69LqrOud7ZzwivQv+UT+cwNpCNUMcxAVE6IUHRWaFEMTSxHpDlEMrwkfB68EXwIkAOv9oPs3+a72EfR88RfvFe2t6xLrbuvZ7Fbvz/IZ9/P7DwEYBr0Ksg7CEckTvRSrFLMTBBLTD1cNvgosCLUFYAMlAfX+vPxq+vj3a/XX8l/wMO6A7IXrbOtV7E7uTfEw9cH5uP7CA44IzQxAELoSJxSKFPgTnBKnEE8Oxws4CbwGXwQiAvf/zP2P+zT5uvYv9K7xX+917SXsoOsO7IXtBvB587T3dfxuAVAGyQqTDnoRXRM1FBEUDxNgETYPxwxACsEHXgUbA/EA0f6l/GH6/feA9f/ym/CE7uzsB+wC7Prs++758dH1Tfom/wsErgjCDAsQXxKuE/kTWhP5EQgQuw1DC8UIXQYTBOcBzP+v/X/7MvnI9k704PGn79TtnOws7KzsLe6x8B70SPjw/MgBgwbSCnEOMRHyErATeRNwEsAQnw49DMcJWwcLBdoCwACu/pD8WfoD+Jb1J/PY8NfuV+2I7JbsnO2k75/ybPbT+o//UATKCLMM1A8EEjUTaxO/ElsRbg8sDcMKWAgCBssDrwGk/5T9cvsy+db2bfQS8u/vM+4R7bbsRu3S7lfxvfTX+GX9HQKxBtcKTQ7mEIgSLBPlEtQRJRAMDrcLUgn4BrsEmwKRAI3+fPxS+gv4rfVQ8xXxKu/A7QftJ+077kjwQfMC91T78v+PBOEIogybD6kRvRLfEigSwRDZDqIMSAruB6sFhgN6AX3/e/1l+zL55faM9EXyN/CR7oXtPu3d7XLv+fFY9WD51f1sAtsG2AonDpwQHhKrElQSPBGPD34NNwviCJoGbwRgAmUAb/5q/E36E/jF9XnzUvF97ynuhO227dXu6PDd85L3z/tPAMoE9QiODGIPThFHElYSlRErEEgOHAzRCYkHWAVDA0gBWf9j/Vr7NPn19q30ePJ+8O7u9+3D7XHuDvCW8u315PlA/rcCAAfXCv8NUBC0ESsSxhGpEP0O9Ay7CnYIQAYmBCcCOwBS/lr8Sfoc+N31ovOP8c/vkO4A7kLube+D8XX0HfhE/KgAAAUGCXgMJw/zENIRzxEEEZkPvA2bC2AJKAcIBQQDGAE3/079UPs3+Qb3zfSr8sXwSu9o7kbuAu+n8C7zfPZj+qb+/AIiB9IK1Q0EEEwRrRE8ERkQcA5wDEMKDwjqBeAD8gETADb+S/xF+ib49fXM88zxIPD27nnuy+4A8BvyCPWj+LX8/AAyBRIJXwzrDpgQXxFLEXgQDA81DR8L8gjLBrwEyALrABb/Of1H+zr5F/fv9N7yDPGm79fux+6P7zvxwvMH9936Bv8+A0AHywqpDbgP5BAyEbQQjQ/nDe8L0AmrB5cFngO+Ae7/Hf49/EP6MPgP9vbzCfJx8Fvv8e5S75HwrvKW9SP5IP1LAWAFHAlEDK4OPRDtEMoQ7w+CDrEMpwqJCHIGcwSPAr8A+P4m/UD7P/kp9xD1EfNT8QDwRe9F7xrwzPFS9I73Ufti/3oDWgfACnwNaw9+ELgQLxAED2INcwthCUwHSAVfA40By/8F/jD8Qvo8+Cn2IfRG8sHwv+9m79bvHvE98yD2n/mH/ZUBigUiCScMcA7jD30QSxBpD/0NMgwzCiMIHQYuBFkClgDb/hX9OftE+Tz3MvVF85nxWvCx78HvovBZ8t30D/jB+7n/swNwB7QKTg0eDxgQQRCtD4AO4Qz8CvcI8Ab8BCIDXwGp/+/9JfxC+kj4Q/ZL9ILyEfEi8NrvV/Cn8cjzpfYX+un93AGwBSYJCQwxDokPDxDPD+cOew24C8QJwgfLBesDJQJwAMD+Bf00+0v5T/dV9Xjz3/Gz8BzwO/Am8ePyZPWM+Cz8CgDnA4MHpQoeDdEOtA/LDy8P/w1kDIgKkAiZBrQE6QIzAYn/2v0a/EP6Vfhe9nb0v/Jg8YPwTPDW8C7yUPQm94n6Rv4dAtIFJgnoC/INMA+iD1UPZw7+DEELWAllB3wFrAPzAUsApv72/DD7Uvlj93j1rPMl8gvxhfCz8KjxafPn9QX5k/xYABgEkweTCu0MhA5QD1gPsw6BDesLGQotCEQGbwSyAgkBa//H/RH8RPpj+Hn2ofT78q/x4/C88FLxsfLT9KL39/qf/lsC8QUkCcYLsg3XDjYP3g7sDYQMzgrxCAsHMQVvA8QBKACO/uj8LPta+Xj3m/Xf82ryYvHt8CjxJ/Lr82b2efn1/KIARQSgB4AKuww3Du4O5w46DgcNdgutCc4H9AUsBH0C4QBO/7T9CfxH+nH4lfbM9Dfz/PFC8Srxy/Ew81P1G/hh+/P+lQIMBiAJogtyDYAOzQ5qDnMNDQxfCo0ItAbpBDUDlwEHAHj+2/wq+2L5jfe+9RP0rvK48VPxnPGj8mr04fbo+VP96ABuBKoHagqIDOsNjQ55DsQNkQwFC0UJcwemBe0DSwK7ADP/pP0C/Er6gPix9vf0c/NJ8qDxlvFC8q3zzvWP+Mf7Q//LAiQGGQl8CzENKA5lDvgN/gybC/QJLQhiBqQE/gJtAej/Y/7Q/Cj7a/mj9+L1RvTz8g3yt/EM8hzz5fRY91T6rP0pAZMEsgdTClQMng0uDgwOUQ0eDJcK4QgbB1wFsAMcApgAGv+U/fz7TvqP+M72I/Wv85by/PEA8rbyJvRH9v/4KPyQ//0COQYQCVYL8AzSDf8NiQ2MDCwLjQnQBxIGYwTJAkQBy/9P/sb8KPt1+bn3BvZ59DbzYfIa8nvykvNd9cv3u/oC/mcBtgS2BzoKHwxSDc8Nog3hDK4LLQqACMYGFAV2A+4BdQAC/4b99/tT+p/46/ZO9erz4fJX8mjyKPOc9Lv2a/mF/Nj/LANMBgQJLguvDH0Nmw0cDR0MwAopCXcHxgUjBJcCHQGv/zz+vPwo+4D5z/cq9qz0efO08nvy6PIF9NH1Ovgf+1P+oQHVBLgHIArqCwcNcg05DXQMQgvGCSMIdQbQBD8DwwFVAOz+eP3z+1n6sPgI93r1JfQs87Hyz/KX8xD1LPfT+d78GwBXA1sG9wgGC24MKA04DbIMsQtXCsgIIgd8BecDZwL5AJT/K/60/Cn7i/nm90723/S88wXz2/JS83b0Q/am+H/7of7YAfEEuAcECrULvAwXDdMMCgzZCmMJygcnBo8ECgOaATcA1v5s/e/7X/rB+CX3pfVf9HbzCfMz8wT0gPWa9zj6NP1cAH8DaAboCNwKLQzUDNgMSgxIC/IJawjPBjYFrQM5AtYAe/8b/q38KvuX+f33cvYS9f7zVvM587rz5PSx9g752vvr/gsCCgW2B+YJfwtxDL0McAyiC3MKAwlzB9wFUATYAnMBGQDD/mH97ftm+tL4Q/fQ9Zn0v/Ng85bzb/Tt9QT4mfqF/ZoApANyBtcIsgrtC4IMeQzlC+IKkAkRCIAG8wR2Aw0CtQBj/wz+pvwt+6P5FPiW9kX1P/Sm85XzIPRP9Rv3cvkz/DH/OwIgBbEHyAlJCycMZAwODD0LEAqnCCAHlAUUBKcCTQH//7D+Vv3r+2365Phh9/z10/QH9Lbz9vPW9Ff2avj2+tP90wDGA3oGxAiGCqwLMAwcDIILfwoyCboHNAayBEED5AGVAE3//v2g/DD7r/ks+Lv2d/WA9PXz8POE9Lf1g/fT+Yf8dP9nAjQFqweoCRIL3gsNDK8L2wqwCU0I0AZPBdsDeQIqAeX/n/5N/er7dfr2+H/3J/YN9U/0CvRV9Dz1vvbO+FD7Hv4KAeUDfwawCFoKbAvgC8ELIgsfCtYIZwfqBXQEDwO8AXcAOP/x/Zv8M/u9+UT44Pap9cD0QvRJ9OX0Hfbo9zH62Pyz/5ECRQWjB4cJ2wqVC7cLUQt7ClMJ9weCBg0FpANOAggBzP+O/kX96ft9+gn5nfdS9kb1lfRd9LL0n/Ui9y75pvtl/j0BAQSDBpsILgosC5ELaAvECsEJfQgWB6QFOQTeApYBWwAk/+X9l/w3+8r5XfgE99v1APWP9KD0RfWA9kn4i/om/e//uAJUBZkHZgmlCk0LYwv2Ch4K+QijBzgGzQRvAyQC6AC1/3/+Pf3q+4b6HPm89332fvXb9K/0DfX/9YT3i/n5+6n+bQEbBIQGhAgBCuwKQwsQC2gKZgkoCMgGYAUABLACcgFAABL/2v2U/Dz72Pl1+Cn3DfY/9dr09vSi9eD2qPjj+nD9JwDbAmAFjQdDCW4KBgsQC50KxAmhCFIH8QWQBD0D/AHJAJ//cf42/ev7kPov+dr3qPa29SD1//Rm9V724/fl+Un86v6bATEEgwZsCNQJrQr2CrsKDwoOCdUHfQYfBckDhAJQAScAAP/Q/ZH8Qfvn+Y74Tvc+9n31JPVL9f31PvcD+Tf7t/1dAPwCagWAByAJNwrACr8KRgpsCU0IBQesBVUEDQPWAawAiv9j/jD97Pua+kP5+ffT9u71ZPVO9b31uvY/+Dz6lvwn/8UBRgSBBlMIpgluCqoKZwq5CbkIhAc1BuAElQNaAjABDwDw/sf9j/xH+/X5p/hy92/2uvVt9Z31VvaZ91z5h/v8/ZAAGwNyBXEH/AgACnoKcArxCRcJ+we5BmkFHQTfArEBkQB3/1f+K/3u+6T6V/kY+P72Jfan9Zv1E/YT95j4kPrf/GH/7QFYBHwGOQh4CS8KYAoVCmQJZgg3B/AFpARjAzICEAH5/+D+v/2O/E77BfrB+Jf3oPb39bX17vWt9vL3svnV+z3+wAA3A3gFYQfXCMoJNgoiCp8JxAisB3EGKgXnA7MCjwF3AGT/S/4m/fH7r/pr+Tb4KPdb9un16PVm9mv37/jh+ib9mf8RAmgEdwYeCEoJ8gkWCsUJEgkWCOwGrQVrBDMDDALzAOP/0v63/Y38VfsU+tr4u/fQ9jP2/PU+9gL3SPgF+iD8e/7tAFADfAVQB7IIlAnyCdUJTglzCF8HKwbtBLQDiQJuAV4AU/9B/iL99Pu6+n/5VfhT95H2KvYy9rj2wPdD+S/7af3O/zQCdgRvBgIIHAm1Cc4JdwnCCMgHpAZsBTMEBQPnAdcAz//E/rD9jfxc+yT69Pjg9wD3b/ZC9oz2Vfec+FX6aPy2/hcBZwN/BT4HjAheCbAJign/CCUIFQfoBbIEggNgAk4BRgBC/zf+H/34+8b6lPl0+H33x/Zq9nz2CPcT+JT5e/uq/QAAVAKCBGYG5gfuCHgJiAkqCXQIfQdeBi4F/gPaAsQBvAC7/7j+qv2N/GT7NPoN+QT4MPep9ob22Pam9+74o/qu/O7+PwF8A38FKgdmCCgJbglBCbMI2QfNBqcFeQRTAzoCMAEwADP/Lv4c/fz70vqp+ZP4p/f89qr2xPZW92T44/nD++j9LgBvAoUETwa1B6YIHQkfCboIAQgOB/gF1ASyA50ClwGeAKz/uP66/bD8m/uC+nT5hPjI91b3Q/eb92b4oPk6+x/9Mv9OAVMDHwWYBqoHSwh9CEkIvwf0Bv8F9ATlA98C5gH6ABgAOf9T/mP9Z/xk+2T6ePmx+Cf46/cO+Jn4jPng+oT8Xv5PADoC/gOABakGbgfLB8QHZwfEBvEFAgUJBBIDJwJJAXUAqP/Y/gD+Hf0x/EP7X/qW+fv4ofiY+Oz4oPmx+hT8s/12/z8B8gJyBKoFigYKBy0H+gZ/BtAF/gQcBDcDWgKJAcQABQBJ/4f+vP3o/A78OPtz+tD5Yfk1+Vr51vmq+s37Mv3C/mQA/gF1A7IEpAVBBocGewYnBpsF5wQeBE0DgAK8AQQBVACp//v+R/6J/cX8//tE+6D6I/re+d35KfrG+q/72vw1/q3/JgGLAsUDwQRzBdYF7AW8BVMFvgQPBFQDlwLiATYBlAD5/13/vf4W/mf9tPwG/Gf75PqO+m/6lPoA+7P7p/zP/Rj/bQC6AegC5gOlBB8FUgVCBfkEhATvA0sDoQL6AVwBxwA5AK7/If+P/vX9V/24/CL8oPs/+wz7EftU+9j7mfyN/af+1v8EASACGAPdA2YErwS8BJAEOAS/AzEDmwIFAnQB7ABsAPD/df/1/nD+5f1Y/c/8U/zv+677m/u9+xf8qvxu/Vr+X/9rAG8BWgIdA64DCQQrBBoE3QN+AwkDhwICAoABBQGRACMAuP9K/9j+Yf7m/Wz9+vyY/FD8Lfw1/G381/xw/S/+Cv/z/9kAsQFrAv4CYgOVA5oDdQMvA9ECZALxAX8BEQGrAEoA7f+P/y//y/5i/vn9k/03/e/8wvy3/NX8Hf2O/ST+1f6Z/18AHwHKAVcCvwL9AhMDAwPTAooCMgLSAXABEQG3AGMAEwDF/3b/I//N/nT+HP7L/Yf9Vv1A/Un9dv3F/TX+wP5e/wMApwA+AcABJAJnAogCiAJrAjcC8wGlAVQBBAG4AHEALgDu/63/a/8m/97+lv5R/hX+5f3J/cX93f0R/mH+yP5C/8X/SgDKADoBlQHXAf0BCAL7AdgBpwFrASsB6wCtAHIAPAAIANb/o/9u/zf///7J/pb+bf5R/kX+Tv5t/qL+6v5C/6T/CgBuAMkAFgFRAXYBhwGEAXABTwElAfUAxQCVAGgAPgAXAPP/zf+n/4D/WP8w/wv/6v7S/sX+xf7V/vT+Iv9c/5//5/8tAHAAqgDXAPcACAELAQIB7gDTALMAkgBxAFIANQAbAAIA6//S/7r/of+I/3D/W/9L/0D/Pv9F/1T/bf+O/7T/3v8HAC8AUgBvAIMAjwCTAI8AhQB3AGYAUwBBADAAIQATAAYA+//w/+X/2//Q/8f/v/+4/7X/tP+3/77/x//U/+H/7//9/wgAEgAZAB4AHwAeABsAFwASAA4ACQAGAAMAAQAAAAgAIQBFAG4AlgC1AMcAygC/AKgAiABhADQAAwDL/4j/OP/c/nj+Ef61/W/9UP1j/bH9Ov76/uL/3ADUAbECXgPOA/kD4wOWAx4DjgLyAVQBuAAdAH3/zv4M/jj9WfyA+8X6Q/oW+lP6Bvsu/Lj9h/9wAUoD5gQiBugGLgf9BmgGjQWHBHIDXgJUAVEAS/80/gX9vPtl+hn5+/cz9+v2Q/dL+P/5Rvzy/sYBgQTkBroI4QlQChEKQQkICJMGBwWAAwgCnQA0/7n9IPxn+pv42/ZW9UL00/M39IL1s/en+ib+3gF8BakIIgu5DF4NHQ0dDJAKsQiyBrcE0gIBATf/W/1d+zf5+fbH9Njyb/HQ8DDxr/JM9d/4Jf27AToGNgpbDWwPVRAgEPsOIw3gCnAIBAayA30BU/8Z/bn6LPh/9dvygfC+7uPtM+7W783y8fby+14BuwaLC2IP+hEzExcT2BG/Dx4NQgplB6gEDgKH//L8NfpD9yv0GPFQ7i7sDutB6/jsO/Dg9I/6ygACB6YMOBFgFPYVABa0FGISag8mDNwItAW2AtL/5fzO+X32/fJ870bswOlU6F7oG+qZ7a/y//gAAA8HiQ3bEp0WnBjZGIsXCxXDERsOZgrUBnQDMwDw/IP51vXz8QbuY+p257XliuU/5+nqYvBG9wL/4wYyDkoUsBgjG6AbXBq4FygUIhADDAUIQASpAB39bvmF9WXxPO1e6TnmSuT/46XlVenp7vv19P0ZBrANDRSwGFQb9BvHGiwYnRSQEGoMagioBBgBl/35+SP2FPL17RPq2ubD5EDkouUI6VPuKfX3/AoFpgwfE/AXzRqpG7QaSBjaFOMQyAzMCA4FgwEN/oD6vPa/8qvux+p850HlieSn5cToyO1f9AH8/gOdCy8SKxdAGlgbmxpeGBQVMxEkDS4JcgXtAYH+A/tS92fzXu966x/ow+XY5LbliuhG7Z/zE/v3ApUKPhFjFq0ZABt7Gm4YSRWAEX0NjQnVBVUC8v6C++P3CvQO8CzsxOhJ5i3lzOVa6M/s6PIs+vUBjwlLEJcVFRmiGlUaehh5FckR1Q3rCTYGugJg//77cfip9Lrw3Oxp6dLmiOXr5TPoYew68kz59wCMCFgPyBR4GD4aKRp/GKUVEBIqDkgKlgYeA8z/dvz6+EX1ZPGL7Q/qXefo5RHmFuj965bxdPgAAIoHZA72E9cX1Bn3GX8YzRVTEn4Oogr0BoADNADs/ID53fUK8jfuters507mP+YB6KPr+/Ck9w7/jAZwDSETMBdkGb8ZeRjvFZISzg78ClEH4AOaAF79Avpw9q3y4u5a63zouOZ05vXnU+tp8Nz2Iv6QBX0MShKFFu4YgBltGA0WzhIcD1MLrQc/BP8Azf2A+gD3TfOK7//rD+kn57Dm8ucM6+DvHPY7/ZkEigtxEdYVcxg8GVwYJhYGE2gPqQsHCJwEYQE5/vv6jPfp8zDwpOyj6Zrn8ub3587qYe9l9Vv8pAOYCpYQIxXyF/IYRRg7FjoTsQ/8C18I+ATCAaP+c/sV+IL00/BH7TjqEeg65wTomerr7rX0gvu0AqcJug9sFG0XohgoGEoWahP3D04MtwhSBSACCv/n+5n4F/V08entzuqK6IfnGeht6n7uDvSv+skBuQjdDrIT4hZMGAYYVBaXEzoQngwMCasFfQJu/1j8Gvmo9RLyiu5l6wfp2uc16ErqGu5w8+P54gDMB/8N9RJTFvAX3hdZFr8TehDsDGEJAgbYAtD/xvyY+Tb2rPIp7/zrh+ky6FjoL+q/7dryHvkAAOEGIQ02Er8VjxewF1gW4xO3EDgNtAlYBjEDLwAx/RL6wPZE88fvk+wJ6o/ogugc6m3tTPJg+CP/+QVCDHQRJxUpF3wXUxYDFPEQgg0FCq0GiQONAJn9ifpH99nzY/Aq7Yzq8Oiy6BLqI+3H8ar3TP4TBWQLrxCLFL4WQxdJFh4UJxHJDVUKAAfgA+kA/v38+sr3avT88MHtEutV6ejoD+ri7Evx+vZ5/TEEhwrpD+sTTRYFFzkWNRRbEQ4OowpSBzUEQgFh/mz7Svj59JPxVu6Z677pJOkT6qrs1vBT9q38UwOqCSIPSBPYFcEWJBZHFIoRUA7vCqMHiASaAcH+2fvH+IT1KPLs7iHsKupm6R/qeuxr8LP15/t4As8IWQ6hEl4VeBYKFlUUthGQDjoL8wfaBPEBH/9D/ED5DPa78oDvquyZ6q3pMupS7AfwG/Um+6EB9QePDfgR4BQqFuoVXhTfEc0OgwtBCCsFRQJ7/6r8tfmR9krzEvA07Qvr+elL6jHsrO+K9Gz6zgAcB8UMTBFdFNYVxRVjFAMSCA/KC44IewWYAtX/Dv0o+hL32POk8L3tgOtJ6mvqGexZ7wH0uPkAAEYG+gudENYTfhWcFWMUJBJADw8M2gjJBeoCKwBw/Zf6kPdi9DPxR+72657qkuoI7A7vgPML+Tf/cgUvC+wPTBMhFW0VXhRBEnQPUgwkCRcGOgOAAM/9A/sL+Or0wfHR7m7s9uq+6v7ry+4H82X4cv6hBGQKOQ++Er8UORVUFFoSpg+TDG0JYwaJA9QAK/5t+4P4b/VN8lrv6OxT6+/q/OuQ7pXyxfey/dMDmgmEDiwSWBQAFUYUbxLVD9IMtAmuBtYDJgGG/tP7+Pjw9dfy4+9j7bLrJusA7FzuK/Is9/j8CAPRCM4NlxHtE8IUMhSAEgAQDw36CfgGIgR2Ad3+Nvxp+W/2X/Nr8N/tFexi6wvsMO7J8Zr2Q/xAAgkIFw3/EH4TfxQaFIwSKBBJDT4KQAdtBMUBM/+X/Nf56/bl8/LwXO567KPrHOwM7m7xD/aT+3wBQgdeDGQQCxM4FP4TlRJNEIENgAqIB7cEEgKH//X8Q/pl92j0ePHa7uLs6Osz7O7tG/GM9en6vAB9BqYLxw+UEuwT3BOZEm8Qtg3BCs4HAAVeAtj/Uf2r+tv36fT98VjvTO0x7FDs2O3P8A/1RvoAALkF7QonDxkSmxO2E5kSjRDpDQALEwhHBagCJwCq/RH7Tvhn9YDy1e+47X7sc+zJ7YvwmfSo+Un/+AQ0CoYOmhFGE4sTlBKnEBkOPQtWCI4F8QJ1AAD+c/u++OP1AfNT8Cbuz+yb7MDtTvAq9BD5lf45BHsJ4w0ZEe0SXBOLEr4QRg55C5kI0wU5A8EAVf7T+yv5XPaB89Dwle4j7cjsve0Y8MLzfvjm/X0Dwgg+DZQQjxIoE34S0RBxDrIL2ggYBoADDAGn/jH8lvnT9v/zTfEF73rt+uzB7envYvPz9zz9xAILCJgMDBAuEvASbRLgEJkO6QsZCVsGxQNVAff+i/z9+Ub3e/TJ8Xfv1O0x7cvtwO8I8273l/wOAlQH8QuBD8gRsxJXEuwQvQ4eDFgJnQYKBJ0BRf/k/GL6t/f19EXy6e8x7mzt2+2f77Xy7/b3+1sBnwZJC/QOXxFyEj0S8xDfDlEMlAneBk0E5AGR/zn9xPom+Gz1v/Jb8JDuq+3w7YTvafJ29lz7qwDrBaAKZQ7yECwSHhL3EP4OggzPCR4HjwQpAtz/jf0j+5L44vU4887w8O7u7QrucO8k8gX2xvoAADkF9wnTDYIQ4xH7EfcQGQ+wDAkKXQfRBGwCJADe/YD7+/hV9q/zQfFT7zTuKu5i7+bxmfU2+ln/iAROCUANDxCVEdQR8xAxD9wMQQqbBxEFrwJrAC3+2vth+cb2JfSz8bfvfu5P7lrvrvE09az5tf7aA6YIqwyYD0QRqRHrEEYPBg13CtgHUQXxArAAev4x/MX5Nfea9CbyHPDL7njuV+998dX0J/kV/i8D/gcUDB8P7hB6Ed8QVw8tDasKEwiPBTED9QDF/ob8Jvqh9w31l/KD8Brvpu5b71LxffSo+Hr9hgJWB30Low6VEEYRzxBlD1EN3gpNCMwFcQM3AQ7/2fyE+gr4fvUJ8+rwbO/Y7mTvLfEr9C744/zfAbAG5AolDjkQDxG7EG8Pcg0OC4YICQavA3kBVv8q/eD6cvjt9XnzUvHB7w3vcu8P8eDzu/dR/DwBCgZLCqQN2Q/TEKMQdg+RDT0LvQhEBuwDuQGb/3j9OfvW+Fr26PO78RfwR++G7/fwm/NN98T7nABmBbEJIQ12D5QQhxB6D60NaQvzCH8GKQT4Ad//xP2Q+zn5xfZX9CPycPCE757v5PBc8+X2PPsAAMMEFwmcDA8PURBnEHoPxg2TCycJuAZlBDYCIQAO/uX7mPku98T0jPLK8MTvu+/X8CPzg/a4+mf/IwR9CBYMpg4KEEQQdg/cDbsLWgnwBp8EcwJhAFb+N/z2+ZX3MPX18iXxB/Dc79Dw8PIn9jr60v6EA+QHjgs6DsAPHBBvD+8N4QuMCScH2QSvAqEAnP6H/FH6+vea9V3zgfFN8ALwzvDD8tD1wflA/ucCSgcFC8sNcg/xD2QP/g0FDLwJXgcSBekC3wDh/tT8qfpd+AP2xfPf8ZbwLPDR8JzygPVN+bP9TQKxBnsKWg0hD8IPVQ8LDiYM6gmSB0oFIwMcAST/IP3/+r34avYs9D3y4fBZ8NnwevI19d74Kf21ARkG8AnnDMwOkA9DDxUORAwWCsYHgQVcA1gBZf9p/VP7G/nP9pL0nPIu8Yrw5vBf8vD0dPik/CABggVkCXIMdQ5ZDy0PGw5gDEAK+Qe3BZQDkgGk/7H9pft3+TP3+PT78n3xv/D48EjysfQQ+CP8jgDtBNgI+gsaDiAPFA8eDnoMaQoqCO0FzAPMAeL/9v30+9H5lfdd9VvzzfH28A7xN/J49LH3p/sAAFgESwiBC70N4g73Dh4OkAyPCloIIQYCBAQCHgA6/kH8KPr198D1uvMf8jHxKPEs8kT0WPcv+3X/xgO/BwYLXQ2iDtYOGw6kDLQKiAhUBjcEPAJZAHz+jPx9+lP4I/Ya9HPybvFH8SXyFfQE97z67f41AzIHiwr6DF4Osg4UDrYM1gq1CIcGbARyApMAvP7V/ND6rviE9nn0x/Ku8WnxI/Ls87X2Tfpo/qYCpgYNCpYMFw6LDgoOxAz3CuEIuAagBKgCywD6/hz9IfsI+eP22PQc8/Dxj/Em8snzbPbj+ef9GQIbBo8JLgzNDWAO/Q3QDBULCwnoBtME3QIDATf/Yf1w+2D5Qfc29XLzNfK58S7yqvMo9n75af2PAZAFEAnFC4ANMg7sDdgMMQszCRgHBQURAzoBcv+k/bz7tvme95P1yfN78uXxOfKR8+n1Hvnw/AcBBwWRCFoLMA0BDtgN3gxKC1oJRgc3BUQDbwGs/+X9B/wK+vn38PUg9MPyFfJK8n3zr/XD+Hr8ggB+BBEI7QreDMwNwQ3hDGELfwlzB2cFdgOjAeX/JP5P/Fz6UvhM9nf0DPNI8l7ybfN79Wz4CfwAAPcDkQd/CogMlA2nDeEMdguiCZ4HlwWoA9cBGwBi/pX8rPqp+Kf2zvRX837ydvJi80v1Gvib+4H/cQMRBw8KMQxZDYkN3gyIC8MJyQfGBdkDCgJRAJ7+2vz5+v/4APcl9aPztvKS8lzzIfXO9zL7Bf/tApEGngnXCxsNaA3YDJgL4wnyB/QFCQQ7AoYA2P4c/UX7U/lZ93z18PPw8rHyW/P89Ib3zfqM/moCEQYsCXsL2gxEDc8MpQsAChkIIQY4BGwCugAR/139j/ul+bD30vU+9Czz1PJd89v0Q/dt+hb+6gGSBbgIHQuXDB0NwgywCxwKQAhNBmcEnALsAEn/nP3W+/X5Bvgo9oz0avP58mTzv/QF9xD6o/1sARMFRQi9ClEM8wyzDLgLNQplCHgGlQTMAh4Bf//Z/Rz8RPpa+H322/Sr8yLzb/Oo9Mz2ufk0/fAAlgTQB1sKCAzGDKEMvQtMCogIogbCBPoCTwG0/xT+YPyQ+q340vYq9ezzTvN+85b0l/Zl+cn8dgAZBFwH+Am9C5YMjAzAC2IKqgjLBu4EKAN/Aef/Tv6i/Nv6/vgm93r1L/R885DziPRn9hb5YvwAAJ4D5waTCW8LYwx0DMALdQrKCPMGGgVWA64BGQCG/uL8I/tO+Xn3yfVz9K3zpvN+9Dz2zPj++4z/JANyBi0JHwstDFkMvQuFCugIGgdEBYID3AFKAL3+IP1q+5z5yvcZ9rn04PO/83j0FfaG+J77G/+rAv0FxgjNCvULOwy3C5QKBQk/B24FrgMJAnoA8v5d/a/76fkb+Gj2//QV9Nzzd/Tz9UT4Qvus/jQCiQVdCHkKugsaDK8LoAogCWMHlwXZAzYCqQAm/5j98vs0+mv4t/ZG9Uz0/PN59Nb1B/jq+kH+vwEVBfUHIwp8C/cLpAupCjkJhgfABQQEYgLYAFn/0f00/H36ufgF9471hfQe9H/0vPXP95b62P1MAaEEiwfLCTwL0AuWC7AKUAmoB+cFLgSNAgUBiv8J/nT8xPoG+VP31vXA9EP0ifSn9Zr3Rvpz/dsALwQhB3IJ+gqnC4ULtQplCcgHDQZXBLgCMQG6/z/+sfwK+1L5oPce9vz0a/SX9Jb1avf6+RH9bAC9A7YGGAm1CnsLcgu4CngJ5wczBn8E4QJdAen/dP7u/E77nPnt92b2OfWV9Kf0ifU/97L5s/wAAEwDTAa8CG4KTQtcC7gKigkECFcGpwQLA4gBFgCn/ij9kfvl+Tj4r/Z39cL0vPSA9Rf3bvlY/Jb/3QLhBV8IJQocC0QLtQqZCSAIegbOBDMDsgFDANn+Yf3R+yz6g/j39rb18fTT9Hv19PYu+QD8L/9vAncFAQjaCegKKAuwCqYJOgicBvQEWwPbAW8ACv+Y/RD8cvrM+ED39vUh9e30evXV9vL4rPvK/gMCDAWiB44JsgoKC6gKsQlTCL0GGgWDAwQCmgA5/879Tvy2+hX5iPc39lP1CvV89br2uvhc+2j+mAGiBEIHPwl6CuoKngq6CWkI3QY+BaoDLALFAGf/Av6J/Pn6XPnP93j2h/Up9YL1o/aH+A/7Cf4vATkE4QbvCEAKxwqSCsAJfwj8BmIF0ANUAu4Alf81/sP8Ovuj+Rb4uva89Uv1i/WQ9lf4xvqt/cgA0QOBBp4IAwqhCoMKxQmSCBkHhQX1A3oCFgHA/2f+/Px6++j5XPj89vP1b/WX9YD2K/iB+lP9YgBpAyAGSwjECXkKcQrHCaQINQenBRoEoQI+Aev/l/4z/bj7K/qi+D73K/aW9ab1dPYD+D/6/fwAAAIDvgX4B4QJTwpdCscJswhQB8gFPgTGAmUBFADG/mj99Ptu+uf4gPdk9r/1ufVs9t/3Afqq/KD/nQJdBaMHQQkiCkcKxAnBCGkH6QViBOsCjAE9APP+nP0v/K/6K/nC95326fXO9Wj2v/fH+Vr8Qf84AvwETQf9CPMJLgrACc0IgQcIBoUEEAOyAWUAIP/O/Wn87/pu+QT42PYV9ub1Zvaj95H5Dvzl/tUBmwT2BrcIwgkSCrkJ1wiYByYGpwQ0A9cBjQBL///9ofwt+7D5RvgT90P2APZo9or3XvnE+4z+dAE6BJ8GcAiPCfUJsAnfCKwHQwbJBFcD+wGzAHX/L/7X/Gr78vmH+E73cvYd9m72dfcv+X77Nf4UAdoDRwYnCFkJ1QmkCeUIwAdfBukEegMfAtkAnv9e/gz9pfsy+sj4ivej9jz2dvZk9wP5PPvh/bYAewPvBdwHIgmyCZYJ6QjRB3oGCQWcA0MC/gDG/4v+QP3f+3H6CPnH99X2XfaB9lb32/j8+o/9WgAcA5YFkQfpCI4JhgnrCOEHkwYoBb4DZgIiAe3/t/5y/Rj8rvpI+QP4CPeA9o/2S/e3+MH6Qf0AAL8CPQVFB64IZwl0CesI8AesBkYF3wOIAkYBEwDh/qL9T/zr+of5P/g896X2oPZD95b4iPr1/Kj/YgLkBPcGcQg+CWAJ6Qj8B8MGZAUABKoCaQE4AAv/0v2F/Cb7xfl7+HD3zPaz9kD3ffhZ+rH8U/8BAn8EkgYUCO0IHQm2CNoHrgZcBQIEtgJ/AVkAOv8T/tr8kPtD+gr5CPhi9z33sffH+HT6m/wN/5IB8QPyBW0HTQiNCD0IegdoBi4F6QOwAooBdgBp/1X+M/0A/Mf6n/ml+P73y/ck+Bb5l/qO/NL+LQFsA1kFzAawB/4HwgcXBx8G/ATNA6YCkQGNAJP/k/6G/Wn8Rfst+j35lvhY+Jr4avnB+or8oP7TAPACxwQxBhYHbwdGB7MG0gXHBKwDmAKUAaEAt//L/tL9y/y8+7X60Pkr+eP4EvnC+fL6kPx5/oMAfgI9BJsFgAbiBsoGTAaDBY4EiAOHApQBsQDY//3+Gf4n/Sz8N/te+rz5bvmL+R/6Kvue/Fz+PAAWArwDDAXtBVcGTgbjBTEFUgRhA3ICkAG9APT/K/9a/nz9lvyy++b6Sfr3+QT6f/po+7P8R/4AALYBQgOCBF8FzgXSBXoF3AQTBDYDWgKIAcUACwBU/5X+zP35/Cf8aPvS+n36fvri+qz70fw8/s3/YAHRAgAE1QRHBVYFDwWFBNEDCAM+An0ByQAfAHj/zP4V/lb9lvzl+1f7Afv4+kf79Pv1/Dn+pP8TAWgChANQBMME2wSjBCwEjAPXAh8CbwHKAC8AmP/9/ln+rf3//Fz81/uC+3H7r/tA/CD9Pv6D/88ABwIPA9ADQgRhBDYE0QNEA6MC/QFdAccAOwC0/yn/l/7+/WL9zvxS/AH86fsX/JH8Uf1M/mv/lACvAaECVgPEA+gDyQN0A/oCawLXAUgBwQBEAMz/Uf/Q/kn+vv06/cn8e/xg/IH85fyI/WD+W/9iAF8BOgLhAkoDcQNcAxYDrQIxAq8BLwG4AEkA3/90/wT/jv4V/qD9O/3z/NX86/w8/cT9fP5U/zkAFwHaAXIC0wL8AvACtwJfAvQBgwEUAawASwDv/5P/M//O/mb+Af6o/Wb9SP1W/ZX9BP6e/lX/GADYAIIBCAJhAooChAJXAg8CtQFUAfUAnABJAPz/rv9d/wn/sf5c/g/+1v25/cD98P1J/sb+Xf8AAKEAMQGlAfMBGQIZAvcBvAFzASMB1ACKAEUAAwDF/4P/Pv/3/rH+cv5B/if+Kf5N/pL+9P5s//D/cgDoAEgBigGsAa8BlgFpAS8B7wCwAHQAPQAJANj/pf9v/zj/Af/P/qj+kv6S/qv+3f4n/4L/5/9LAKYA8QAmAUIBRgE1ARQB6AC5AIkAWwAyAAsA5//C/5v/c/9M/yj/C//6/vn+Cf8s/1//n//m/ywAbACiAMcA3ADfANQAvgCgAH8AXwBAACQACgDz/9v/w/+q/5H/e/9p/1//Xv9o/33/nP/C/+v/FAA6AFgAbgB5AHoAdABnAFYARAAyACIAEwAGAPz/8P/m/9v/0v/J/8P/wP/C/8f/0P/c/+r/+P8EAA4AFgAZABoAGAAUAA8ACgAGAAMAAQAAAAsAKgBTAHkAkgCXAIoAbgBIABsA5v+k/1L/8f6L/jL+//0L/mb+Dv/y/+0A2QGNAu4C9QKtAi8ClgH4AFwAvv8Q/0n+bP2S/OL7jvvC+5T8+f3F/7ABbAOxBFYFVAXGBNsDyAKzAakApP+M/lP9/fuu+qP5J/l5+bf60Px9/1QC4gS/BrAHrgfgBo4FBAR5AgIBlv8X/m/8o/rg+Hj3zPYy99H4kfsY/9kCOwa2CPwJAgr8CEgHSQVJA2YBlv+y/Z77Xfkn9171ffTt9OL2QPqZ/kEDdweWCjgMTwwZCwgJlwYjBNUBof9b/d76LPiC9VfzOvKs8uz03fgA/ooDlwheDGUOlQ42Dc4K7gcIBU8Cuf8S/S/6Dvfz82PxBfBu8O/yafdO/bYDmgkODoEQ0xBTD5kMTQn2BdMC3P/X/JH5BPZ48oLv3e027uzw5fWE/MYDgAqnD40SCRNvEWgOtAruBmIDCQCq/AP5DfUS8bPtw+sE7ObuUvSi+7kDSgsmEYcUNhWKEzwQIwzvB/oDQwCJ/IX4KPS/7/jruOnY6dzssvKq+pED+AuNEm8WWRejFRQSmg35CJ0EhwB1/Bb4VfOA7k/qu+e058/qBfGd+U4DiQzcE0UYcRm5F+8TGA8NCkkF1gBt/Lb3lPJV7brozuWZ5cLoTO97+PAC/wwRFQgafxvLGc0VnBApC/8FLwFx/Gj39/Fq7IjnZuQY5E3nCu6L92QC2AxCFXoaFRxqGmAWGBGLC04GdwHB/Mr3a/Ln7P7nwORB5DjntO3+9rcBJwyoFAoa2BtdGnkWRxHGC40GvAER/Sv43fJk7XXoHOVu5CfnYu129g0BeAsNFJkZmRtOGo8WdRH/C8wGAAJg/Yr4TfPe7evoeuWe5BrnFe3x9WYAyQpyEyUZVxs9GqQWoRE3DAkHQwKt/ef4vPNY7mHp2OXQ5BHnzOxw9cL/GwrWEq8YEhsoGrYWzBFuDEYHhAL4/UL5KPTQ7tfpOOYF5Qznh+z09CD/bgk5EjgYzBoSGsYW9hGlDIEHxQJC/pv5k/RH703qmeY95QvnRux79IL+wwidEcAXghr4GdQWHhLaDL0HBQOL/vP5+/S878Lq++Z35Q3nCuwG9Ob9GggAEUUXNxrdGeAWRBIODfcHRAPT/kn6YvUw8DfrXue05RPn0uuV8039cQdjEMoW6Rm/GeoWahJCDTEIggMZ/536x/Wi8Kvrwufz5Rznn+sp87f8ywbGD0wWmRmeGfIWjRJ0DWkIvwNe/+/6KvYT8R7sJug05innb+vA8iX8JgYpD84VRxl7GfcWrxKmDaII/AOi/0D7jPaC8ZHsi+h35jrnQ+tb8pX7gwWMDk4V8xhWGfsWzxLWDdkINwTk/4/76/bw8QPt8ei85k3nHOv68Qn74QTwDc0UnBguGfwW7hIFDhAJcgQlAN37Sfdc8nTtV+kD52Tn+Oqd8YD6QgRTDUsURBgEGfsWCxMzDkUJrARlACn8pPfG8uTtvelM537n2OpE8fr5pQO4DMkT6RfXGPgWJhNhDnoJ5QSkAHP8//cv81PuI+qX55rnvOrv8Hf5CQMcDEUTjRepGPMWQBONDq8JHQXjALz8V/iW88Luiurj57rnpOqe8Pj4cAKCC8ASLxd3GOsWWBO3DuIJVQUgAQT9rvj88y/v8eow6NznkOpR8Hz42QHoCjsSzxZEGOIWbhPhDhUKjAVcAUr9Avlg9JvvWOt/6AHof+oI8AT4RAFPCrURbRYOGNYWgxMKD0cKwwWXAY/9VvnC9AfwvuvQ6CnocerC74/3sgC3CS8RChbXF8gWlRMxD3kK+AXSAdP9p/kj9XHwJewh6VPoZ+qB7x33IQAgCagQpRWdF7gWphNXD6kKLQYLAhX+9/mC9drwi+xz6YDoYepD76/2lf+JCCAQPxVhF6YWtRN8D9kKYgZEAlb+Rvrf9UHx8ezH6a/oXuoJ70T2Cv/0B5gP1xQiF5EWwxOfDwcLlQZ8Apb+k/o79qjxV+0b6uDoXurS7t31gf5gBxEPbhTiFnoWzhPBDzULyAazAtX+3vqV9g3yvO1x6hPpYeqg7nn1+/3OBokOAxSgFmIW2BPiD2IL+wbpAhL/KPvu9nHyIe7H6knpZ+px7hj1d/08BgAOmBNcFkcW4BMCEI8LLAcfA0//cPtF99Pyhu4d64DpcepF7rv09vytBXgNKxMWFioW5hMgELoLXQdTA4r/t/ua9zXz6u5067npfeod7mL0ePweBfAMvRLOFQsW6hM9EOULjgeHA8T//Pvu95TzTe/M6/TpjOr57Qz0/fuRBGgMThKEFekV7BNYEA4MvQe7A/7/QPxA+PPzr+8k7DHqnurY7bnzhPsGBOEL3hE4FcYV7RNyEDcM7QftAzUAg/yQ+FD0EfB97G/qs+q67WrzD/t9A1oLbRHrFKEV6xOLEF4MGwgfBG0AxPzf+Kz0cvDV7K/qyuqg7R7znPr1AtMK+xCcFHkV6BOiEIUMSQhRBKMABf0t+Qb10vAu7fDq5OqJ7dbyLPpvAk0KiBBLFFAV4xO4EKsMdgiCBNkAQ/15+V/1MvGH7TLrAOt17ZHyvvnrAccJFRD5EyUV2xPMENAMogiyBA0Bgf3D+bf1kPHg7XbrH+tk7U/yVPloAUIJoQ+mE/gU0hPfEPMMzgjhBEEBvv0M+g327vE67rvrQOtX7RHy7fjoAL0ILQ9QE8gUxxPwEBYN+QgQBXQB+f1U+mH2SvKT7gHsY+tM7dbxifhqADoIuA76EpcUuxMAETgNJAk+BacBM/6a+rX2pvLr7kjsietF7Z7xJ/jv/7cHQw6iEmQUrBMOEVgNTQlsBdgBbP7f+gf3APNE74/ssOtA7Wrxyfd1/zUHzg1JEjAUmxMaEXgNdgmZBQkCpP4i+1f3WvOd79js2us/7Tnxbff9/rQGWA3uEfkTiRMlEZYNnwnGBTkC2/5l+6b3svP17yLtBexA7QvxFfeH/jQG4gyTEcETdBMvEbMNxgnyBWkCEf+l+/T3CfRM8GztMuxE7eDwv/YU/rYFbAw2EYcTXhM2Ec8N7QkdBpgCRv/l+0D4YPSk8LbtYexK7bjwbfaj/TgF9gvYEEsTRhM9EeoNEwpIBsYCev8j/Iv4tfT78ALukuxT7ZTwHfY0/bwEgAt5EA0TLBNBEQQOOQpyBvMCrf9g/NT4CPVR8U7uxOxf7XLw0fXI/EEECgsaEM4SERNEER0OXQqcBiAD3/+c/Bz5W/Wn8Zru9+xt7VTwh/Ve/MgDlQq5D44S8xJGETQOgQrFBkwDEADW/GP5rfX88ebuLO197TjwQfX2+08DHwpXD0wS1BJFEUoOpAruBngDQAAQ/aj5/fVQ8jPvY+2Q7SDw/fSR+9kCqgn1DggSsxJDEV8OxgoWB6MDcABI/ez5TPak8oDvm+2l7QrwvfQu+2QCNgmSDsMRkBJAEXMO5wo9B84DnwB//S/6mvb38s3v0+287ffvf/TO+vABwQgvDn0RbBI7EYUOBwtkB/gDzQC1/XD65vZK8xrwDe7W7efvRfRw+n4BTgjLDTURRRI0EZYOJwuLByEE+wDq/bD6Mveb82jwSe7x7drvDfQV+g4B2gdmDewQHhIrEaYORguwB0oEJwEe/u/6fPfs87Xwhe4P7s/v2PO9+Z8AaAcBDaIQ9BEhEbQOYwvVB3MEVAFR/i37xfc89ALxwu4u7sfvpvNn+TMA9gacDFYQyREVEcEOgAv6B5sEfwGD/mn7DfiL9E/x/+5P7sHvd/MT+cn/hQY2DAoQnBEIEc0OnAseCMIEqgG1/qT7U/jZ9JzxPu9y7r7vSvPC+GD/FQbQC7wPbhH5ENcOtwtBCOkE1AHl/t77mPgm9ejxfe+W7r7vIfN0+Pj+pQVqC20PPhHoEOAO0QtkCBAF/QEU/xf83Phy9TTyve+97sDv+vIo+JP+NwUECx0PDBHWEOgO6guGCDUFJgJD/0/8H/m+9YDy/u/k7sTv1vLf9zD+ygSeCswO2hDCEO4OAgynCFsFTwJw/4X8YfkI9szyP/AO78rvtfKZ98/9XQQ4CnsOpRCtEPMOGQzICIAFdgKd/7v8oflR9hfzgPA479PvlvJV92/98gPRCSgObxCWEPYOLwzoCKQFngLJ/+/84Pma9mLzwvBk797vevIU9xL9iANrCdUNOBB9EPgORAwICcgFxAL0/yP9Hvrh9qzzBPGR7+vvYfLV9rf8HwMFCYENABBjEPkOVwwmCewF6gIeAFX9W/on9/XzRvHA7/rvSvKZ9l78twKgCCwNxg9HEPgOagxECQ8GEANIAIf9l/ps9z/0ifHw7wvwNfJf9gf8UQI6CNcMiw8qEPYOfAxiCTEGNQNxALf90fqx94f0zPEg8B7wJPIo9rP77AHVB4EMTw8MEPIOjAx+CVMGWgOZAOf9C/v098/0D/JS8DPwFPL09WD7iAFxBysMEQ/rD+0OnAyaCXUGfgPBABX+Q/s2+Bb1UvKF8ErwB/LC9RD7JgEMB9QL0w7KD+cOqgy1CZYGogPoAEP+evt3+Fz1lfK48GLw/PGS9cH6xQCpBnwLkw6nD98OtwzPCbcGxQMPAW/+sPu3+KL12PLs8Hzw9PFm9XX6ZgBGBiULUg6CD9YOwwzpCdcG6AM1AZv+5fv1+Of1GvMi8Zjw7vE79Sz6CADjBc0KEA5cD8sOzgwBCvYGCwRaAcb+Gfwz+Sv2XfNX8bXw6vET9eT5rf+CBXQKzQ01D78O2AwZChUHLQR/AfH+TPxw+W/2oPOO8dTw6PHu9J/5U/8hBRwKig0MD7EO4AwwCjMHTgSjARr/fvyr+bH24vPF8fTw6PHL9Fz5+v7ABMMJRQ3iDqIO6AxGClEHcATHAUP/r/zm+fP2JPT98Rbx6/Gq9Bv5o/5hBGsJ/wy3DpIO7gxcCm8HkATqAWv/3/wf+jT3ZfQ18jnx7/GM9N34Tf4CBBIJuQyKDoAO8wxwCosHsQQNApL/Dv1Y+nT3p/Rt8l3x9vFw9KD4+v2lA7oIcgxcDm0O9wyECqgH0AQvArn/PP2P+rP36PSm8oPx/vFW9Gb4qP1IA2EIKgwtDlkO+QyWCsMH8ARRAt//af3G+vL3KPXf8qnxCPI+9C/4WP3tAggI4gv9DUMO+gyoCt4HDwVzAgMAlf37+i/4aPUZ89HxFPIp9Pn3Cv2SArAHmQvMDSwO+wy5CvgHLgWUAigAwf0v+2z4qPVS8/nxIvIW9Mb3vfw5AlgHTwuZDRMO+QzJChIITAW0AkwA6/1j+6f45/WM8yPyMfIF9JX3cvzgAQAHBQtlDfkN9wzYCisIagXUAm8AFf6V++L4JvbG807yQvL382b3KvyJAakGugoxDd4N8wzmCkQIhwX0ApIAPv7G+xz5ZPYA9HnyVfLq8zn34/szAVIGbwr7DMIN7wzzClwIpAUTA7QAZv73+1X5ofY69KXyafLg8w/3nvvfAPsFJArEDKQN6Az/CnMIwAUyA9YAjf4m/I353vZ09NLyf/LX8+f2W/uLAKUF2AmNDIUN4QwKC4kI3AVQA/cAs/5V/MT5Gveu9ADzlvLQ88H2Gvs5AE8FjAlUDGUN2QwUC58I+AVvAxgB2f6C/Pr5Vvfo9C7zr/LM85322/rq//oEPwkbDEQNzwwdC7QIEwaMAzgB/v6v/C/6kfci9V3zyfLJ83v2nfqa/6YE8wjhCyENxAwlC8kILgaqA1gBI//b/GP6y/db9Yzz5PLI81v2YvpM/1IEpgimC/0MuAwsC9wISAbHA3cBRv8G/Zf6BPiV9bzzAPPJ8z72KfoA//8DWQhqC9kMqgwyC+8IYgbjA5YBav8w/cn6PfjO9e3zHvPM8yL28fm1/qwDDQgtC7MMnAw3CwIJewb/A7QBjP9Z/fv6dfgH9h30PPPR8wj2vPls/lsDwAfwCowMjAw7CxMJlAYbBNIBrv+C/Sv7rPg/9k/0XPPX8/H1iPkk/goDcweyCmMMeww+CyQJrAY3BPABz/+p/Vv74/h39oD0ffPf89v1V/nd/boCJgd0CjoMaQxACzMJwwZSBA0C8P/Q/Yr7Gfmv9rL0n/Po88j1J/mY/WsC2QY1ChAMVQxAC0MJ2wZtBCoCDwD2/bj7Tvnn9uP0wvPz87b1+vhV/R0CjQb1CeULQQxAC1EJ8QaHBEYCLgAb/uX7gvke9xb15fP/86b1zvgT/dABQQa1CbkLKww/C14JBwehBGICTQBA/hH8tflU90j1CfQN9Jn1pPjT/IMB9QV1CYwLFAw8C2sJHQe7BH4CbABk/jz86PmK93r1L/Qd9I31fPiV/DgBqQU0CV4L/As5C3cJMgfUBJkCigCH/mf8GvrA96z1VfQt9IL1VvhY/O4AXgXzCC8L4ws0C4IJRwftBLQCpwCp/pD8S/r199/1e/Q/9Hr1Mvgd/KUAEwWxCP8KyQsuC4wJWgcGBc8CxADL/rn8e/op+BH2ovRT9HP1EPjk+10AyARvCM4KrgsnC5UJbgceBekC4QDs/uH8qvpd+EP2yvRn9G718Pes+xcAfgQtCJ0KkgsgC54JgAc1BQMD/QAN/wj92fqR+HX28vR99Gv10fd2+9L/NQTrB2sKdAsXC6UJkgdNBR0DGQEt/y/9B/vE+Kf2G/WU9Gn1tfdB+47/7AOpBzgKVgsNC6wJpAdkBTYDNAFM/1T9NPv2+Nn2RfWs9Gn1mvcO+0v/owNmBwUKNwsCC7EJtQd6BU8DTwFr/3n9YPsn+Qv3bvXF9Gr1gffd+gn/WwMjB9EJFgv2CrYJxQeQBWgDagGJ/579i/tY+Tz3mPXf9G31aveu+sn+FAPhBpwJ9QrpCroJ1AemBYADhAGn/8H9tvuJ+W33w/X69HL1VPeA+or+zgKeBmcJ0wrbCr0J4we7BZgDngHE/+T94Pu4+Z737fUW9Xj1QfdU+kz+iAJcBjEJsArMCr8J8QfQBbADuAHg/wb+Cfzn+c/3GPYz9X/1Lvcq+g/+QwIZBvsIjAq7CsAJ/wflBcgD0QH9/yf+MfwW+v/3Q/ZQ9Yj1HvcB+tT9/wHXBcQIZwqqCsEJDAj5Bd8D6gEXAEj+WfxD+i/4b/Zv9ZL1D/fa+Zr9uwGVBY0IQQqYCsAJGAgMBvUDAgIyAGj+f/xw+l74mvaO9Z31Ave1+WL9eQFSBVUIGgqFCr8JIwgfBgwEGgJNAIj+pfyd+o74xvat9an19/aS+Sv9NwERBR0I8wlxCrwJLggyBiIEMgJnAKb+y/zI+rz48fbO9bf17fZw+fX89gDPBOUHywlcCrkJOAhEBjgESgKBAMX+7/zz+uv4Hffv9cb15fZP+cH8tgCOBKwHoglGCrQJQQhVBk0EYQKbAOL+E/0d+xj5SPcR9tb13vYx+Y78dwBNBHMHeAkvCq8JSghmBmIEeAK0AP/+Nv1H+0b5dPcz9uf12fYU+V38OQANBDoHTgkXCqkJUQh3BncEjwLMABz/Wf1w+3P5oPdW9vr11fb4+C38/v/NAwEHIwn+CaIJWAiHBowEpQLlADj/ev2Y+5/5y/d59g320/bf+P/7wv+NA8cG9wjkCZoJXwiWBqAEuwL9AFP/m/2/+8v59vec9iH20vbG+NL7h/9OA44GywjJCZEJZAilBrME0QIUAW7/vP3m+/b5IfjA9jb20vaw+Kf7Tf8PA1QGngiuCYcJaQizBscE5wIsAYn/3P0M/CH6TPjk9kz21Pab+H37Ff/RAhoGcQiSCXwJbQjBBtoE/AJCAaP/+/0x/Ev6d/gJ92P21/aH+FT73f6UAuAFQwh0CXAJcAjOBu0EEQNZAbz/Gf5W/HX6ovgu93v22/Z1+C37p/5XAqcFFQhWCWQJcgjbBv8EJgNvAdX/N/56/J76zPhT95P24fZl+Aj7cv4bAm0F5gc4CVYJdAjnBhEFOgOFAe7/VP6d/Mf69vh496z26PZW+OP6Pv7fATMFtwcYCUgJdAjzBiIFTgObAQUAcf7A/O76IPme98b28PZI+MH6C/6kAfoEhwf4CDkJdAj+BjMFYgOxAR0Ajf7i/Bb7SfnD9+H2+fY8+KD62f1qAcAEVwfXCCkJcwgIB0QFdgPGATQAqf4D/T37cvnp9/z2A/cx+ID6qf0xAYcEJwe1CBgJcggRB1UFiQPbAUsAxP4k/WP7m/kP+Bj3Dvco+GL6ev34AE4E9gaTCAYJbwgaB2QFnAPvAWIA3/5E/Yj7w/k0+DT3G/cg+EX6TP3AABYExQZwCPMIbAgjB3QFrwMDAngA+f5k/a376/la+FH3KPcZ+Cn6H/2JAN0DlAZMCOAIaAgrB4MFwgMYAo4AEv+C/dL7E/qA+G/3NvcU+A/68/xTAKUDYgYoCMwIYwgyB5IF1AMrAqQAK/+h/fX7Ovqm+Iz3RfcP+Pf5yfweAG0DMQYDCLcIXQg4B6AF5gM/ArkARP++/Rn8YfrL+Kv3VvcN+N/5oPzq/zYD/wXdB6EIVwg+B60F9wNSAs4AXP/b/Tv8h/rx+Mn3Z/cL+Mr5ePy3//8CzQW3B4oIUAhDB7sFCQRlAuMAc//4/V38rfoX+ej3ePcL+LX5UvyE/8gCmwWRB3MISAhIB8cFGgR4AvcAi/8U/n780vo8+Qf4i/cM+KL5LfxS/5ICaQVqB1sIPwhLB9QFKgSLAgsBof8v/p/89/ph+Sf4nvcN+JD5Cfwi/10CNwVCB0IINQhPB98FOwSdAh8BuP9K/r/8HPuG+Uf4svcR+ID55vvy/igCBQUaBygIKwhRB+sFSwSvAjIBzv9k/t/8P/ur+Wf4x/cV+HH5xfvD/vMB0wTyBg4IHwhTB/UFWwTBAkYB4/9+/v78Y/vP+Yf43fca+GP5pfuW/r8BoQTJBvMHEwhUBwAGagTTAlkB+f+X/hz9hvv0+af48/cg+Fb5hvtp/owBbwSgBtcHBwhUBwkGeQTkAmsBDACw/jr9qPsY+sj4Cvgo+Ev5afs9/lkBPQR3BrsH+QdUBxMGiAT1An4BIQDI/lf9yvs8+uj4Ifgw+EH5TPsT/icBDARNBp4H6wdTBxsGlgQGA5ABNQDg/nT97Ptf+gn5Ofg5+Dj5Mfvp/fUA2gMjBoEH3AdRByQGpAQXA6IBSQD3/pD9DfyC+ir5UfhD+DD5F/vA/cQAqQP4BWMHzAdPBysGsgQnA7QBXAAO/6z9Lfyl+kv5avhO+Cr5//qZ/ZQAeAPOBUQHvAdMBzIGvwQ4A8UBcAAk/8f9TfzI+mv5g/ha+CT56Ppz/WUARwOjBSUHqwdIBzkGzARIA9cBggA6/+H9bPzq+oz5nPhn+CD50fpN/TYAFgN4BQUHmQdDBz8G2ARXA+gBlQBQ//v9i/wM+635tvh0+B35vfop/QgA5gJNBeUGhgc+B0QG5QRnA/kBpwBl/xX+qfwt+8350fiC+Bv5qfoG/dz/tgIiBcUGcwc4B0kG8AR2AwkCuQB6/y7+x/xO++756/iR+Br5lvrk/LD/hwL3BKMGXwcyB00G/ASFAxoCywCO/0b+5Pxv+w/6Bvmh+Br5hfrD/IT/WALLBIIGSwcqB1EGBgWTAyoC3QCi/17+Af2P+y/6Ifmy+Bv5dfqj/Fn/KQKgBGAGNgcjB1QGEQWiAzoC7gC1/3b+Hf2v+0/6PfnD+B35ZvqF/C//+wF1BD4GIAcaB1YGGwWwA0oC/wDJ/43+Of3O+2/6WfnU+CD5WPpn/Ab/zQFJBBsGCgcRB1gGJQW+A1oCEAHc/6P+VP3t+4/6dPnn+CT5TPpK/N7+nwEeBPgF8wYHB1oGLgXLA2kCIQHu/7r+b/0M/K76kPn5+Cn5QPov/Lf+cgHzA9QF2wb8BloGNgXYA3gCMQEAAM/+if0q/M76rPkN+S/5NfoV/JH+RgHHA7AFwwbxBloGPwXlA4cCQQERAOX+ov1I/O36yfkh+Tb5LPr8+2v+GgGcA4wFqgblBloGRwXyA5YCUQEjAPn+vP1l/Az75fk1+T35JPrj+0b+7wBxA2gFkQbYBlkGTgX+A6UCYQE0AA7/1P2C/Cv7AfpK+UX5HPrM+yP+xABGA0QFdwbLBlcGVQUKBLMCcAFGACL/7f2e/En7Hvpf+U75Fvq3+wD+mgAcAx8FXQa9BlUGWwUWBMECgAFWADb/BP66/Gf7Ovp1+Vj5Efqi+979cQDxAvoEQgavBlIGYQUhBM8CjwFnAEn/HP7V/IX7V/qK+WP5DfqO+739SADHAtUEJwagBk4GZwUtBN0CngF3AFz/Mv7w/KL7c/qh+W75Cfp7+539IACdArAEDAaQBkoGbAU3BOoCrAGHAG7/Sf4L/cD7j/q3+Xr5B/pp+379+f9zAooE7wWABkUGcAVCBPgCuwGXAID/X/4l/dz7rPrO+Yf5BvpZ+2D90v9KAmUE0wVvBkAGdAVMBAUDyQGnAJL/dP4//fn7yPrm+ZT5BfpJ+0P9rP8hAj8EtgVdBjoGeAVVBBID2AG2AKT/if5Y/RX85Pr9+aL5Bvo7+yf9hv/4ARoEmQVLBjQGewVfBB4D5gHFALX/nv5w/TH8APsV+rD5B/ot+wz9Yv/QAfQDewU5Bi0GfQVoBCsD8wHUAMb/sv6J/Uz8HPst+r/5Cfog+/H8Pv+oAc4DXQUmBiUGfwVwBDcDAQLjANb/xv6h/Wj8N/tF+s/5DPoV+9j8Gv+AAakDPwUSBh0GgAV4BEMDDwLxAOf/2f64/YL8U/td+t/5EPoK+8D8+P5ZAYMDIQX+BRQGgQWABE4DHAIAAff/7P7P/Z38bvt1+u/5FPoA+6j81v4yAV4DAgXpBQoGggWIBFoDKQIOAQUA//7l/bf8ifuN+gD6Gfr4+pL8tf4MATgD4wTUBQAGggWPBGUDNgIcARUAEf/7/dD8pPum+hL6H/rw+nz8lf7mABMDwwS/BfYFgQWVBHADQwIpASQAI/8R/un8v/u++iP6Jvrp+mj8df7BAO4CpASpBesFgAWbBHoDTwI3ATMANf8m/gL92fvX+jX6Lvrj+lT8V/6cAMkChASSBd8FfgWhBIUDXAJEAUIARv87/hv99Pvw+kj6Nvre+kL8Of54AKQCZAR7BdMFfAWnBI8DaAJRAVAAV/9Q/jP9DvwI+1v6P/ra+jD8HP5UAH8CRARkBcYFeQWsBJgDdAJfAV8AaP9k/kr9J/wh+276SPrW+h/8AP4xAFsCJARMBbkFdgWwBKIDgAJrAW0AeP93/mL9Qfw6+4H6UvrU+g/85P0OADYCBAQ0BasFcgW0BKsDiwJ4AXoAiP+L/nj9WvxS+5X6XfrS+gD8yv3t/xIC4wMcBZ0FbgW4BLQDlwKFAYgAl/+d/o/9c/xr+6n6aPrR+vL7sP3M/+4BwwMDBY4FaQW7BLwDogKRAZUAp/+w/qX9jPyD+736c/rR+uX7l/2r/8sBogPqBH8FZAW+BMUDrQKdAaMAtv/C/rv9pPyb+9L6gPrS+tn7f/2K/6gBgQPQBG8FXgXBBM0DuAKpAbAAxf/U/tD9vPyz++b6jPrT+s37aP1r/4UBYQO3BF4FWAXDBNQDwwK1Ab0A0//l/uX91PzM+/v6mfrV+sP7Uf1M/2IBQAOdBE4FUQXEBNwDzQLBAckA4f/2/vn96/zk+xD7p/rY+rn7PP0u/0ABIAOCBD0FSQXFBOMD1wLNAdYA7/8H/w3+Av37+yX7tfrb+rD7J/0Q/x4B/wJoBCsFQQXGBOkD4QLYAeIA/f8X/yH+Gf0T/Dr7xPrg+qj7E/3z/v0A3wJNBBkFOQXGBO8D6wLkAe4ACgAn/zT+L/0q/E/70vrl+qH7AP3W/twAvgIyBAcFMAXGBPUD9QLvAfoAFwA3/0j+Rf1C/GT74vrq+pr77fy7/rsAngIXBPQEJwXFBPsD/gL6AQYBJABH/1r+W/1Z/Hr78frw+pT73Pyg/psAfgL7A+AEHQXEBAAEBwMFAhIBMQBW/2z+cP1w/I/7Afv3+pD7y/yG/nsAXgLgA80EEwXCBAUEEAMPAh0BPgBk/37+hf2G/KT7Efv++ov7u/xs/lwAPgLEA7kECAXABAoEGQMaAikBSgBz/5D+mv2d/Lr7IvsG+4j7rPxT/j0AHgKoA6QE/QS+BA4EIQMkAjQBVwCB/6H+rv2z/M/7MvsO+4X7nvw7/h8A/gGMA5AE8QS7BBIEKQMuAj8BYwCP/7L+wv3J/OT7Q/sX+4P7kfwj/gEA3wFwA3sE5QS3BBUEMQM4AkoBbwCd/8P+1v3f/Pr7VPsg+4L7hPwN/uX/wAFUA2UE2ASzBBgEOANCAlUBegCq/9P+6f30/A/8Zvsq+4L7ePz3/cj/oQE4A1AEywSvBBsEQANMAmABhgC4/+P+/P0K/ST8d/s1+4L7bfzh/av/ggEbAzoEvgSqBB0ERwNWAmoBkQDF//L+D/4e/Tn8ifs/+4P7YvzN/ZD/ZAH/AiQEsASlBB8ETgNfAnUBnQDR/wL/If4z/U78m/tK+4T7Wfy5/XT/RgHjAg0EogSfBCEEVANoAn8BqADe/xH/M/5I/WP8rftW+4b7UPyl/Vr/KAHHAvcDkwSZBCIEWgNxAokBswDq/x//Rf5c/Xj8v/ti+4n7SPyT/UD/CgGqAuADhASTBCMEYAN6ApMBvQD2/y7/Vv5w/Yz80ftu+4z7QPyB/Sb/7QCOAskDdQSMBCMEZgOCAp0ByAABADz/Z/6D/aH85Pt7+5D7Ofxw/Q3/0AByArEDZQSEBCMEawOLAqcB0gANAEn/eP6W/bX89vuI+5T7M/xg/fX+tABWApoDVQR8BCMEcAOTArAB3QAYAFf/iP6q/cn8CfyV+5n7LvxQ/d3+mAA6AoIDRQR0BCIEdQObAroB5wAkAGT/mP68/d38G/yj+5/7KfxB/cb+fAAeAmoDNARrBCEEegOjAsMB8QAvAHH/qP7P/fH8Lvyx+6X7Jfwz/a/+YAACAlIDIwRiBB8EfgOqAs0B+wA6AH7/uP7h/QT9QPy/+6v7Ivwm/Zn+RQDnAToDEQRZBB0EggOyAtYBBQFEAIv/x/7z/Rj9U/zN+7L7H/wZ/YT+KwDLASID/wNPBBsEhQO5At8BDwFPAJf/1v4E/iv9Zfzc+7r7HfwN/W/+EQCwAQoD7QNFBBgEiAPAAucBGAFZAKP/5P4V/j79ePzq+8H7HPwB/Vv++P+VAfEC2wM6BBUEiwPHAvABIgFkAK//8v4m/lH9ivz5+8r7G/z3/Ej+3/96AdkCyAMvBBIEjgPNAvgBKwFuALr/AP83/mP9nPwJ/NL7G/zt/DX+xv9fAcECtgMkBA4EkAPTAgECNAF4AMb/Dv9H/nX9r/wY/Nz7G/zj/CP+rv9FAagCowMYBAkEkgPZAgkCPQGCANH/G/9X/oj9wfwn/OX7HPza/BH+lv8qAZACjwMMBAUEkwPfAhECRgGLANz/KP9n/pn90/w3/O/7HvzS/AD+fv8QAXcCfAP/AwAElQPlAhkCTwGVAOf/Nf93/qv95fxG/Pn7IPzL/PD9Z//3AF8CaAPyA/oDlQPqAiECWAGeAPH/Qv+G/rz99/xW/AP8IvzE/OD9Uf/dAEYCVAPlA/QDlgPvAigCYQGoAPz/Tv+V/s79Cf1m/A78Jfy+/NH9O//EAC4CQAPYA+4DlgP0AjACaQGxAAUAWv+j/t79Gv12/Bn8Kfy4/ML9Jv+rABUCLAPKA+gDlgP4AjcCcgG6AA8AZv+y/u/9LP2G/CX8Lfyz/LT9Ef+SAP0BFwO8A+EDlgP9Aj4CegHDABkAcv/A/v/9Pf2W/DD8Mfyv/Kf9/P56AOUBAwOuA9kDlQMBA0UCggHMACIAff/O/hD+Tv2m/Dz8Nvyr/Jr96P5iAM0B7gKfA9IDlAMEA0sCigHUACwAif/b/h/+YP22/Ej8O/yo/I791f5LALUB2QKQA8oDkgMIA1ICkgHdADUAlP/o/i/+cP3G/FX8Qfyl/IP9wv4zAJ0BxAKBA8EDkAMLA1gCmgHlAD8Anv/1/j7+gf3W/GH8R/yj/Hj9sP4cAIUBrwJxA7kDjgMOA14CogHuAEgAqf8C/07+kv3m/G78Tvyh/G79nv4GAG0BmgJhA7ADjAMRA2QCqQH2AFEAs/8P/1z+ov32/Hv8Vfyg/GT9jf7x/1YBhQJRA6YDiQMTA2oCsQH+AFoAvf8b/2v+sv0G/Yj8XPyg/Fv9fP7b/z8BcAJBA50DhgMVA3ACuAEGAWIAx/8n/3n+wv0W/ZX8ZPyg/FL9bP7G/ycBWwIxA5MDggMXA3UCvwEOAWsA0f8z/4f+0v0m/aL8bPyg/Er9XP6x/xEBRQIgA4gDfgMZA3oCxgEWAXQA2/8+/5X+4v01/bD8dPyh/EP9Tf6c//oAMAIPA34DegMaA38CzQEeAXwA5P9K/6P+8f1F/b38ffyj/Dz9P/6I/+MAGwL+AnMDdgMbA4QC1AEmAYQA7v9V/7D+AP5V/cv8hvyl/Db9Mf50/80ABgLtAmgDcQMbA4gC2wEtAYwA9/9f/73+D/5k/dj8j/yn/DD9I/5h/7cA8AHcAlwDbAMcA40C4QE1AZQAAABq/8r+Hv50/eb8mPyq/Cv9Fv5O/6EA2wHKAlADZgMcA5EC5wE8AZwABwB1/9f+Lf6D/fT8ovyt/Cb9Cv48/4wAxgG5AkQDYAMcA5UC7gFDAaQAEAB//+P+O/6S/QL9rPyx/CL9/v0q/3cAsQGnAjgDWgMbA5gC9AFKAawAGQCJ/+/+Sf6h/RD9tvy1/B/98/0Y/2IAnAGVAisDVAMaA5wC+gFRAbMAIQCT//v+V/6w/R79wPy5/Bv96P0H/00AhwGDAh4DTQMZA58C/wFYAbsAKQCc/wf/Zf6//Sv9y/y+/Bn93v33/jkAcwFxAhEDRgMYA6ICBQJfAcIAMQCm/xL/cv7N/Tn91vzD/Bf91P3m/iUAXgFfAgQDPwMWA6QCCgJmAcoAOQCv/x3/f/7c/Uf94fzI/BX9y/3X/hEASQFNAvcCNwMUA6cCEAJtAdEAQQC4/yj/jP7q/VX97PzO/BT9wv3I/v//NQE6AukCLwMSA6kCFQJzAdgASQDB/zP/mf74/WP99/zU/BP9uv25/uz/IQEoAtsCJwMPA6sCGgJ5Ad8AUQDK/z3/pv4G/nH9Av3b/BP9sv2q/tn/DAEWAs0CHgMMA60CHgKAAeYAWADS/0j/sv4U/n/9Dv3i/BP9q/2d/sb/+QADAr8CFQMJA64CIwKGAe0AYADb/1L/vv4i/oz9Gf3p/BT9pP2P/rT/5QDxAbACDAMGA68CJwKMAfQAZwDj/1z/yv4v/pr9Jf3w/BX9nv2C/qP/0QDfAaECAwMCA7ACLAKSAfoAbgDr/2b/1v48/qf9Mf33/Bb9mP12/pH/vgDMAZMC+QL+ArECMAKYAQEBdQDz/2//4f5J/rX9Pf3//Bj9k/1q/oH/qwC6AYQC8AL6ArICMwKdAQcBfAD7/3j/7P5W/sL9SP0H/Rr9jv1e/nD/mACnAXUC5gL1ArICNwKjAQ4BgwACAIL/+P5j/tD9VP0Q/R39iv1T/mD/hQCVAWUC2wLwArICOwKpARQBigAJAIv/Av9w/t39YP0Y/R/9hv1J/lD/cgCDAVYC0QLrArICPgKuARoBkQARAJP/Df98/ur9bP0h/SP9g/0//kH/YABwAUcCxgLmArECQQKzASEBlwAYAJz/F/+I/vf9eP0q/Sb9gP01/jH/TgBeATcCuwLgArACRAK4AScBngAfAKT/Iv+U/gT+hf0z/Sr9ff0s/iP/PABMASgCsALaAq8CRgK9AS0BpAAmAK3/LP+g/hD+kf08/S/9e/0j/hX/KwA6ARgCpALUAq4CSQLCATMBqwAtALX/Nf+s/h3+nf1F/TP9ef0b/gf/GQAoAQgCmQLNAqwCSwLGATgBsQA0AL3/P/+3/ir+qf1P/Tj9eP0T/vn+CAAXAfgBjQLHAqoCTQLLAT4BtwA7AMX/Sf/C/jb+tf1Y/T39d/0M/uz++f8FAegBgQLAAqgCTwLPAUQBvQBCAMz/Uv/N/kL+wf1i/UP9d/0F/uD+6P/zANkBdQK4AqYCUQLUAUkBxABIANT/W//Y/k7+zf1s/Uj9d/3+/dP+2P/iAMkBaQKxAqMCUgLYAU8BygBPANv/ZP/j/lr+2f12/U79d/34/cj+yP/RALkBXAKpAqECUwLcAVQBzwBVAOP/bP/t/mb+5P2A/VT9eP3z/bz+uf/AAKkBUAKhAp4CVALfAVkB1QBbAOr/df/3/nH+8P2K/Vv9ef3t/bH+qv+uAJYBPgKTApMCTQLcAVgB1wBgAPH/gf8I/4j+C/6o/Xj9kP38/bT+n/+XAHcBHAJyAnYCNwLMAVAB1ABiAPj/jf8b/6H+Kv7J/Zj9q/0N/rj+lf+CAFoB+wFRAlkCIAK9AUcB0QBjAP7/mf8t/7n+R/7p/bf9xf0e/rz+jf9uAD0B2gEwAjwCCgKtAT0BzQBkAAMApP8+/9H+ZP4J/tb94P0v/sL+hv9cACIBugEQAiAC8wGdATMByABlAAkAr/9O/+f+gP4o/vX9+v1C/sn+gf9LAAgBnAHxAQMC3AGMASkBwwBlAA0AuP9e//z+mv5G/hT+Ff5U/tH+ff87APAAfgHSAecBxQF7AR4BvgBkABEAwf9s/xH/tP5k/jH+L/5o/tr+ev8tANgAYQG0AcsBrQFpARIBuABjABUAyv96/yT/zf6A/k/+Sv58/uT+eP8gAMIARQGWAa8BlgFYAQcBsQBhABgA0v+H/zf/5f6c/mz+ZP6Q/u/+eP8UAK0AKgF5AZQBfgFGAfoAqwBfABoA2f+T/0n//P63/oj+f/6k/vv+eP8KAJoAEAFdAXgBZwE0Ae4ApABdABwA3/+f/1r/Ev/R/qT+mf65/gf/ev8BAIcA9wBBAV0BTwEhAeEAnABaAB4A5f+q/2r/KP/r/r/+s/7O/hT/ff/6/3YA4AAmAUMBOAEOAdQAlABXAB8A6v+0/3n/PP8D/9r+zP7j/iH/gf/z/2YAyQAMASgBIAH8AMYAiwBTAB8A7/+9/4j/T/8b//T+5v75/jD/hf/u/1cAswDyAA8BCQHoALgAggBPAB8A8//G/5X/Yv8y/w3///4O/z//i//q/0oAngDZAPUA8QDVAKoAeQBKAB8A9//O/6L/dP9I/yb/GP8k/07/kv/n/z0AiwDBANwA2gDCAJsAcABFAB4A+v/V/67/hf9d/z7/MP86/17/mf/l/zIAeACqAMMAwwCuAI0AZgA/ABwA/f/c/7r/lf9y/1b/Sf9Q/27/ov/k/ygAZgCUAKsArACbAH0AWwA5ABoA///j/8T/pf+G/23/YP9m/3//q//k/x8AVgB+AJQAlQCHAG4AUAAzABgAAADo/8//s/+Z/4P/eP97/5D/tf/l/xgARgBqAH0AfwBzAF4ARQAtABYAAQDt/9j/wf+r/5n/j/+R/6L/wP/n/xEAOABWAGYAaQBfAE4AOgAlABMAAgDy/+H/zv+8/63/pf+m/7P/y//q/wsAKwBDAFAAUwBMAD4ALgAeAA8AAgD2/+n/2//N/8H/u/+8/8X/1//u/wcAHgAxADsAPQA4AC4AIgAWAAsAAgD6//D/5v/d/9X/0P/R/9f/4//z/wMAEwAfACYAJwAkAB4AFgAOAAcAAQD9//f/8f/s/+j/5f/m/+r/8P/5/wEACQAPABIAEgAQAA0ACQAGAAMAAAD///3//P/7//r/+v/7//z//v///wAAAAA=',
};
// Closed foreground-only audio/video pilot.

class VipCallPage extends StatefulWidget {
  final String uid;
  const VipCallPage({super.key, required this.uid});
  @override State<VipCallPage> createState() => _VipCallPageState();
}
class _VipCallPageState extends State<VipCallPage> {
  final db = FirebaseFirestore.instance;
  final renderer = RTCVideoRenderer();
  final localRenderer = RTCVideoRenderer();
  final ringPlayer = AudioPlayer();
  bool videoCall=false, cameraOff=false, ringEnabled=false;
  String? ringingSession;
  Future<void> syncRing() async {
    final d=data; final t=d?['createdAt'];
    final incoming=!closed && !busy && session==null && d?['state']=='ringing' && d?['callee']==widget.uid && t is Timestamp && DateTime.now().difference(t.toDate())<const Duration(seconds:60);
    final id = (incoming && ringEnabled && d != null) ? (d['session'] as String?) : null;
    if(id==ringingSession)return;
    ringingSession=id;
    try {await ringPlayer.stop(); if(id!=null && !closed && ringingSession==id){await ringPlayer.setReleaseMode(ReleaseMode.loop); if(!closed && ringingSession==id) await ringPlayer.play(BytesSource(base64Decode(vipTones['vip']!),mimeType:'audio/wav'));}} catch(_) {}
  }
  Future<void> enableRing() async {
    ringEnabled=true; refresh();
    try {await ringPlayer.setReleaseMode(ReleaseMode.release);await ringPlayer.play(BytesSource(base64Decode(vipTones['vip']!),mimeType:'audio/wav'));}catch(_){}
    await syncRing();
  }
  RTCPeerConnection? pc;
  MediaStream? mic;
  StreamSubscription? watch;
  Timer? timer;
  DocumentReference<Map<String,dynamic>>? ref;
  Map<String,dynamic>? data;
  String? peer;
  String status = 'جاري التحقق من الصلاحيات';
  bool busy=false, muted=false, remoteSet=false, closed=false, iceDone=false;
  String? session;
  @override void initState(){super.initState(); setup();}
  void refresh(){if(mounted)setState((){});}
  Future<void> setup() async {
    try {
      await renderer.initialize();
      await localRenderer.initialize();
      final users=await db.collection('vipCallAccess').where('enabled',isEqualTo:true).limit(2).get(const GetOptions(source:Source.server));
      if(users.docs.length!=2 || !users.docs.any((d)=>d.id==widget.uid)) throw Exception('access');
      peer=users.docs.firstWhere((d)=>d.id!=widget.uid).id;
      final ids=[widget.uid,peer!]..sort();
      ref=db.collection('vipCalls').doc(ids.join('_'));
      if(!mounted)return;
      watch=ref!.snapshots().listen((s) async {
        if(!mounted)return;
        data=s.data();
        await syncRing();
        final d=data;
        if(!busy && session!=null && (d==null || d['session']!=session || d['state']=='ended')) {await release();status='انتهت المكالمة';}
        else if(session!=null && d?['state']=='accepted' && d?['caller']==widget.uid && !remoteSet && pc!=null){
          remoteSet=true;
          try {await pc!.setRemoteDescription(RTCSessionDescription(d!['answer'] as String,'answer'));} catch(_){await end();}
        }
        refresh();
      },onError: (Object e){data=null;syncRing();release();status='الاتصال غير متاح';refresh();});
      status='جاهز للاختبار';refresh();
      timer=Timer.periodic(const Duration(seconds:2), (_) async {
        final d=data; final t=d?['createdAt'];
        if(session!=null && t is Timestamp && DateTime.now().difference(t.toDate())>Duration(seconds:d?['state']=='ringing'?60:300)){await end();}
        await syncRing();
        refresh();
      });
    }catch(_){status='غير مصرح أو تعذر الاتصال';refresh();}
  }
  Future<void> prepare() async {
    final stream=await navigator.mediaDevices.getUserMedia({'audio':true,'video':videoCall ? {'facingMode':'user','width':640,'height':480} : false});
    if(closed){for(final t in stream.getTracks()){await t.stop();}await stream.dispose();throw Exception('closed');}
    mic=stream;
    if(videoCall)localRenderer.srcObject=stream;
    final connection=await createPeerConnection({'iceServers':[{'urls':'stun:stun.l.google.com:19302'}]});
    if(closed){await connection.close();throw Exception('closed');}
    pc=connection; iceDone=false;
    connection.onIceGatheringState=(state){if(pc==connection)iceDone=state==RTCIceGatheringState.RTCIceGatheringStateComplete;};
    connection.onTrack=(event){if(!closed && event.streams.isNotEmpty)renderer.srcObject=event.streams.first;};
    connection.onConnectionState=(state){if(!closed){status=state.toString().contains('Connected')?'متصل':'حالة الاتصال: $state';refresh();}};
    for(final t in stream.getTracks()){await connection.addTrack(t,stream);}
  }
  Future<String> gather(RTCSessionDescription description) async {
    final p=pc!;
    await p.setLocalDescription(description);
    for(var i=0;i<100;i++){
      if(closed || pc!=p)throw Exception('closed');
      if(iceDone){return (await p.getLocalDescription())!.sdp!;}
      await Future.delayed(const Duration(milliseconds:100));
    }
    throw Exception('ICE timeout');
  }
  Future<void> start({bool video=false}) async {
    if(busy||ref==null)return;
    busy=true;videoCall=video;cameraOff=false;refresh();
    try {
      await prepare();
      final offer=await gather(await pc!.createOffer());
      final id=db.collection('vipCalls').doc().id;
      session=id;
      await ref!.set({'caller':widget.uid,'callee':peer,'session':id,'state':'ringing','offer':offer,'answer':'','createdAt':FieldValue.serverTimestamp()});
      status='بانتظار الرد';
    }catch(_){await release();status='تعذر بدء الاتصال';}
    busy=false;refresh();
  }
  Future<void> accept() async {
    if(busy||data==null)return;
    busy=true;refresh();
    final d=Map<String,dynamic>.from(data!);
    try {
      session=d['session'] as String;
      await syncRing();
      videoCall=RegExp(r'^m=video [1-9]',multiLine:true).hasMatch(d['offer'] as String);cameraOff=false;
      await prepare();
      await pc!.setRemoteDescription(RTCSessionDescription(d['offer'] as String,'offer'));
      final answer=await gather(await pc!.createAnswer());
      await db.runTransaction((tx) async {final s=await tx.get(ref!);if(s.data()?['session']!=session||s.data()?['state']!='ringing')throw Exception('expired');tx.update(ref!,{'state':'accepted','answer':answer});});
      status='جاري الاتصال';
    }catch(_){await end();status='تعذر قبول الاتصال';}
    busy=false;refresh();
  }
  Future<void> end() async {
    await ringPlayer.stop();
    final id=session??data?['session'];
    await release();
    try{if(id!=null&&ref!=null)await db.runTransaction((tx) async {final s=await tx.get(ref!);if(s.data()?['session']==id && s.data()?['state']!='ended')tx.update(ref!,{'state':'ended','offer':'','answer':''});});}catch(_){}
    status='انتهت المكالمة';refresh();
  }
  Future<void> release() async {
    session=null;remoteSet=false;muted=false;
    final m=mic;mic=null;final p=pc;pc=null;
    if(m!=null){for(final t in m.getTracks()){await t.stop();}await m.dispose();}
    if(p!=null){await p.close();await p.dispose();}
    if(!closed){renderer.srcObject=null;localRenderer.srcObject=null;}
    videoCall=false;cameraOff=false;
  }
  @override void dispose(){closed=true;timer?.cancel();watch?.cancel();release();ringPlayer.dispose();localRenderer.dispose();renderer.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final d=data;final t=d?['createdAt'];final fresh=t is Timestamp && DateTime.now().difference(t.toDate())<const Duration(seconds:60);
    final incoming=d?['state']=='ringing'&&d?['callee']==widget.uid&&fresh;
    final available=d==null||d['state']=='ended'||(t is Timestamp&&DateTime.now().difference(t.toDate())>Duration(seconds:d['state']=='ringing'?60:300));
    return PopScope(canPop:!busy&&session==null,child:Scaffold(appBar:AppBar(title:const Text('VIP SMART CALLS • V2.0')),body:Center(child:SingleChildScrollView(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      if(!(videoCall && session!=null)) Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0xff29242c),border:Border.all(color:gold,width:2)),child:const Icon(Icons.phone_in_talk,color:gold,size:56)),const SizedBox(height:20),if(peer!=null) Padding(padding:const EdgeInsets.symmetric(horizontal:32),child:ChatIdentity(uid:peer!)),const SizedBox(height:12),Text(status,style:const TextStyle(fontSize:20,fontWeight:FontWeight.w600)),const SizedBox(height:8),Text(videoCall && session!=null ? 'مكالمة فيديو تجريبية' : 'اتصال صوتي تجريبي • لا تشارك معلومات شخصية'),const SizedBox(height:20),
      if(videoCall && session!=null)
        SizedBox(width:MediaQuery.sizeOf(context).width,height:MediaQuery.sizeOf(context).height*.52,child:Stack(fit:StackFit.expand,children:[
          RTCVideoView(renderer,objectFit:RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
          Positioned(top:12,right:12,width:100,height:140,child:ClipRRect(borderRadius:BorderRadius.circular(16),child:RTCVideoView(localRenderer,mirror:true,objectFit:RTCVideoViewObjectFit.RTCVideoViewObjectFitCover))),
        ]))
      else SizedBox(width:1,height:1,child:RTCVideoView(renderer)),
      if(!ringEnabled) TextButton.icon(onPressed:enableRing,icon:const Icon(Icons.notifications_active),label:const Text('تفعيل رنّة الاتصال')),
      if(videoCall && session!=null) TextButton.icon(onPressed:busy?null:(){cameraOff=!cameraOff;for(final t in mic?.getVideoTracks()??<MediaStreamTrack>[]){t.enabled=!cameraOff;}refresh();},icon:Icon(cameraOff?Icons.videocam_off:Icons.videocam),label:Text(cameraOff?'تشغيل الكاميرا':'إيقاف الكاميرا')),
      if(incoming&&session==null)...[Text(RegExp(r'^m=video [1-9]',multiLine:true).hasMatch(d?['offer'] as String? ?? '')?'مكالمة فيديو واردة':'مكالمة صوتية واردة'),FilledButton(onPressed:busy?null:accept,child:const Text('قبول')),TextButton(onPressed:busy?null:end,child:const Text('رفض'))],
      if(peer!=null&&available&&session==null) ...[FilledButton.icon(onPressed:busy?null:()=>start(),icon:const Icon(Icons.call),label:const Text('اتصال صوتي')),FilledButton.icon(onPressed:busy?null:()=>start(video:true),icon:const Icon(Icons.videocam),label:const Text('اتصال فيديو'))],
      if(session!=null)...[TextButton(onPressed:busy?null:(){muted=!muted;for(final t in mic?.getAudioTracks()??<MediaStreamTrack>[]){t.enabled=!muted;}refresh();},child:Text(muted?'تشغيل الميكروفون':'كتم الميكروفون')),FilledButton(style:FilledButton.styleFrom(backgroundColor:const Color(0xffc91939),foregroundColor:Colors.white),onPressed:busy?null:end,child:const Text('إنهاء الاتصال'))],
      if(busy)const CircularProgressIndicator(),
    ])))));
  }
}
