import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Unified geometry tokens aligned with Apple Human Interface Guidelines
/// and minimalist fintech surfaces (Copilot / Apple Wallet / Revolut).
class GVRadius {
  static const double bento = 18.0;
  static const double card = 16.0;
  static const double control = 12.0;
  static const double squircle = 11.0;
  static const double pill = 999.0;
}

/// Unified spacing scale across screens and components.
class GVSpacing {
  static const double xs = 6.0;
  static const double sm = 10.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 28.0;
}

/// Maps category names to crisp rounded vector icons so Web, iOS, and Android render identically
/// with tactile Apple SF-Symbols-inspired geometry.
IconData categoryIconData(String? category) {
  final name = (category ?? '').toLowerCase();
  if (name.contains('vivienda') || name.contains('arriendo')) {
    return Icons.home_rounded;
  }
  if (name.contains('hogar')) {
    return Icons.chair_rounded;
  }
  if (name.contains('familia')) {
    return Icons.people_rounded;
  }
  if (name.contains('mercado') || name.contains('super')) {
    return Icons.shopping_cart_rounded;
  }
  if (name.contains('comida') || name.contains('restaurante') || name.contains('almuerzo')) {
    return Icons.restaurant_rounded;
  }
  if (name.contains('transporte') ||
      name.contains('uber') ||
      name.contains('auto') ||
      name.contains('gasolina') ||
      name.contains('moto')) {
    return Icons.directions_car_rounded;
  }
  if (name.contains('servicio') || name.contains('internet') || name.contains('luz')) {
    return Icons.bolt_rounded;
  }
  if (name.contains('suscrip')) {
    return Icons.subscriptions_rounded;
  }
  if (name.contains('salud') ||
      name.contains('farmacia') ||
      name.contains('gym') ||
      name.contains('pila')) {
    return Icons.favorite_rounded;
  }
  if (name.contains('educa') || name.contains('libro')) {
    return Icons.school_rounded;
  }
  if (name.contains('ocio') || name.contains('entreten')) {
    return Icons.celebration_rounded;
  }
  if (name.contains('ropa') || name.contains('calzado')) {
    return Icons.checkroom_rounded;
  }
  if (name.contains('deuda') ||
      name.contains('tarjeta') ||
      name.contains('crédito') ||
      name.contains('credito')) {
    return Icons.credit_card_rounded;
  }
  if (name.contains('regalo')) {
    return Icons.card_giftcard_rounded;
  }
  return Icons.grid_view_rounded;
}

/// Maps category names to representative Apple HIG System Colors (adapted for dark & light themes).
Color categoryColor(String? category, GVColors c) {
  final name = (category ?? '').toLowerCase();
  final d = c.isDark;
  if (name.contains('mercado') || name.contains('super')) {
    return d ? const Color(0xFF30D158) : const Color(0xFF16A34A); // Apple Green
  }
  if (name.contains('comida') || name.contains('restaurante') || name.contains('almuerzo')) {
    return d ? const Color(0xFFFF9F0A) : const Color(0xFFEA580C); // Apple Orange
  }
  if (name.contains('transporte') ||
      name.contains('uber') ||
      name.contains('auto') ||
      name.contains('gasolina') ||
      name.contains('moto')) {
    return d ? const Color(0xFF0A84FF) : const Color(0xFF0071E3); // Apple Blue
  }
  if (name.contains('vivienda') || name.contains('arriendo') || name.contains('hogar')) {
    return d ? const Color(0xFF5E5CE6) : const Color(0xFF4F46E5); // Apple Indigo
  }
  if (name.contains('salud') ||
      name.contains('farmacia') ||
      name.contains('gym') ||
      name.contains('pila')) {
    return d ? const Color(0xFFFF375F) : const Color(0xFFE11D48); // Apple Pink/Red
  }
  if (name.contains('suscrip') || name.contains('servicio') || name.contains('internet')) {
    return d ? const Color(0xFFBF5AF2) : const Color(0xFF7C3AED); // Apple Purple
  }
  if (name.contains('ocio') || name.contains('entreten')) {
    return d ? const Color(0xFF64D2FF) : const Color(0xFF0284C7); // Apple Cyan
  }
  if (name.contains('educa') || name.contains('libro')) {
    return d ? const Color(0xFF63E6E2) : const Color(0xFF0D9488); // Apple Mint
  }
  if (name.contains('deuda') ||
      name.contains('tarjeta') ||
      name.contains('crédito') ||
      name.contains('credito')) {
    return d ? const Color(0xFFFF453A) : const Color(0xFFDC2626); // Apple Red
  }
  if (name.contains('ropa') || name.contains('calzado')) {
    return d ? const Color(0xFFFF6482) : const Color(0xFFDB2777); // Apple Rose
  }
  if (name.contains('familia')) {
    return d ? const Color(0xFF32ADE6) : const Color(0xFF0284C7); // Apple Sky
  }
  if (name.contains('regalo')) {
    return d ? const Color(0xFFFFD60A) : const Color(0xFFCA8A04); // Apple Yellow
  }
  return d ? const Color(0xFF8E8E93) : const Color(0xFF64748B); // Apple Slate
}

class GVColors {
  final bool isDark;
  final Color bg;
  final Color card;
  final Color card2;
  final Color navGlass;
  final Color txt;
  final Color mut;
  final Color tertiary;
  final Color line;
  final Color lineStrong;
  final Color acc;
  final Color acc2;
  final Color ink;
  final Color green;
  final Color red;
  final Color amber;
  final Color blue;
  final Color placeholder;
  final List<Color> chartPalette;

  const GVColors({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.card2,
    required this.navGlass,
    required this.txt,
    required this.mut,
    required this.tertiary,
    required this.line,
    required this.lineStrong,
    required this.acc,
    required this.acc2,
    required this.ink,
    required this.green,
    required this.red,
    required this.amber,
    required this.blue,
    required this.placeholder,
    required this.chartPalette,
  });

  /// Calm matte obsidian dark palette with restrained Apple semantic accents.
  static const dark = GVColors(
    isDark: true,
    bg: Color(0xFF0B0B0E),
    card: Color(0xFF151519),
    card2: Color(0xFF1E1E24),
    navGlass: Color(0xE0151519),
    txt: Color(0xFFF5F5F7),
    mut: Color(0xFFA8A8B3),
    tertiary: Color(0xFF8E8E98),
    line: Color(0x14FFFFFF),
    lineStrong: Color(0x2EFFFFFF),
    acc: Color(0xFFF5F5F7),
    acc2: Color(0xFFD2D2D7),
    ink: Color(0xFF0B0B0E),
    green: Color(0xFF30D158),
    red: Color(0xFFFF453A),
    amber: Color(0xFFFF9F0A),
    blue: Color(0xFF0A84FF),
    placeholder: Color(0x66F5F5F7),
    chartPalette: [
      Color(0xFF0A84FF),
      Color(0xFF30D158),
      Color(0xFFFF9F0A),
      Color(0xFFBF5AF2),
      Color(0xFFFF453A),
      Color(0xFF64D2FF),
    ],
  );

  /// Calm daylight fintech palette with crisp white surfaces and whisper-soft hairlines.
  static const light = GVColors(
    isDark: false,
    bg: Color(0xFFF7F8FA),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF1F2F6),
    navGlass: Color(0xE6FFFFFF),
    txt: Color(0xFF111113),
    mut: Color(0xFF525866),
    tertiary: Color(0xFF636A79),
    line: Color(0x0E000000),
    lineStrong: Color(0x26000000),
    acc: Color(0xFF111113),
    acc2: Color(0xFF374151),
    ink: Color(0xFFFFFFFF),
    green: Color(0xFF16A34A),
    red: Color(0xFFDC2626),
    amber: Color(0xFFD97706),
    blue: Color(0xFF0071E3),
    placeholder: Color(0x66111113),
    chartPalette: [
      Color(0xFF0071E3),
      Color(0xFF16A34A),
      Color(0xFFD97706),
      Color(0xFF7C3AED),
      Color(0xFFDC2626),
      Color(0xFF0284C7),
    ],
  );

  /// Whisper-soft hairline elevation (flat in dark mode, ultra-subtle in light mode).
  List<BoxShadow> get cardShadow => isDark
      ? const []
      : const [BoxShadow(color: Color(0x06000000), blurRadius: 10, offset: Offset(0, 2))];

  static GVColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Standardized 8-tier Apple-inspired typographic hierarchy with tabular figure support.
class GVTxt {
  static const double fsDisplay = 38.0;
  static const double fsH1 = 26.0;
  static const double fsH2 = 22.0;
  static const double fsH3 = 16.0;
  static const double fsBody = 15.0;
  static const double fsSm = 13.5;
  static const double fsXs = 12.0;
  static const double fs2xs = 11.0;

  static bool get _isNativeApple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static const List<String> _appleFallbackStack = [
    '-apple-system',
    'BlinkMacSystemFont',
    'SF Pro Display',
    'SF Pro Text',
    'Helvetica Neue',
    'sans-serif',
  ];

  static final String? _interFontFamily = _isNativeApple ? null : GoogleFonts.inter().fontFamily;

  static TextStyle _font({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double? letterSpacing,
    required Color color,
    bool tabular = false,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      fontFamily: _isNativeApple
          ? (fontSize >= 20.0 ? '.SF Pro Display' : '.SF Pro Text')
          : _interFontFamily,
      fontFamilyFallback: _appleFallbackStack,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle display(GVColors c, {Color? color}) => _font(
    fontSize: fsDisplay,
    fontWeight: FontWeight.w700,
    height: 1.06,
    letterSpacing: -1.2,
    color: color ?? c.txt,
    tabular: true,
  );

  static TextStyle h1(GVColors c, {Color? color}) => _font(
    fontSize: fsH1,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.7,
    color: color ?? c.txt,
  );

  static TextStyle h2(GVColors c, {Color? color}) => _font(
    fontSize: fsH2,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.5,
    color: color ?? c.txt,
  );

  static TextStyle h3(GVColors c, {Color? color, bool tabular = false}) => _font(
    fontSize: fsH3,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.25,
    color: color ?? c.txt,
    tabular: tabular,
  );

  static TextStyle body(
    GVColors c, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    bool tabular = false,
  }) => _font(
    fontSize: fsBody,
    fontWeight: weight,
    height: 1.4,
    letterSpacing: -0.18,
    color: color ?? c.txt,
    tabular: tabular,
  );

  static TextStyle sm(
    GVColors c, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    bool tabular = false,
  }) => _font(
    fontSize: fsSm,
    fontWeight: weight,
    height: 1.45,
    letterSpacing: -0.12,
    color: color ?? c.mut,
    tabular: tabular,
  );

  static TextStyle xs(
    GVColors c, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
    bool tabular = false,
  }) => _font(
    fontSize: fsXs,
    fontWeight: weight,
    height: 1.35,
    letterSpacing: letterSpacing ?? -0.05,
    color: color ?? c.mut,
    tabular: tabular,
  );

  static TextStyle xs2(
    GVColors c, {
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
    bool tabular = false,
  }) => _font(
    fontSize: fs2xs,
    fontWeight: weight,
    height: 1.2,
    letterSpacing: letterSpacing ?? 0.2,
    color: color ?? c.tertiary,
    tabular: tabular,
  );
}

class GoldTheme {
  static ThemeData? _cachedLight;
  static ThemeData? _cachedDark;

  static ThemeData get light => _cachedLight ??= build(Brightness.light);
  static ThemeData get dark => _cachedDark ??= build(Brightness.dark);

  static ThemeData build(Brightness brightness) {
    final c = brightness == Brightness.dark ? GVColors.dark : GVColors.light;
    final base = brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light();
    final isNativeApple =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    final textFontFamily = isNativeApple ? '.SF Pro Text' : GoogleFonts.inter().fontFamily;
    final baseTextTheme = base.textTheme.apply(
      fontFamily: textFontFamily,
      fontFamilyFallback: GVTxt._appleFallbackStack,
      bodyColor: c.txt,
      displayColor: c.txt,
    );
    return base.copyWith(
      brightness: brightness,
      scaffoldBackgroundColor: c.bg,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.txt.withValues(alpha: 0.05),
      hoverColor: c.txt.withValues(alpha: 0.045),
      focusColor: c.blue.withValues(alpha: 0.16),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.acc,
        onPrimary: c.ink,
        secondary: c.acc2,
        onSecondary: c.ink,
        error: c.red,
        onError: Colors.white,
        surface: c.card,
        onSurface: c.txt,
      ),
      textTheme: baseTextTheme,
      dividerColor: c.line,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.isDark ? const Color(0xFF242429) : const Color(0xFF1D1D1F),
        contentTextStyle: GVTxt.sm(c, weight: FontWeight.w500, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class GoldVaultLogo extends StatelessWidget {
  final double fontSize;
  final Color? textColor;
  final Color? accentColor;

  const GoldVaultLogo({super.key, this.fontSize = GVTxt.fsH2, this.textColor, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final primaryTxt = textColor ?? c.txt;
    final secondaryTxt = accentColor ?? c.mut;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(fontSize * 1.05, fontSize * 1.05),
            painter: _VaultVMarkPainter(primaryTxt),
          ),
          const SizedBox(width: 8),
          RichText(
            text: TextSpan(
              style: GVTxt._font(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                height: 1.08,
                letterSpacing: -0.5,
                color: primaryTxt,
              ),
              children: [
                const TextSpan(text: 'Gold'),
                TextSpan(
                  text: 'Vault',
                  style: TextStyle(color: secondaryTxt, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone folded geometric V emblem widget supporting choreographed
/// wireframe-trace, solid-fill, and specular sheen reveal animation.
class GoldVaultMark extends StatelessWidget {
  final double size;
  final Color? color;
  final double progress;
  final double sheenProgress;

  const GoldVaultMark({
    super.key,
    this.size = 36,
    this.color,
    this.progress = 1.0,
    this.sheenProgress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _VaultVMarkPainter(color ?? c.txt, progress: progress, sheenProgress: sheenProgress),
    );
  }
}

/// Minimalist folded geometric V emblem matching the GoldVault app icon.
/// Animates from precision wireframe path tracing into solid folded facets with a
/// diagonal light sheen sweep.
class _VaultVMarkPainter extends CustomPainter {
  final Color color;
  final double progress;
  final double sheenProgress;

  _VaultVMarkPainter(this.color, {this.progress = 1.0, this.sheenProgress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    final leftArm = Path()
      ..moveTo(5.8 * sx, 4.2 * sy)
      ..lineTo(3.0 * sx, 8.8 * sy)
      ..lineTo(10.8 * sx, 20.4 * sy)
      ..lineTo(13.5 * sx, 15.8 * sy)
      ..close();

    final innerFacet = Path()
      ..moveTo(14.5 * sx, 4.2 * sy)
      ..lineTo(10.9 * sx, 10.4 * sy)
      ..lineTo(13.4 * sx, 14.4 * sy)
      ..lineTo(18.0 * sx, 6.6 * sy)
      ..lineTo(16.7 * sx, 4.2 * sy)
      ..close();

    final rightArm = Path()
      ..moveTo(16.7 * sx, 4.2 * sy)
      ..lineTo(19.6 * sx, 4.2 * sy)
      ..lineTo(22.0 * sx, 8.4 * sy)
      ..lineTo(14.8 * sx, 20.6 * sy)
      ..lineTo(11.4 * sx, 20.6 * sy)
      ..lineTo(18.4 * sx, 8.6 * sy)
      ..close();

    // Fast path for static rendering (in-app header / completed state without sheen)
    if (progress >= 0.999 && sheenProgress <= 0.001) {
      final primary = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      final fold = Paint()
        ..color = color.withValues(alpha: 0.72)
        ..style = PaintingStyle.fill;
      canvas.drawPath(leftArm, primary);
      canvas.drawPath(innerFacet, fold);
      canvas.drawPath(rightArm, primary);
      return;
    }

    // Phase 1: Wireframe blueprint stroke tracing (0.0 -> 0.58)
    final traceT = (progress / 0.58).clamp(0.0, 1.0);
    // Phase 2: Solid facet fill-in (0.42 -> 1.0)
    final fillT = ((progress - 0.42) / 0.58).clamp(0.0, 1.0);

    void drawFacet(Path path, double targetAlpha, double delay) {
      final localTrace = ((traceT - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      final localFill = ((fillT - delay * 0.5) / (1.0 - delay * 0.5)).clamp(0.0, 1.0);

      if (localTrace > 0 && localFill < 0.98) {
        final strokeAlpha = (1.0 - localFill * 0.85).clamp(0.0, 1.0);
        final strokePaint = Paint()
          ..color = color.withValues(alpha: strokeAlpha * 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15 * sx
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;

        for (final metric in path.computeMetrics()) {
          final partial = metric.extractPath(0, metric.length * localTrace);
          canvas.drawPath(partial, strokePaint);
        }
      }

      if (localFill > 0) {
        final fillPaint = Paint()
          ..color = color.withValues(alpha: targetAlpha * localFill)
          ..style = PaintingStyle.fill;
        canvas.drawPath(path, fillPaint);
      }
    }

    drawFacet(leftArm, 1.0, 0.0);
    drawFacet(innerFacet, 0.72, 0.14);
    drawFacet(rightArm, 1.0, 0.24);

    // Phase 3: Diagonal specular sheen sweep across the assembled mark
    if (sheenProgress > 0.0 && sheenProgress < 1.0 && fillT > 0.5) {
      final combined = Path()
        ..addPath(leftArm, Offset.zero)
        ..addPath(innerFacet, Offset.zero)
        ..addPath(rightArm, Offset.zero);
      canvas.save();
      canvas.clipPath(combined);
      final sweepX = -size.width + (size.width * 3.0 * sheenProgress);
      final sheenRect = Rect.fromLTWH(
        sweepX,
        -size.height * 0.2,
        size.width * 0.7,
        size.height * 1.4,
      );
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(sheenRect);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), sheenPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _VaultVMarkPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.progress != progress ||
      oldDelegate.sheenProgress != sheenProgress;
}
