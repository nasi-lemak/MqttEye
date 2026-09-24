import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const seed = Color(0xFF3F7CF4);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
    );
    return base.copyWith(
      scaffoldBackgroundColor: b == Brightness.dark
          ? const Color(0xFF0F1115)
          : scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: b == Brightness.dark
            ? const Color(0xFF0F1115)
            : scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: b == Brightness.dark
            ? const Color(0xFF181B21)
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        isDense: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: b == Brightness.dark
            ? const Color(0xFF15181D)
            : scheme.surfaceContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      listTileTheme: const ListTileThemeData(dense: false),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Monospace style used for topics and payloads.
  static TextStyle mono(BuildContext context, {double? size, Color? color}) =>
      TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Menlo', 'Roboto Mono', 'Courier'],
        fontSize: size ?? 13,
        color: color,
        height: 1.35,
      );

  /// Syntax colors for JSON highlighting.
  static JsonColors jsonColors(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const JsonColors(
          key: Color(0xFF82AAFF),
          string: Color(0xFFC3E88D),
          number: Color(0xFFF78C6C),
          literal: Color(0xFFC792EA),
          punctuation: Color(0xFF89DDFF),
        )
      : const JsonColors(
          key: Color(0xFF1F4FB5),
          string: Color(0xFF2E7D32),
          number: Color(0xFFD84315),
          literal: Color(0xFF7B1FA2),
          punctuation: Color(0xFF546E7A),
        );

  static const success = Color(0xFF2BB673);
  static const warning = Color(0xFFF5A623);
  static const danger = Color(0xFFE5484D);
  static const outgoing = Color(0xFF7B61FF);
  static const flash = Color(0xFF3F7CF4);
}

class JsonColors {
  const JsonColors({
    required this.key,
    required this.string,
    required this.number,
    required this.literal,
    required this.punctuation,
  });
  final Color key;
  final Color string;
  final Color number;
  final Color literal;
  final Color punctuation;
}
