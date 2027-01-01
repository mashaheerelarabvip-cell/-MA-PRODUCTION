import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_audience_directory_tools.dart';

void main(){
  test('matches Arabic alef variants, diacritics, tatweel and spaces',(){
    expect(vipAudienceNameMatches('  أَحْمَــد  علي ', 'احمد علي'),isTrue);
    expect(vipAudienceNameMatches('مُصطفى', 'مصطفي'),isTrue);
    expect(vipAudienceNameMatches('أحمد','خالد'),isFalse);
  });
  test('case-insensitive Latin matching, empty query shows all',(){
    expect(vipAudienceNameMatches('Lina K.', 'lINA'),isTrue);
    expect(vipAudienceNameMatches('Lina K.', '  '),isTrue);
  });
  test('trim only the saved name and enforce length without changing its spelling',(){
    expect(vipAudienceDisplayName('  أَحمد  '),'أَحمد');
    expect(vipAudienceDisplayName('  '),isNull);
    expect(vipAudienceDisplayName(List.filled(80,'x').join()),isNotNull);
    expect(vipAudienceDisplayName(List.filled(81,'x').join()),isNull);
  });
}
