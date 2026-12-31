import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/vip_aurora_luxury.dart';

void main() {
  test('Aurora Luxury maintains contrast and a transparent shared canvas', () {
    final theme = VipAuroraLuxury.theme();
    final s = theme.colorScheme;
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return x > y ? (x + .05)/(y + .05) : (y + .05)/(x + .05);
    }
    expect(contrast(s.primary, s.onPrimary), greaterThan(7));
    expect(contrast(s.onSurface, s.surface), greaterThan(7));
    expect(contrast(s.onSurfaceVariant, s.surface), greaterThan(4.5));
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
  });

  testWidgets('mobile RTL controls, route navigation, dialog and back remain usable', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: VipAuroraLuxury.theme(),
      builder: VipAuroraLuxury.buildBackdrop,
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(
        appBar: AppBar(title: const Text('MA-PRODUCTION VIP')),
        body: Builder(builder: (context) => ListView(padding: const EdgeInsets.all(12), children: [
          const Card(child: Padding(padding: EdgeInsets.all(12), child: Text('VIP MEMBER'))),
          const TextField(decoration: InputDecoration(labelText: 'الاسم')),
          FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (context) => Scaffold(appBar: AppBar(title: const Text('VIP Reels')),
              body: Center(child: OutlinedButton(onPressed: () => showDialog<void>(
                context: context, builder: (dialogContext) => AlertDialog(title: const Text('تأكيد'),
                  actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))])),
                child: const Text('مراجعة')))))),
            child: const Text('افتح')),
        ])),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(VipAuroraBackdrop), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Boss');
    expect(find.text('Boss'), findsOneWidget);
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('VIP Reels'), findsOneWidget);
    await tester.tap(find.text('مراجعة'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد'), findsOneWidget);
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('VIP MEMBER'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
