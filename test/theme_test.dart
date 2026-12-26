import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/ui/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  for (final (name, theme, c) in [
    ('light', AppTheme.light(), AppColors.light),
    ('dark', AppTheme.dark(), AppColors.dark),
  ]) {
    test('$name colours are readable (WCAG AA)', () {
      final s = theme.colorScheme;
      final text = {
        'onSurface': s.onSurface,
        'onSurfaceVariant': s.onSurfaceVariant,
        'outline': s.outline,
        'primary': s.primary,
        'error': s.error,
        'success': c.success,
        'warning': c.warning,
        'danger': c.danger,
        'outgoing': c.outgoing,
        'json key': c.json.key,
        'json string': c.json.string,
        'json number': c.json.number,
        'json literal': c.json.literal,
        'json punctuation': c.json.punctuation,
      };
      final pages = {
        'surface': s.surface,
        'card': s.surfaceContainerLow,
        'container': s.surfaceContainer,
      };
      text.forEach((t, tc) {
        pages.forEach((p, pc) {
          expect(
            contrast(tc, pc),
            greaterThanOrEqualTo(4.5),
            reason: '$name: $t on $p',
          );
        });
      });
      for (final (a, b, n) in [
        (s.onPrimary, s.primary, 'primary button'),
        (s.onError, s.error, 'error button'),
        (s.onPrimaryContainer, s.primaryContainer, 'primary container'),
        (s.onSecondaryContainer, s.secondaryContainer, 'selected tab'),
        (s.onErrorContainer, s.errorContainer, 'error container'),
        (s.onInverseSurface, s.inverseSurface, 'snackbar'),
        (s.inversePrimary, s.inverseSurface, 'snackbar action'),
      ]) {
        expect(contrast(a, b), greaterThanOrEqualTo(4.5), reason: '$name: $n');
      }
    });
  }

  test('fields stand out from pages, dialogs and sheets', () {
    for (final t in [AppTheme.light(), AppTheme.dark()]) {
      final field = t.inputDecorationTheme.fillColor;
      for (final behind in [
        t.scaffoldBackgroundColor,
        t.dialogTheme.backgroundColor!,
        t.bottomSheetTheme.backgroundColor!,
        t.colorScheme.surfaceContainerLow,
      ]) {
        final a = field!.computeLuminance() + 0.05;
        final b = behind.computeLuminance() + 0.05;
        expect(a > b ? a / b : b / a, greaterThan(1.18));
      }
    }
  });
}
