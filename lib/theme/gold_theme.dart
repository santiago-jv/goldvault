import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Unified geometry tokens aligned with Apple Human Interface Guidelines
/// and minimalist fintech surfaces (Copilot / Apple Wallet / Revolut).
class GVRadius {
  static const double xs = 8.0;
  static const double squircle = 11.0;
  static const double control = 12.0;
  static const double md = 14.0;
  static const double card = 16.0;
  static const double bento = 18.0;
  static const double xl = 24.0;
  static const double sheet = 28.0;
  static const double pill = 999.0;
}

/// Unified spacing scale across screens and components.
class GVSpacing {
  static const double xxs = 4.0;
  static const double xs = 6.0;
  static const double sm = 10.0;
  static const double s12 = 12.0;
  static const double s14 = 14.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double s24 = 24.0;
  static const double xl = 28.0;
  static const double xxl = 36.0;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(md, s12, md, xxl);
  static const EdgeInsets homePadding = EdgeInsets.fromLTRB(lg, s14, lg, xxl);
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(lg, xxs, lg, s24);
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

class GVColors extends ThemeExtension<GVColors> {
  // Official Google brand mark colors (kept centralized inside lib/theme/).
  static const Color googleRed = Color(0xFFEA4335);
  static const Color googleYellow = Color(0xFFFBBC05);
  static const Color googleGreen = Color(0xFF34A853);
  static const Color googleBlue = Color(0xFF4285F4);

  final bool isDark;
  final Color bg;
  final Color card;
  final Color card2;
  final Color navGlass;
  final Color glassBorder;
  final Color glassInnerHighlight;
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

  // Surface, button, splash, and toast semantic tokens.
  final Color anodizedTop;
  final Color anodizedMid;
  final Color anodizedBottom;
  final Color anodizedBorder;
  final Color darkButtonBg;
  final Color darkButtonFg;
  final Color googleButtonBg;
  final Color googleButtonFg;
  final Color googleButtonBorder;
  final Color splashBadgeBg;
  final Color splashBadgeBorder;
  final Color splashMarkFg;
  final Color toastBg;
  final Color toastFg;

  // Interactive state tokens.
  final Color hoverOverlay;
  final Color pressedOverlay;
  final Color focusRing;

  // Financial semantic subtle surface + border pairs.
  final Color positiveBg;
  final Color positiveBorder;
  final Color negativeBg;
  final Color negativeBorder;
  final Color warningBg;
  final Color warningBorder;
  final Color infoBg;
  final Color infoBorder;
  final Color accentBg;
  final Color accentBorder;

  final List<Color> chartPalette;

  const GVColors({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.card2,
    required this.navGlass,
    required this.glassBorder,
    required this.glassInnerHighlight,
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
    required this.anodizedTop,
    required this.anodizedMid,
    required this.anodizedBottom,
    required this.anodizedBorder,
    required this.darkButtonBg,
    required this.darkButtonFg,
    required this.googleButtonBg,
    required this.googleButtonFg,
    required this.googleButtonBorder,
    required this.splashBadgeBg,
    required this.splashBadgeBorder,
    required this.splashMarkFg,
    required this.toastBg,
    required this.toastFg,
    required this.hoverOverlay,
    required this.pressedOverlay,
    required this.focusRing,
    required this.positiveBg,
    required this.positiveBorder,
    required this.negativeBg,
    required this.negativeBorder,
    required this.warningBg,
    required this.warningBorder,
    required this.infoBg,
    required this.infoBorder,
    required this.accentBg,
    required this.accentBorder,
    required this.chartPalette,
  });

  /// Calm matte obsidian dark palette with restrained Apple semantic accents.
  static const dark = GVColors(
    isDark: true,
    bg: Color(0xFF0B0B0E),
    card: Color(0xFF151519),
    card2: Color(0xFF1E1E24),
    navGlass: Color(0xCC151519),
    glassBorder: Color(0x28FFFFFF),
    glassInnerHighlight: Color(0x18FFFFFF),
    txt: Color(0xFFF5F5F7),
    mut: Color(0xFFA8A8B3),
    tertiary: Color(0xFF91919D),
    line: Color(0x14FFFFFF),
    lineStrong: Color(0x2EFFFFFF),
    acc: Color(0xFFF5F5F7),
    acc2: Color(0xFFD2D2D7),
    ink: Color(0xFF0B0B0E),
    green: Color(0xFF30D158),
    red: Color(0xFFFF453A),
    amber: Color(0xFFFF9F0A),
    blue: Color(0xFF56AAFF),
    placeholder: Color(0x66F5F5F7),
    anodizedTop: Color(0xFF232328),
    anodizedMid: Color(0xFF141418),
    anodizedBottom: Color(0xFF0C0C0E),
    anodizedBorder: Color(0x24FFFFFF),
    darkButtonBg: Color(0xFFF5F5F7),
    darkButtonFg: Color(0xFF121214),
    googleButtonBg: Color(0xFFFFFFFF),
    googleButtonFg: Color(0xFF1D1D1F),
    googleButtonBorder: Color(0x2EFFFFFF),
    splashBadgeBg: Color(0xFF151519),
    splashBadgeBorder: Color(0x2EFFFFFF),
    splashMarkFg: Color(0xFFF5F5F7),
    toastBg: Color(0xFF242429),
    toastFg: Color(0xFFFFFFFF),
    hoverOverlay: Color(0x0DFFFFFF),
    pressedOverlay: Color(0x14FFFFFF),
    focusRing: Color(0xFF56AAFF),
    positiveBg: Color(0x2230D158),
    positiveBorder: Color(0x4430D158),
    negativeBg: Color(0x20FF453A),
    negativeBorder: Color(0x42FF453A),
    warningBg: Color(0x24FF9F0A),
    warningBorder: Color(0x52FF9F0A),
    infoBg: Color(0x2256AAFF),
    infoBorder: Color(0x4456AAFF),
    accentBg: Color(0x1DF5F5F7),
    accentBorder: Color(0x3DF5F5F7),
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
    navGlass: Color(0xD9FFFFFF),
    glassBorder: Color(0x22000000),
    glassInnerHighlight: Color(0xB3FFFFFF),
    txt: Color(0xFF111113),
    mut: Color(0xFF525866),
    tertiary: Color(0xFF5C6372),
    line: Color(0x0E000000),
    lineStrong: Color(0x26000000),
    acc: Color(0xFF111113),
    acc2: Color(0xFF374151),
    ink: Color(0xFFFFFFFF),
    green: Color(0xFF087338),
    red: Color(0xFFDC2626),
    amber: Color(0xFF954A00),
    blue: Color(0xFF005EBE),
    placeholder: Color(0x66111113),
    anodizedTop: Color(0xFF232328),
    anodizedMid: Color(0xFF141418),
    anodizedBottom: Color(0xFF0C0C0E),
    anodizedBorder: Color(0x24FFFFFF),
    darkButtonBg: Color(0xFF1D1D1F),
    darkButtonFg: Color(0xFFFFFFFF),
    googleButtonBg: Color(0xFFFFFFFF),
    googleButtonFg: Color(0xFF1D1D1F),
    googleButtonBorder: Color(0x22000000),
    splashBadgeBg: Color(0xFF0B0B0E),
    splashBadgeBorder: Color(0x1C000000),
    splashMarkFg: Color(0xFFF5F5F7),
    toastBg: Color(0xFF1D1D1F),
    toastFg: Color(0xFFFFFFFF),
    hoverOverlay: Color(0x0A000000),
    pressedOverlay: Color(0x12000000),
    focusRing: Color(0xFF005EBE),
    positiveBg: Color(0x1A087338),
    positiveBorder: Color(0x38087338),
    negativeBg: Color(0x18DC2626),
    negativeBorder: Color(0x36DC2626),
    warningBg: Color(0x1A954A00),
    warningBorder: Color(0x47954A00),
    infoBg: Color(0x1A005EBE),
    infoBorder: Color(0x38005EBE),
    accentBg: Color(0x12111113),
    accentBorder: Color(0x33111113),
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

  /// Elevated shadow for anodized hero surfaces.
  List<BoxShadow> get anodizedShadow => const [
    BoxShadow(color: Color(0x2E000000), blurRadius: 28, offset: Offset(0, 12)),
    BoxShadow(color: Color(0x12000000), blurRadius: 6, offset: Offset(0, 2)),
  ];

  /// Subtle thumb elevation for segmented controls in light mode.
  List<BoxShadow>? get segmentThumbShadow => isDark
      ? null
      : const [BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 1))];

  /// Ambient shadow for floating navigation capsule.
  List<BoxShadow> get dockShadow => isDark
      ? const [BoxShadow(color: Color(0x52000000), blurRadius: 24, offset: Offset(0, 10))]
      : const [
          BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ];

  /// Ambient shadow for startup splash emblem badge.
  List<BoxShadow> get splashBadgeShadow => [
    BoxShadow(
      color: Color(isDark ? 0x6B000000 : 0x24000000),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  @override
  GVColors copyWith({
    bool? isDark,
    Color? bg,
    Color? card,
    Color? card2,
    Color? navGlass,
    Color? glassBorder,
    Color? glassInnerHighlight,
    Color? txt,
    Color? mut,
    Color? tertiary,
    Color? line,
    Color? lineStrong,
    Color? acc,
    Color? acc2,
    Color? ink,
    Color? green,
    Color? red,
    Color? amber,
    Color? blue,
    Color? placeholder,
    Color? anodizedTop,
    Color? anodizedMid,
    Color? anodizedBottom,
    Color? anodizedBorder,
    Color? darkButtonBg,
    Color? darkButtonFg,
    Color? googleButtonBg,
    Color? googleButtonFg,
    Color? googleButtonBorder,
    Color? splashBadgeBg,
    Color? splashBadgeBorder,
    Color? splashMarkFg,
    Color? toastBg,
    Color? toastFg,
    Color? hoverOverlay,
    Color? pressedOverlay,
    Color? focusRing,
    Color? positiveBg,
    Color? positiveBorder,
    Color? negativeBg,
    Color? negativeBorder,
    Color? warningBg,
    Color? warningBorder,
    Color? infoBg,
    Color? infoBorder,
    Color? accentBg,
    Color? accentBorder,
    List<Color>? chartPalette,
  }) {
    return GVColors(
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      card: card ?? this.card,
      card2: card2 ?? this.card2,
      navGlass: navGlass ?? this.navGlass,
      glassBorder: glassBorder ?? this.glassBorder,
      glassInnerHighlight: glassInnerHighlight ?? this.glassInnerHighlight,
      txt: txt ?? this.txt,
      mut: mut ?? this.mut,
      tertiary: tertiary ?? this.tertiary,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      acc: acc ?? this.acc,
      acc2: acc2 ?? this.acc2,
      ink: ink ?? this.ink,
      green: green ?? this.green,
      red: red ?? this.red,
      amber: amber ?? this.amber,
      blue: blue ?? this.blue,
      placeholder: placeholder ?? this.placeholder,
      anodizedTop: anodizedTop ?? this.anodizedTop,
      anodizedMid: anodizedMid ?? this.anodizedMid,
      anodizedBottom: anodizedBottom ?? this.anodizedBottom,
      anodizedBorder: anodizedBorder ?? this.anodizedBorder,
      darkButtonBg: darkButtonBg ?? this.darkButtonBg,
      darkButtonFg: darkButtonFg ?? this.darkButtonFg,
      googleButtonBg: googleButtonBg ?? this.googleButtonBg,
      googleButtonFg: googleButtonFg ?? this.googleButtonFg,
      googleButtonBorder: googleButtonBorder ?? this.googleButtonBorder,
      splashBadgeBg: splashBadgeBg ?? this.splashBadgeBg,
      splashBadgeBorder: splashBadgeBorder ?? this.splashBadgeBorder,
      splashMarkFg: splashMarkFg ?? this.splashMarkFg,
      toastBg: toastBg ?? this.toastBg,
      toastFg: toastFg ?? this.toastFg,
      hoverOverlay: hoverOverlay ?? this.hoverOverlay,
      pressedOverlay: pressedOverlay ?? this.pressedOverlay,
      focusRing: focusRing ?? this.focusRing,
      positiveBg: positiveBg ?? this.positiveBg,
      positiveBorder: positiveBorder ?? this.positiveBorder,
      negativeBg: negativeBg ?? this.negativeBg,
      negativeBorder: negativeBorder ?? this.negativeBorder,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      infoBg: infoBg ?? this.infoBg,
      infoBorder: infoBorder ?? this.infoBorder,
      accentBg: accentBg ?? this.accentBg,
      accentBorder: accentBorder ?? this.accentBorder,
      chartPalette: chartPalette ?? this.chartPalette,
    );
  }

  @override
  GVColors lerp(ThemeExtension<GVColors>? other, double t) {
    if (other is! GVColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    final paletteLen = chartPalette.length < other.chartPalette.length
        ? chartPalette.length
        : other.chartPalette.length;
    return GVColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: l(bg, other.bg),
      card: l(card, other.card),
      card2: l(card2, other.card2),
      navGlass: l(navGlass, other.navGlass),
      glassBorder: l(glassBorder, other.glassBorder),
      glassInnerHighlight: l(glassInnerHighlight, other.glassInnerHighlight),
      txt: l(txt, other.txt),
      mut: l(mut, other.mut),
      tertiary: l(tertiary, other.tertiary),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      acc: l(acc, other.acc),
      acc2: l(acc2, other.acc2),
      ink: l(ink, other.ink),
      green: l(green, other.green),
      red: l(red, other.red),
      amber: l(amber, other.amber),
      blue: l(blue, other.blue),
      placeholder: l(placeholder, other.placeholder),
      anodizedTop: l(anodizedTop, other.anodizedTop),
      anodizedMid: l(anodizedMid, other.anodizedMid),
      anodizedBottom: l(anodizedBottom, other.anodizedBottom),
      anodizedBorder: l(anodizedBorder, other.anodizedBorder),
      darkButtonBg: l(darkButtonBg, other.darkButtonBg),
      darkButtonFg: l(darkButtonFg, other.darkButtonFg),
      googleButtonBg: l(googleButtonBg, other.googleButtonBg),
      googleButtonFg: l(googleButtonFg, other.googleButtonFg),
      googleButtonBorder: l(googleButtonBorder, other.googleButtonBorder),
      splashBadgeBg: l(splashBadgeBg, other.splashBadgeBg),
      splashBadgeBorder: l(splashBadgeBorder, other.splashBadgeBorder),
      splashMarkFg: l(splashMarkFg, other.splashMarkFg),
      toastBg: l(toastBg, other.toastBg),
      toastFg: l(toastFg, other.toastFg),
      hoverOverlay: l(hoverOverlay, other.hoverOverlay),
      pressedOverlay: l(pressedOverlay, other.pressedOverlay),
      focusRing: l(focusRing, other.focusRing),
      positiveBg: l(positiveBg, other.positiveBg),
      positiveBorder: l(positiveBorder, other.positiveBorder),
      negativeBg: l(negativeBg, other.negativeBg),
      negativeBorder: l(negativeBorder, other.negativeBorder),
      warningBg: l(warningBg, other.warningBg),
      warningBorder: l(warningBorder, other.warningBorder),
      infoBg: l(infoBg, other.infoBg),
      infoBorder: l(infoBorder, other.infoBorder),
      accentBg: l(accentBg, other.accentBg),
      accentBorder: l(accentBorder, other.accentBorder),
      chartPalette: [
        for (var i = 0; i < paletteLen; i++) l(chartPalette[i], other.chartPalette[i]),
      ],
    );
  }

  static GVColors of(BuildContext context) {
    return Theme.of(context).extension<GVColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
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
      hoverColor: c.hoverOverlay,
      focusColor: c.focusRing.withValues(alpha: 0.16),
      extensions: <ThemeExtension<dynamic>>[c],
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
        backgroundColor: c.toastBg,
        contentTextStyle: GVTxt.sm(c, weight: FontWeight.w500, color: c.toastFg),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GVRadius.md)),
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
