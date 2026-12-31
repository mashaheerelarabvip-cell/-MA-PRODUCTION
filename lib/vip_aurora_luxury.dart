import 'package:flutter/material.dart';

/// MA-PRODUCTION's shared, local-only visual identity.
abstract final class VipAuroraLuxury {
  static const gold = Color(0xffffd68a);
  static const paleGold = Color(0xffffedc0);
  static const red = Color(0xff8b1422);
  static const velvet = Color(0xff35090f);
  static const ink = Color(0xff100507);
  static const surface = Color(0xff23090c);
  static const muted = Color(0xffdbc3b4);
  static const border = Color(0xffa77a40);

  static const panelGradient = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xff5b101b), Color(0xff27080d), Color(0xff100507)],
    stops: [0, .48, 1],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xffffefbb), Color(0xffbb792a), Color(0xffffd98d), Color(0xff916022)],
    stops: [0, .34, .64, 1],
  );

  static ThemeData theme() {
    const scheme = ColorScheme.dark(
      primary: gold, onPrimary: ink,
      secondary: Color(0xffffbd79), onSecondary: ink,
      surface: surface, onSurface: Color(0xfffff4e8),
      onSurfaceVariant: muted, surfaceContainerHighest: Color(0xff391519),
      outline: border, outlineVariant: Color(0xff66402b),
      error: Color(0xffff9d9d), onError: Color(0xff310308),
      primaryContainer: Color(0xff754315), onPrimaryContainer: paleGold,
      secondaryContainer: Color(0xff57131b), onSecondaryContainer: paleGold,
    );
    final base = ThemeData.from(colorScheme: scheme, useMaterial3: true);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: border),
    );
    return base.copyWith(
      // The static backdrop sits behind Navigator; explicit media/game surfaces remain intact.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: velvet, foregroundColor: gold, centerTitle: true,
        surfaceTintColor: Colors.transparent, elevation: 0,
        scrolledUnderElevation: 0, shadowColor: Colors.transparent,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: velvet, indicatorColor: Color(0xff79202b),
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: velvet, selectedItemColor: gold, unselectedItemColor: muted,
      ),
      cardTheme: CardThemeData(
        color: surface, surfaceTintColor: Colors.transparent, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border, width: .8)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: border)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface, surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: gold, foregroundColor: ink,
        disabledBackgroundColor: const Color(0xff3a292b),
        disabledForegroundColor: const Color(0xffaa9590),
        shape: shape, minimumSize: const Size(64, 44),
      )),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: gold, foregroundColor: ink, shape: shape,
        minimumSize: const Size(64, 44), elevation: 1,
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: gold, side: const BorderSide(color: border),
        shape: shape, minimumSize: const Size(64, 44),
      )),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: gold)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: gold, foregroundColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xff20090d), border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: const BorderSide(color: gold, width: 1.6)),
        labelStyle: const TextStyle(color: muted),
        hintStyle: const TextStyle(color: Color(0xffb69e91)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: surface, selectedColor: const Color(0xff68202a),
        side: const BorderSide(color: border, width: .7),
        labelStyle: const TextStyle(color: paleGold),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xff785438), thickness: .8),
      iconTheme: const IconThemeData(color: gold),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: gold),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: gold, thumbColor: gold, inactiveTrackColor: const Color(0xff65413b),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xff42151b), contentTextStyle: TextStyle(color: paleGold),
        actionTextColor: gold,
      ),
    );
  }

  static Widget buildBackdrop(BuildContext context, Widget? child) => Stack(
    fit: StackFit.expand,
    children: [
      const Positioned.fill(child: IgnorePointer(child: RepaintBoundary(
        child: VipAuroraBackdrop(),
      ))),
      if (child != null) child,
    ],
  );
}

/// Decorative velvet folds and warm reflections: no network, timers, or input interception.
class VipAuroraBackdrop extends StatelessWidget {
  const VipAuroraBackdrop({super.key});
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(gradient: RadialGradient(
      center: Alignment(-.94, -.84), radius: 1.5,
      colors: [Color(0xff68111b), Color(0xff2d080e), Color(0xff100507)],
      stops: [0, .42, 1],
    )),
    child: CustomPaint(painter: _VelvetFolds(), child: SizedBox.expand()),
  );
}

class _VelvetFolds extends CustomPainter {
  const _VelvetFolds();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    final rect = Offset.zero & size;
    // Localized lines at the perimeter leave the text and game controls clear.
    for (final right in [false, true]) {
      canvas.save();
      if (right) { canvas.translate(w, 0); canvas.scale(-1, 1); }
      final curtain = Path()
        ..moveTo(0, 0)..lineTo(w * .27, 0)
        ..cubicTo(w * .16, h * .16, w * .05, h * .26, 0, h * .64)
        ..close();
      canvas.drawPath(curtain, Paint()..shader = const LinearGradient(
        begin: Alignment.centerLeft, end: Alignment.centerRight,
        colors: [Color(0x409f0b20), Color(0x006d0710)],
      ).createShader(Rect.fromLTWH(0, 0, w * .27, h)));
      for (var i = 0; i < 3; i++) {
        final start = w * (.07 + i * .07);
        final fold = Path()..moveTo(start, -4)
          ..cubicTo(start * .8, h * .17, w * .015, h * .38, -5, h * .65);
        canvas.drawPath(fold, Paint()
          ..style = PaintingStyle.stroke..strokeWidth = 2 + i * 1.5
          ..color = const Color(0x247f1727));
      }
      canvas.restore();
    }
    final ribbon = Path()..moveTo(0, h * .97)
      ..cubicTo(w * .30, h * .84, w * .67, h * 1.08, w, h * .92);
    canvas.drawPath(ribbon, Paint()
      ..style = PaintingStyle.stroke..strokeWidth = 7
      ..color = const Color(0x26961624));
    canvas.drawPath(ribbon, Paint()
      ..style = PaintingStyle.stroke..strokeWidth = 1.2
      ..shader = const LinearGradient(colors: [
        Color(0x00d18d44), Color(0x66ffc16c), Color(0x00e6a758)
      ]).createShader(rect));
  }
  @override
  bool shouldRepaint(covariant _VelvetFolds oldDelegate) => false;
}
