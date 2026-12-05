import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
class NewsPage extends StatefulWidget {
 const NewsPage({super.key});
 @override State<NewsPage> createState()=>_NewsPageState();
}
class _NewsPageState extends State<NewsPage>{
 late Future<List<dynamic>> news;
 @override void initState(){super.initState();news=load();}
 Future<List<dynamic>> load() async {
 final response=await http.get(Uri.https('mashaheerelarabvip.com','/wp-json/wp/v2/posts',{'per_page':'20','_fields':'id,title,link,date'})).timeout(const Duration(seconds:20));
 if(response.statusCode!=200) throw Exception('HTTP ${response.statusCode}');
 return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
 }
 String clean(String s)=>s.replaceAll(RegExp(r'<[^>]*>'),'').replaceAll('&amp;','&').replaceAll('&#8217;','’').replaceAll('&#8220;','“').replaceAll('&#8221;','”').replaceAll('&quot;','"');
 Future<void> open(String link) async {
 final uri=Uri.tryParse(link);
 if(uri==null || uri.scheme!='https' || !['mashaheerelarabvip.com','www.mashaheerelarabvip.com'].contains(uri.host))return;
 try{if(await launchUrl(uri,mode:LaunchMode.externalApplication))return;}catch(_){}
 if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح الخبر')));
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('أخبار مشاهير العرب'),actions:[IconButton(onPressed:()=>setState(()=>news=load()),icon:const Icon(Icons.refresh))]),body:FutureBuilder<List<dynamic>>(future:news,builder:(context,snapshot){
 if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
 if(snapshot.hasError)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('تعذر تحميل الأخبار'),TextButton(onPressed:()=>setState(()=>news=load()),child:const Text('إعادة المحاولة'))]));
 final posts=snapshot.data??[];
 if(posts.isEmpty)return const Center(child:Text('لا توجد أخبار منشورة'));
 return RefreshIndicator(onRefresh:()async{final next=load();setState(()=>news=next);try{await next;}catch(_){}},child:ListView.builder(physics:const AlwaysScrollableScrollPhysics(),itemCount:posts.length,itemBuilder:(context,i){final p=posts[i];return Card(child:ListTile(leading:const Icon(Icons.newspaper),title:Text(clean(p['title']['rendered'] as String)),subtitle:Text((p['date'] as String).split('T').first),onTap:()=>open(p['link'] as String)));}));
 }));
}
