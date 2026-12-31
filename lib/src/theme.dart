import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Widget sizes: compact for desktops, larger for touch.
@immutable
class CortlandMetrics {
  const CortlandMetrics({
    required this.controlHeight,
    required this.smallControlHeight,
    required this.rowHeight,
    required this.fontSize,
    required this.smallFontSize,
    required this.controlRadius,
    required this.controlPadding,
    required this.switchSize,
  });

  final double controlHeight;
  final double smallControlHeight;
  final double rowHeight;
  final double fontSize;
  final double smallFontSize;
  final double controlRadius;
  final double controlPadding;
  final Size switchSize;

  static const desktop = CortlandMetrics(
    controlHeight: 26,
    smallControlHeight: 22,
    rowHeight: 30,
    fontSize: 13,
    smallFontSize: 11,
    controlRadius: 6,
    controlPadding: 12,
    switchSize: Size(38, 22),
  );

  static const touch = CortlandMetrics(
    controlHeight: 44,
    smallControlHeight: 34,
    rowHeight: 48,
    fontSize: 17,
    smallFontSize: 13,
    controlRadius: 10,
    controlPadding: 16,
    switchSize: Size(52, 32),
  );

  /// The sizes for the current platform.
  static CortlandMetrics get platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.android => touch,
    _ => desktop,
  };
}

/// Colors, text styles and sizes. Apps can share one look and differ in [accent].
@immutable
class CortlandThemeData {
  const CortlandThemeData({
    required this.brightness,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.window,
    required this.sidebar,
    required this.content,
    required this.control,
    required this.controlPressed,
    required this.controlBorder,
    required this.menu,
    required this.switchOff,
    required this.text,
    required this.secondaryText,
    required this.separator,
    required this.hover,
    required this.selection,
    required this.metrics,
    this.fontFamily,
    this.fontFamilyFallback,
  });

  static const defaultAccent = Color(0xFF007AFF);

  factory CortlandThemeData.light({
    Color accent = defaultAccent,
    CortlandMetrics? metrics,
    String? fontFamily,
    List<String>? fontFamilyFallback,
  }) => CortlandThemeData(
    brightness: Brightness.light,
    accent: accent,
    onAccent: _readableOn(accent),
    danger: const Color(0xFFD70015),
    window: const Color(0xFFF5F5F7),
    sidebar: const Color(0xFFEBEBEE),
    content: const Color(0xFFFFFFFF),
    control: const Color(0xFFFFFFFF),
    controlPressed: const Color(0xFFE6E6E9),
    controlBorder: const Color(0x26000000),
    menu: const Color(0xFFF9F9FA),
    switchOff: const Color(0xFFD5D5D9),
    text: const Color(0xFF1D1D1F),
    secondaryText: const Color(0xFF6A6A70),
    separator: const Color(0x1A000000),
    hover: const Color(0x0D000000),
    selection: const Color(0x17000000),
    metrics: metrics ?? CortlandMetrics.platform,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
  );

  factory CortlandThemeData.dark({
    Color accent = const Color(0xFF0A84FF),
    CortlandMetrics? metrics,
    String? fontFamily,
    List<String>? fontFamilyFallback,
  }) => CortlandThemeData(
    brightness: Brightness.dark,
    accent: accent,
    onAccent: _readableOn(accent),
    danger: const Color(0xFFFF6961),
    window: const Color(0xFF1E1E20),
    sidebar: const Color(0xFF29292C),
    content: const Color(0xFF2A2A2D),
    control: const Color(0xFF47474B),
    controlPressed: const Color(0xFF5A5A5F),
    controlBorder: const Color(0x24FFFFFF),
    menu: const Color(0xFF323236),
    switchOff: const Color(0xFF56565B),
    text: const Color(0xFFF5F5F7),
    secondaryText: const Color(0xFFA9A9B0),
    separator: const Color(0x1FFFFFFF),
    hover: const Color(0x12FFFFFF),
    selection: const Color(0x21FFFFFF),
    metrics: metrics ?? CortlandMetrics.platform,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
  );

  final Brightness brightness;
  final Color accent;
  final Color onAccent;
  final Color danger;
  final Color window;
  final Color sidebar;
  final Color content;
  final Color control;
  final Color controlPressed;
  final Color controlBorder;
  final Color menu;
  final Color switchOff;
  final Color text;
  final Color secondaryText;
  final Color separator;
  final Color hover;
  final Color selection;
  final CortlandMetrics metrics;

  /// Defaults to the system font on Apple platforms, and to the bundled Pretendard elsewhere.
  final String? fontFamily;

  /// Fonts for characters that [fontFamily] lacks.
  ///
  /// Apps rarely need it, as the platform finds a font by itself. Widget tests don't, so they need it to draw
  /// such characters.
  final List<String>? fontFamilyFallback;

  /// Prefers white text, and uses dark text only on light accents such as yellow.
  static Color _readableOn(Color color) =>
      color.computeLuminance() > 0.45 ? const Color(0xFF1D1D1F) : const Color(0xFFFFFFFF);

  TextStyle get body => _style(metrics.fontSize, text);
  TextStyle get small => _style(metrics.smallFontSize, secondaryText);
  TextStyle get title => _style(metrics.fontSize + 9, text).copyWith(fontWeight: FontWeight.w700);
  TextStyle get heading => body.copyWith(fontWeight: FontWeight.w600);

  TextStyle _style(double size, Color color) {
    final apple = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
    return TextStyle(
      inherit: false,
      fontFamily: fontFamily ?? (apple ? '.AppleSystemUIFont' : 'packages/cortland_ui/Pretendard'),
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      height: 1.3,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: color,
      textBaseline: TextBaseline.alphabetic,
      leadingDistribution: TextLeadingDistribution.even,
      decoration: TextDecoration.none,
    );
  }
}

/// Gives [CortlandThemeData] to the widgets below. Without it, defaults follow the platform brightness.
class CortlandTheme extends InheritedTheme {
  const CortlandTheme({super.key, required this.data, required super.child});

  final CortlandThemeData data;

  static CortlandThemeData of(BuildContext context) {
    final theme = context.dependOnInheritedWidgetOfExactType<CortlandTheme>();
    if (theme != null) return theme.data;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark
        ? CortlandThemeData.dark()
        : CortlandThemeData.light();
  }

  @override
  bool updateShouldNotify(CortlandTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) => CortlandTheme(data: data, child: child);
}
