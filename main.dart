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

  static final _auroraArt = <Uint8List>[
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
    base64Decode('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'),
  ];
  Widget auroraPortrait(int i, double size) => Container(width:size,height:size,padding:const EdgeInsets.all(2),decoration:BoxDecoration(shape:BoxShape.circle,gradient:const SweepGradient(colors:[Color(0xff7d3610),Color(0xffffe8a3),Color(0xffc43132),Color(0xffffcf66),Color(0xff7d3610)]),boxShadow:const [BoxShadow(color:Color(0x99ff392b),blurRadius:12)]),child:ClipOval(child:Image.memory(_auroraArt[i],fit:BoxFit.cover)));
  Widget shortcut(IconData icon, String label, VoidCallback tap) => Expanded(child: InkWell(onTap:tap,borderRadius:BorderRadius.circular(16),child:Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Column(children:[Container(width:44,height:44,decoration:BoxDecoration(borderRadius:BorderRadius.circular(13),gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xffffd98a),Color(0xffa85a29),Color(0xff41101b),Color(0xff160810),Color(0xffa32032)],stops:[0,.12,.32,.75,1]),border:Border.all(color:const Color(0xffffc96c)),boxShadow:const [BoxShadow(color:Color(0x88ff351d),blurRadius:10),BoxShadow(color:Color(0x44ffb950),blurRadius:3,offset:Offset(0,-2))]),child:Icon(icon,color:const Color(0xffffdf91),size:23)),const SizedBox(height:5),Text(label,textAlign:TextAlign.center,style:const TextStyle(fontSize:10,color:Color(0xffffe6bd)))]))));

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
        Align(alignment:Alignment.centerLeft,child:FractionallySizedBox(widthFactor:.53,heightFactor:1,child:Image.memory(_auroraArt[0],fit:BoxFit.cover))), const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.centerLeft,end:Alignment.centerRight,colors:[Color(0x0010070c),Color(0x6610070c),Color(0xff290a15),Color(0xff10070c)],stops:[0,.32,.58,1]))),
        const Positioned(right:12,top:12,bottom:12,left:145,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text('VIP LIVE  •  عرض توضيحي',style:TextStyle(color:gold,fontSize:11)),Text('مهرجان الفن والسلام',style:TextStyle(fontSize:15,fontWeight:FontWeight.bold)),Text('الرعاية والبث قيد التطوير',style:TextStyle(fontSize:11,color:Colors.white70))])),
        const Positioned(left:12,top:43,child:Icon(Icons.play_circle_outline,color:gold,size:36))])))),
      Row(children:[const Expanded(child:Text('عالم النجوم',style:TextStyle(color:gold,fontSize:19,fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('عرض الكل'))]),
      SizedBox(height:85,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:7,separatorBuilder:(_,__)=>const SizedBox(width:12),itemBuilder:(context,i)=>InkWell(onTap:()=>setState(()=>tab=1),child:Column(children:[auroraPortrait(i+1,58),const SizedBox(height:5),const Text('صورة نموذجية',style:TextStyle(fontSize:9,color:Colors.white70))])))),
      const SizedBox(height:14),
      InkWell(onTap:()=>setState(()=>tab=2),child:panel(const Row(children:[Icon(Icons.calendar_month,color:gold,size:30),SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('الجولات والحفلات',style:TextStyle(color:gold,fontWeight:FontWeight.bold)),Text('المواعيد والرعاة بعد الاعتماد الرسمي',style:TextStyle(fontSize:11))])),Icon(Icons.chevron_left,color:gold)]))),
      sectionTitle('خدماتنا','MA PRODUCTION'),tiles(),
      const Center(child:Text('AURORA LUXURY • V2.0.3 تجريبي',style:TextStyle(fontSize:10,color:Colors.white54)))
    ]))
  ]);

  Widget stars() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    sectionTitle('عالم النجوم', 'ملفات افتراضية للمعاينة'),
    GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: .95, crossAxisSpacing: 10, mainAxisSpacing: 10, children: [
      for (final role in ['فنان غنائي', 'إعلامي', 'موسيقي', 'ممثل'])
        panel(Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 2)),
            child: auroraPortrait(['فنان غنائي','إعلامي','موسيقي','ممثل'].indexOf(role)+1,54)),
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
        body: DecoratedBox(decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment.topRight,radius:1.25,colors:[Color(0xff721026),Color(0xff210914),Color(0xff090609)])), child: SafeArea(
          child: ListView(key: ValueKey(tab), padding: EdgeInsets.all(tab==0?0:12), children: [
            if(tab!=0) const Text('AURORA LUXURY • V2.0.3 تجريبي',style:TextStyle(color:Colors.white54,fontSize:11)),
            [home,stars,live,tiles,membership][tab](),
          ]))),
        bottomNavigationBar: SafeArea(top:false,child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:7),decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff32101e),Color(0xff10070c)]),border:Border(top:BorderSide(color:Color(0xff987040)))),child:Row(children:[
          for(var i=0;i<5;i++) Expanded(child:InkWell(onTap:()=>setState(()=>tab=i),borderRadius:BorderRadius.circular(15),child:Column(mainAxisSize:MainAxisSize.min,children:[
            Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),gradient:tab==i?const LinearGradient(colors:[Color(0xffb85a30),Color(0xff8d122c),Color(0xff370b18)]):null,border:tab==i?Border.all(color:gold.withOpacity(.65)):null),child:Icon([Icons.home_outlined,Icons.star_outline,Icons.live_tv,Icons.apps,Icons.workspace_premium][i],color:tab==i?gold:Colors.white70,size:23)),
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
  'vip': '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',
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
