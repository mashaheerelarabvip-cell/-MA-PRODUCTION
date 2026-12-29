import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import '../lib/vip_photo_editor.dart';
import '../lib/vip_member_page.dart';

void main(){
 test('arbitrary aspect ratios, portrait crop and contain',(){
   for(final size in [[1500,300],[300,1500],[500,500],[1,1500]]){
     final source=img.Image(width:size[0],height:size[1]);
     img.fill(source,color:img.ColorRgb8(120,30,70));
     for(final contain in [true,false]){
       final output=makeVipAvatar(source,contain:contain,quarterTurns:1,zoom:2,horizontal:.5,vertical:-.5);
       expect(output.width,192);expect(output.height,192);
       final encoded=encodeVipAvatar(output);
       expect(encoded.length,lessThanOrEqualTo(vipAvatarLimit));
       expect(img.decodeJpg(base64Decode(encoded)),isNotNull);
     }
     final encoded=encodeChatPhoto(source);
     expect(encoded.startsWith('/9j/'),isTrue);
     expect(encoded.length,lessThanOrEqualTo(vipChatPhotoLimit));
     final result=img.decodeJpg(base64Decode(encoded))!;
     expect(result.width,lessThanOrEqualTo(960));expect(result.height,lessThanOrEqualTo(960));
   }
 });
 test('short member reference is stable; QR retains full identity',(){
   const uid='AbCdEfGhIj1234567890abcdefgh';
   final number=vipMemberNumber(uid);
   expect(number, matches(RegExp(r'^VIP-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{4}$')));
   expect(vipMemberNumber(uid),number);
   expect(vipMemberNumber('differentUid'),isNot(number));
   expect(number.length,lessThan(uid.length));
   expect(vipMemberLinkUid(Uri.parse(vipMemberLink(uid))),uid);
   expect(vipMemberLinkUid(Uri.parse('https://example.com/?member=bad%2Fuid')),isNull);
   expect(vipMemberLinkUid(Uri.parse('https://example.com/?member=good&member=other')),isNull);
 });
}
