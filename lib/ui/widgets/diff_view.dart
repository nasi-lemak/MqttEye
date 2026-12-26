import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../core/payload_codec.dart';
import '../../core/text_diff.dart';
import '../../models/mqtt_message.dart';
import '../theme.dart';
import '../../l10n/l10n.dart';

/// Line diff between two payloads (JSON is pretty printed first so that
/// changed fields line up).
class DiffView extends StatelessWidget {
  const DiffView({super.key, required this.before, required this.after});
  final MqttMessageRecord before;
  final MqttMessageRecord after;

  static String _text(MqttMessageRecord m) =>
      PayloadCodec.render(m.payload, PayloadFormat.auto, decoded: m.decoded);

  @override
  Widget build(BuildContext context) {
    final lines = TextDiff.lines(_text(before), _text(after));
    final added = lines.where((l) => l.op == DiffOp.added).length;
    final removed = lines.where((l) => l.op == DiffOp.removed).length;
    final theme = Theme.of(context);
    final mono = AppTheme.mono(context, size: 12.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            added == 0 && removed == 0
                ? listEquals(before.payload, after.payload)
                      ? l10n.payloadsAreIdentical
                      : l10n.sameValuesOtherFormat
                : l10n.lines(added, removed),
            style: theme.textTheme.labelMedium,
          ),
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final l in lines)
                Container(
                  color: switch (l.op) {
                    DiffOp.added => context.colors.success.withValues(
                      alpha: 0.16,
                    ),
                    DiffOp.removed => context.colors.danger.withValues(
                      alpha: 0.16,
                    ),
                    DiffOp.same => null,
                  },
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: switch (l.op) {
                            DiffOp.added => '+ ',
                            DiffOp.removed => '− ',
                            DiffOp.same => '  ',
                          },
                          style: TextStyle(
                            color: switch (l.op) {
                              DiffOp.added => context.colors.success,
                              DiffOp.removed => context.colors.danger,
                              DiffOp.same => theme.colorScheme.outline,
                            },
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: l.text),
                      ],
                    ),
                    style: mono.copyWith(
                      color: l.op == DiffOp.same
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
