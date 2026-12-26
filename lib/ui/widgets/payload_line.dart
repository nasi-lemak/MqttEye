import 'package:flutter/material.dart';

import '../../core/payload_codec.dart';
import '../../l10n/l10n.dart';
import '../../models/mqtt_message.dart';
import '../theme.dart';

/// What a message says, for a list: `temperature 24.5  humidity 48`, with the
/// values standing out. Raw JSON is all brackets and quotes, and what one looks
/// for is often cut off.
class PayloadLine extends StatelessWidget {
  const PayloadLine(
    this.message, {
    super.key,
    this.maxLines = 1,
    this.size = 13,
    this.muted = false,
    this.align = TextAlign.start,
  });

  final MqttMessageRecord message;
  final int maxLines;
  final double size;

  /// Not live: saved from before.
  final bool muted;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = AppTheme.mono(
      context,
      size: size,
      color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
    );
    final name = value.copyWith(color: scheme.onSurfaceVariant);
    final m = message;
    if (m.decoded.isEmpty) {
      return Text(
        m.retain ? l10n.emptyDeletesTheRetainedMessage : l10n.emptyPlaceholder,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: name,
      );
    }
    final fields = PayloadCodec.fields(m.decoded);
    if (fields == null) {
      return Text(
        PayloadCodec.preview(m.decoded, m.payload, maxLength: 120 * maxLines),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: value,
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, (k, v)) in fields.indexed) ...[
            if (i > 0) const TextSpan(text: '   '),
            // A name and its value stay on one line.
            TextSpan(text: '$k\u00a0', style: name),
            TextSpan(text: v),
          ],
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
      semanticsLabel: [for (final (k, v) in fields) '$k $v'].join(', '),
      style: value,
    );
  }
}

/// A name and its value on one line. The name takes what it needs, but always
/// leaves room for the value.
class NameAndValue extends StatelessWidget {
  const NameAndValue({
    super.key,
    required this.name,
    required this.value,
    this.nameShare = 0.6,
  });

  /// The most the name may take of the width.
  final double nameShare;
  final Widget name;
  final Widget value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Row(
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: box.maxWidth * nameShare),
          child: name,
        ),
        const SizedBox(width: 10),
        Expanded(child: value),
      ],
    ),
  );
}
