import 'package:flutter/material.dart';

/// Colours with a fixed meaning. Every one of them passes WCAG AA (4.5:1) as
/// text on the page and card backgrounds of its theme; `theme_test.dart`
/// checks that.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.outgoing,
    required this.json,
  });

  /// Connected, acknowledged, passed.
  final Color success;

  /// Needs attention: reconnecting, overdue, unconfirmed, retained.
  final Color warning;

  /// Failed, refused, destructive, production.
  final Color danger;

  /// Published by this app (as opposed to received).
  final Color outgoing;

  final JsonColors json;

  static const light = AppColors(
    success: Color(0xFF1A7A48),
    warning: Color(0xFF8A5A00),
    danger: Color(0xFFC02B33),
    outgoing: Color(0xFF6B3FD4),
    json: JsonColors(
      key: Color(0xFF1F4FB5),
      string: Color(0xFF256B2A),
      number: Color(0xFFB03A0E),
      literal: Color(0xFF7B1FA2),
      punctuation: Color(0xFF546070),
    ),
  );

  static const dark = AppColors(
    success: Color(0xFF4CC38A),
    warning: Color(0xFFF0B44C),
    danger: Color(0xFFFF8589),
    outgoing: Color(0xFFB39DFF),
    json: JsonColors(
      key: Color(0xFF8AB4FF),
      string: Color(0xFFB5D99C),
      number: Color(0xFFF5A97F),
      literal: Color(0xFFD0A6F0),
      punctuation: Color(0xFF9AA7B8),
    ),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppColors.dark
          : AppColors.light);
}

/// Corner radii: controls and panels share one, dialogs and sheets another.
abstract final class Corner {
  static const control = 8.0;
  static const sheet = 16.0;
}

/// The look of the app: neutral surfaces, hairline borders instead of
/// shadows, one accent colour, and colour otherwise only where it means
/// something (see [AppColors]).
class AppTheme {
  AppTheme._();

  static const _accentLight = Color(0xFF1F5FD6);
  static const _accentDark = Color(0xFF7FB0FF);

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: _accentLight,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE8FF),
    onPrimaryContainer: Color(0xFF0B2E6F),
    secondary: Color(0xFF4A5666),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDFE7F2),
    onSecondaryContainer: Color(0xFF1E2A38),
    error: Color(0xFFC02B33),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE4E5),
    onErrorContainer: Color(0xFF6E1117),
    surface: Color(0xFFFAFBFC),
    onSurface: Color(0xFF1A1F26),
    onSurfaceVariant: Color(0xFF525D6B),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFF2F4F7),
    surfaceContainerHigh: Color(0xFFECEFF3),
    surfaceContainerHighest: Color(0xFFE4E8ED),
    outline: Color(0xFF667180),
    outlineVariant: Color(0xFFD5DBE2),
    inverseSurface: Color(0xFF262D36),
    onInverseSurface: Color(0xFFF2F4F7),
    inversePrimary: _accentDark,
  );

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _accentDark,
    onPrimary: Color(0xFF06224F),
    primaryContainer: Color(0xFF1D3A6B),
    onPrimaryContainer: Color(0xFFD6E5FF),
    secondary: Color(0xFFB3C0D0),
    onSecondary: Color(0xFF1C2733),
    secondaryContainer: Color(0xFF2A3644),
    onSecondaryContainer: Color(0xFFDCE5F0),
    error: Color(0xFFFF8589),
    onError: Color(0xFF4A0A0D),
    errorContainer: Color(0xFF54181C),
    onErrorContainer: Color(0xFFFFDADB),
    surface: Color(0xFF0E1116),
    onSurface: Color(0xFFE3E8EE),
    onSurfaceVariant: Color(0xFFA9B4C1),
    surfaceContainerLowest: Color(0xFF0A0C10),
    surfaceContainerLow: Color(0xFF151A20),
    surfaceContainer: Color(0xFF171C23),
    surfaceContainerHigh: Color(0xFF1E252E),
    surfaceContainerHighest: Color(0xFF27303B),
    outline: Color(0xFF8793A2),
    outlineVariant: Color(0xFF2D3641),
    inverseSurface: Color(0xFFE3E8EE),
    onInverseSurface: Color(0xFF1A1F26),
    inversePrimary: _accentLight,
  );

  static ThemeData light() => _build(lightScheme, AppColors.light);
  static ThemeData dark() => _build(darkScheme, AppColors.dark);

  static ThemeData _build(ColorScheme scheme, AppColors colors) {
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
    );
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corner.control),
    );
    final text = base.textTheme;
    return base.copyWith(
      extensions: [colors],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: border.copyWith(side: BorderSide(color: scheme.outlineVariant)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Corner.control),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Corner.control),
          borderSide: BorderSide(color: scheme.outline),
        ),
        isDense: true,
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: border,
          minimumSize: const Size(64, 44),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: border,
          minimumSize: const Size(64, 44),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: border),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: border,
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(shape: WidgetStatePropertyAll(border)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: border,
        elevation: 1,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.sheet),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Corner.sheet),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        shape: border,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: border,
      ),
    );
  }

  /// Monospace style for topics, payloads and other things people compare
  /// character by character.
  static TextStyle mono(
    BuildContext context, {
    double? size,
    Color? color,
    FontWeight? weight,
  }) => TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: const ['Menlo', 'Roboto Mono', 'Courier'],
    fontSize: size ?? 13,
    color: color,
    fontWeight: weight,
    height: 1.35,
  );

  /// Syntax colours for JSON highlighting.
  static JsonColors jsonColors(BuildContext context) => context.colors.json;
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
