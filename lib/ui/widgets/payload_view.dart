import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/epoch.dart';
import '../../core/image_sniffer.dart';
import '../../core/payload_codec.dart';
import '../../models/mqtt_message.dart';
import '../../services/app_settings.dart';
import '../theme.dart';
import 'common.dart';

/// Produces syntax highlighted spans for (pretty printed) JSON text.
class JsonHighlighter {
  JsonHighlighter._();

  static final _token = RegExp(
    r'("(?:\\.|[^"\\])*")(\s*:)?|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|\b(true|false|null)\b|([{}\[\],:])',
  );

  /// With [dates], numbers that look like Unix timestamps get a
  /// `// 2026-09-25 11:40:00` note after them.
  static TextSpan highlight(
    String text,
    JsonColors c,
    TextStyle base, {
    bool dates = false,
  }) {
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _token.allMatches(text)) {
      if (m.start < last) continue; // already consumed (comma after a note)
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      if (m.group(1) != null) {
        final isKey = m.group(2) != null;
        spans.add(
          TextSpan(
            text: m.group(1),
            style: TextStyle(
              color: isKey ? c.key : c.string,
              fontWeight: isKey ? FontWeight.w600 : null,
            ),
          ),
        );
        if (isKey) {
          spans.add(
            TextSpan(
              text: m.group(2),
              style: TextStyle(color: c.punctuation),
            ),
          );
        }
      } else if (m.group(3) != null) {
        spans.add(
          TextSpan(
            text: m.group(3),
            style: TextStyle(color: c.number),
          ),
        );
        final date = dates ? Epoch.tryParse(num.parse(m.group(3)!)) : null;
        if (date != null) {
          // Keep a trailing comma before the note.
          final comma = text.startsWith(',', m.end);
          if (comma) {
            spans.add(
              TextSpan(
                text: ',',
                style: TextStyle(color: c.punctuation),
              ),
            );
          }
          spans.add(
            TextSpan(
              text: '  // ${Epoch.format(date)}',
              style: TextStyle(
                color: c.punctuation,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
          last = m.end + (comma ? 1 : 0);
          continue;
        }
      } else if (m.group(4) != null) {
        spans.add(
          TextSpan(
            text: m.group(4),
            style: TextStyle(color: c.literal, fontWeight: FontWeight.w600),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: m.group(5),
            style: TextStyle(color: c.punctuation),
          ),
        );
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: base, children: spans);
  }
}

/// Shows a payload with a format switcher (Auto / Text / JSON / Hex / Base64).
class PayloadView extends StatefulWidget {
  const PayloadView({
    super.key,
    required this.message,
    this.maxHeight,
    this.showToolbar = true,
  });

  final MqttMessageRecord message;
  final double? maxHeight;
  final bool showToolbar;

  @override
  State<PayloadView> createState() => _PayloadViewState();
}

class _PayloadViewState extends State<PayloadView> {
  PayloadFormat? _format;
  bool _wrap = true;

  /// Rendering huge payloads as rich text is slow; cap what we show.
  static const _renderLimit = 200 * 1024;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final format =
        _format ??
        context.select<AppSettings, PayloadFormat>((s) => s.defaultFormat);
    final msg = widget.message;
    final d = msg.decoded;
    var text = PayloadCodec.render(msg.payload, format, decoded: d);
    final truncated = text.length > _renderLimit;
    if (truncated) text = text.substring(0, _renderLimit);

    final base = AppTheme.mono(context, color: theme.colorScheme.onSurface);
    final dates = context.select<AppSettings, bool>((s) => s.showDates);
    final plainDate = dates && !d.isJson && d.text != null
        ? Epoch.tryParseText(d.text!)
        : null;
    final highlightJson =
        (d.isJson &&
            (format == PayloadFormat.auto || format == PayloadFormat.json)) ||
        ((format == PayloadFormat.protobuf ||
                format == PayloadFormat.cbor ||
                format == PayloadFormat.msgpack) &&
            (text.startsWith('{') || text.startsWith('[')));
    final image = format == PayloadFormat.auto
        ? ImageSniffer.detect(msg.payload)
        : null;
    final Widget content = image != null
        ? ImagePayload(image: image)
        : d.isEmpty
        ? Text(
            '(empty payload)',
            style: base.copyWith(
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        : SelectableText.rich(
            highlightJson
                ? JsonHighlighter.highlight(
                    text,
                    AppTheme.jsonColors(context),
                    base,
                    dates: dates,
                  )
                : TextSpan(text: text, style: base),
          );

    final body = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF12151A)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      constraints: widget.maxHeight == null
          ? null
          : BoxConstraints(maxHeight: widget.maxHeight!),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: _wrap
            ? content
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: content,
              ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showToolbar)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in PayloadFormat.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(f.label),
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              selected: f == format,
                              onSelected: (_) => setState(() => _format = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _wrap ? 'Disable line wrap' : 'Wrap lines',
                  icon: Icon(_wrap ? Icons.wrap_text : Icons.notes),
                  onPressed: () => setState(() => _wrap = !_wrap),
                ),
                IconButton(
                  tooltip: 'Copy payload',
                  icon: const Icon(Icons.copy_all_outlined),
                  onPressed: () => copyToClipboard(
                    context,
                    format == PayloadFormat.auto && !d.isBinary
                        ? (d.text ?? '')
                        : text,
                    what: 'Payload copied',
                  ),
                ),
              ],
            ),
          ),
        body,
        if (plainDate != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'As a timestamp: ${Epoch.format(plainDate)} '
                    '(${Epoch.relative(plainDate, DateTime.now())})',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        if (truncated)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Showing first ${PayloadCodec.formatBytes(_renderLimit)} of output',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

/// Key/value metadata rows for a message (QoS, retain, size, MQTT 5 props).
class MessageMetaTable extends StatelessWidget {
  const MessageMetaTable({super.key, required this.message});
  final MqttMessageRecord message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final rows = <(String, String)>[
      ('Direction', m.outgoing ? 'Published by you' : 'Received'),
      ('QoS', '${m.qos}'),
      ('Retained', m.retain ? 'Yes' : 'No'),
      if (m.duplicate) ('Duplicate', 'Yes'),
      ('Size', PayloadCodec.formatBytes(m.size)),
      ('Type', m.decoded.decoder ?? m.decoded.kind.name.toUpperCase()),
      if (m.contentType != null) ('Content type', m.contentType!),
      if (m.responseTopic != null) ('Response topic', m.responseTopic!),
      if (m.correlationData != null)
        ('Correlation data', PayloadCodec.toHex(m.correlationData!)),
      if (m.messageExpiryInterval != null)
        ('Message expiry', '${m.messageExpiryInterval}s'),
      if (m.payloadFormatUtf8 != null) ('Payload format', 'UTF-8'),
      for (final e in m.userProperties.entries) ('⟨${e.key}⟩', e.value),
    ];
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 128,
                  child: Text(
                    r.$1,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: SelectableText(
                    r.$2,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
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

/// Shows an image payload; tap for a zoomable full-screen view.
class ImagePayload extends StatelessWidget {
  const ImagePayload({super.key, required this.image, this.maxHeight = 360});
  final PayloadImage image;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picture = Image.memory(
      image.bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Text(
        'Could not decode this ${image.format} image',
        style: theme.textTheme.bodySmall,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                body: InteractiveViewer(
                  maxScale: 8,
                  child: Center(
                    child: Image.memory(image.bytes, gaplessPlayback: true),
                  ),
                ),
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: picture,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${image.format} image · ${PayloadCodec.formatBytes(image.bytes.length)}'
          '${image.base64 ? ' · sent as base64' : ''} · tap to zoom',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
