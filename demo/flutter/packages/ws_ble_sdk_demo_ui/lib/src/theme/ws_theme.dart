import 'package:material_ui/material_ui.dart';

class WsPalette {
  const WsPalette({
    required this.isDark,
    required this.canvas,
    required this.card,
    required this.elevated,
    required this.subtle,
    required this.border,
    required this.borderStrong,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.primary,
    required this.primarySoft,
    required this.emerald,
    required this.emeraldSoft,
    required this.coral,
    required this.coralSoft,
    required this.violet,
    required this.violetSoft,
    required this.amber,
    required this.amberSoft,
    required this.sky,
    required this.skySoft,
    required this.deepSleep,
    required this.lightSleep,
    required this.remSleep,
  });

  final bool isDark;
  final Color canvas;
  final Color card;
  final Color elevated;
  final Color subtle;
  final Color border;
  final Color borderStrong;
  final Color text1;
  final Color text2;
  final Color text3;
  final Color primary;
  final Color primarySoft;
  final Color emerald;
  final Color emeraldSoft;
  final Color coral;
  final Color coralSoft;
  final Color violet;
  final Color violetSoft;
  final Color amber;
  final Color amberSoft;
  final Color sky;
  final Color skySoft;
  final Color deepSleep;
  final Color lightSleep;
  final Color remSleep;

  static const light = WsPalette(
    isDark: false,
    canvas: Color(0xFFF4F6FA),
    card: Color(0xFFFFFFFF),
    elevated: Color(0xF5FFFFFF),
    subtle: Color(0xFFF0F3F9),
    border: Color(0x120F172A),
    borderStrong: Color(0x210F172A),
    text1: Color(0xFF0F172A),
    text2: Color(0xFF475569),
    text3: Color(0xFF94A3B8),
    primary: Color(0xFF2563EB),
    primarySoft: Color(0x1A2563EB),
    emerald: Color(0xFF10B981),
    emeraldSoft: Color(0x1F10B981),
    coral: Color(0xFFF43F5E),
    coralSoft: Color(0x1CF43F5E),
    violet: Color(0xFF7C3AED),
    violetSoft: Color(0x1C7C3AED),
    amber: Color(0xFFF59E0B),
    amberSoft: Color(0x21F59E0B),
    sky: Color(0xFF0EA5E9),
    skySoft: Color(0x1F0EA5E9),
    deepSleep: Color(0xFF4F46E5),
    lightSleep: Color(0xFF60A5FA),
    remSleep: Color(0xFFA78BFA),
  );

  static const dark = WsPalette(
    isDark: true,
    canvas: Color(0xFF0B1120),
    card: Color(0xFF131C31),
    elevated: Color(0xF2152038),
    subtle: Color(0xFF1B2640),
    border: Color(0x1F94A3B8),
    borderStrong: Color(0x3894A3B8),
    text1: Color(0xFFF8FAFC),
    text2: Color(0xFF94A3B8),
    text3: Color(0xFF64748B),
    primary: Color(0xFF3B82F6),
    primarySoft: Color(0x2E3B82F6),
    emerald: Color(0xFF34D399),
    emeraldSoft: Color(0x2934D399),
    coral: Color(0xFFFB7185),
    coralSoft: Color(0x29FB7185),
    violet: Color(0xFFA78BFA),
    violetSoft: Color(0x29A78BFA),
    amber: Color(0xFFFBBF24),
    amberSoft: Color(0x29FBBF24),
    sky: Color(0xFF38BDF8),
    skySoft: Color(0x2938BDF8),
    deepSleep: Color(0xFF818CF8),
    lightSleep: Color(0xFF60A5FA),
    remSleep: Color(0xFFC4B5FD),
  );
}

class WsThemeScope extends InheritedWidget {
  const WsThemeScope({
    super.key,
    required this.palette,
    required this.dark,
    required super.child,
  });

  final WsPalette palette;
  final bool dark;

  static WsPalette of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WsThemeScope>()!.palette;
  }

  @override
  bool updateShouldNotify(WsThemeScope oldWidget) {
    return palette != oldWidget.palette || dark != oldWidget.dark;
  }
}

ThemeData wsMaterialTheme(bool dark) {
  final palette = dark ? WsPalette.dark : WsPalette.light;
  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: palette.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: palette.card,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.card,
      contentTextStyle: TextStyle(color: palette.text1),
    ),
  );
}
