import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'main.dart' show VIP;
import 'vip_ios_preview_config.dart';

/// Dedicated native iOS target. Never calls the web app's main() or its
/// production Firebase options. The default build only shows the hold screen.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const config=VipIosPreviewConfig.environment;
  if(!config.canInitialize){
    runApp(const VipIosPreviewHold());
    return;
  }
  try{
    await Firebase.initializeApp(options:FirebaseOptions(
      apiKey:config.apiKey,appId:config.appId,messagingSenderId:config.senderId,
      projectId:config.projectId,storageBucket:config.storageBucket,iosBundleId:config.iosBundleId,
    ));
    runApp(const VIP());
  }catch(_){
    runApp(const VipIosPreviewHold(configurationFailed:true));
  }
}

class VipIosPreviewHold extends StatelessWidget {
  final bool configurationFailed;
  const VipIosPreviewHold({super.key,this.configurationFailed=false});
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,
    theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xffC8A15D),brightness:Brightness.dark)),
    home:Scaffold(backgroundColor:const Color(0xff14090e),body:SafeArea(child:Center(
      child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),
        child:Directionality(textDirection:TextDirection.rtl,child:Column(mainAxisSize:MainAxisSize.min,children:[
          Image.asset('assets/logo.png',height:112,width:112,fit:BoxFit.contain),
          const SizedBox(height:20),
          const Text('مشاهير العرب VIP',style:TextStyle(color:Color(0xffC8A15D),fontSize:24,fontWeight:FontWeight.bold),textAlign:TextAlign.center),
          const SizedBox(height:12),
          Text(configurationFailed?'تعذّر تجهيز بيئة اختبار iOS.':'نسخة iOS للتجهيز والاختبار فقط.',textAlign:TextAlign.center),
          const SizedBox(height:8),
          const Text('يلزم إعداد بيئة Firebase المعزولة قبل تشغيل وظائف التطبيق. لم يتم الاتصال بالنسخة الرسمية.',textAlign:TextAlign.center),
        ])),
      )),
    ))),
  );
}
