import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/sparkplug.dart';
import '../../services/broker_session.dart';
import '../theme.dart';

Color stateColor(SessionState s) {
  switch (s) {
    case SessionState.connected:
      return AppTheme.success;
    case SessionState.connecting:
    case SessionState.reconnecting:
      return AppTheme.warning;
    case SessionState.disconnected:
      return Colors.grey;
  }
}

String stateLabel(SessionState s) {
  switch (s) {
    case SessionState.connected:
      return 'Connected';
    case SessionState.connecting:
      return 'Connecting…';
    case SessionState.reconnecting:
      return 'Reconnecting…';
    case SessionState.disconnected:
      return 'Disconnected';
  }
}

/// Small colored dot that pulses while connecting.
class StatusDot extends StatefulWidget {
  const StatusDot({super.key, required this.state, this.size = 10});
  final SessionState state;
  final double size;

  @override
  State<StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<StatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(StatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final busy =
        widget.state == SessionState.connecting ||
        widget.state == SessionState.reconnecting;
    if (busy && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!busy && _c.isAnimating) {
      _c.stop();
      _c.value = 1;
    } else if (!busy) {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = stateColor(widget.state);
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: widget.state == SessionState.connected
              ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)]
              : null,
        ),
      ),
    );
  }
}

/// Compact rounded label such as `QoS 1` or `R`.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.tooltip, this.icon});
  final String text;
  final Color? color;
  final String? tooltip;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    final w = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: c),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: c,
            ),
          ),
        ],
      ),
    );
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

class QosTag extends StatelessWidget {
  const QosTag(this.qos, {super.key});
  final int qos;
  @override
  Widget build(BuildContext context) =>
      Tag('QoS $qos', tooltip: 'Quality of service $qos');
}

class RetainTag extends StatelessWidget {
  const RetainTag({super.key});
  @override
  Widget build(BuildContext context) =>
      const Tag('R', color: AppTheme.warning, tooltip: 'Retained message');
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Deterministic color for a topic (used as an accent in the stream).
Color topicColor(String topic, Brightness b) {
  final root = topic.split('/').first;
  var h = 0;
  for (final c in root.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  final hue = (h % 360).toDouble();
  return HSLColor.fromAHSL(
    1,
    hue,
    0.65,
    b == Brightness.dark ? 0.65 : 0.42,
  ).toColor();
}

Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  String what = 'Copied',
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(what),
        duration: const Duration(milliseconds: 1200),
      ),
    );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppTheme.danger : null,
      ),
    );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'OK',
  bool destructive = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppTheme.danger)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Disposes [controllers] when this leaves the tree, e.g. once a dialog
/// built with it has fully closed (not while its exit animation runs).
class DisposeWith extends StatefulWidget {
  const DisposeWith({
    super.key,
    required this.controllers,
    required this.child,
  });
  final List<ChangeNotifier> controllers;
  final Widget child;

  @override
  State<DisposeWith> createState() => _DisposeWithState();
}

class _DisposeWithState extends State<DisposeWith> {
  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Asks for a single line of text. Returns null when cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? label,
  String? hint,
  String? helper,
  String confirmLabel = 'Save',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => DisposeWith(
      controllers: [controller],
      child: AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            helperText: helper,
            helperMaxLines: 3,
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
}

/// Confirms and sends a Sparkplug rebirth request to the edge node that
/// [topic] belongs to.
Future<void> requestRebirth(
  BuildContext context,
  BrokerSession session,
  String topic,
) async {
  final node = SparkplugTopic.edgeNodeOf(topic);
  if (node == null) return;
  final (group, edge) = node;
  if (!session.isConnected) {
    showSnack(context, 'Not connected', error: true);
    return;
  }
  if (!await confirm(
    context,
    title: 'Request rebirth from $edge?',
    message:
        'Publishes "Node Control/Rebirth = true" to '
        '${SparkplugTopic.ncmdTopic(group, edge)}. The edge node then '
        'resends its birth certificates with all metric names and values.',
    confirmLabel: 'Send',
  )) {
    return;
  }
  try {
    final t = session.requestSparkplugRebirth(group, edge);
    if (context.mounted) showSnack(context, 'Rebirth requested on $t');
  } catch (e) {
    if (context.mounted) showSnack(context, 'Failed: $e', error: true);
  }
}

/// Lets the user give [topic] (a topic or branch) a friendly name.
Future<void> renameTopic(
  BuildContext context,
  BrokerSession session,
  String topic,
) async {
  final name = await promptText(
    context,
    title: 'Friendly name',
    initial: session.nameOf(topic) ?? '',
    label: 'Name',
    hint: 'e.g. Kitchen sensor',
    helper:
        'Shown instead of "$topic" in the tree, stream, charts and alerts. '
        'Leave empty to remove.',
  );
  if (name != null) session.setTopicName(topic, name);
}

/// Section header used in forms and detail screens.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.padding});
  final String title;
  final Widget? trailing;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A tiny line chart drawn with a custom painter (cheap enough for lists).
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.color,
    this.height = 28,
    this.fill = true,
  });
  final List<double> values;
  final Color? color;
  final double height;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _SparkPainter(
          values,
          color ?? Theme.of(context).colorScheme.primary,
          fill,
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.fill);
  final List<double> values;
  final Color color;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    var lo = values.first, hi = values.first;
    for (final v in values) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    final range = hi - lo == 0 ? 1 : hi - lo;
    final dx = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * dx;
      final y =
          size.height - ((values[i] - lo) / range) * (size.height - 2) - 1;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    if (fill) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.color != color;
}

/// Like [ListenableBuilder], but stops rebuilding while hidden (when an
/// ancestor [TickerMode] is disabled, e.g. an inactive tab) and catches up
/// as soon as it becomes visible again.
class LiveBuilder extends StatefulWidget {
  const LiveBuilder({
    super.key,
    required this.listenable,
    required this.builder,
  });

  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  State<LiveBuilder> createState() => _LiveBuilderState();
}

class _LiveBuilderState extends State<LiveBuilder> {
  bool _active = false;
  bool _dirty = true;
  Widget? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Theme, media query etc. read by the builder changed: rebuild.
    _dirty = true;
    final active = TickerMode.valuesOf(context).enabled;
    if (active == _active) return;
    _active = active;
    if (active) {
      widget.listenable.addListener(_changed);
      _dirty = true;
    } else {
      widget.listenable.removeListener(_changed);
    }
  }

  @override
  void didUpdateWidget(LiveBuilder old) {
    super.didUpdateWidget(old);
    _dirty = true;
    if (old.listenable != widget.listenable && _active) {
      old.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
  }

  void _changed() => setState(() => _dirty = true);

  @override
  void dispose() {
    if (_active) widget.listenable.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_dirty || _last == null) {
      _last = widget.builder(context);
      _dirty = false;
    }
    return _last!;
  }
}

/// Width from which layouts switch to tablet mode (side-by-side panes).
const kWideLayout = 840.0;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideLayout;

/// Centers [child] with a maximum width (forms and lists on tablets).
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.width = 760});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Placeholder for an empty detail pane.
class DetailPlaceholder extends StatelessWidget {
  const DetailPlaceholder({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => EmptyState(icon: icon, title: text);
}

/// A [ListView] whose content is centred with a maximum width, so forms and
/// lists stay readable on tablets.
class CenteredList extends StatelessWidget {
  const CenteredList({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.maxWidth = 760,
    this.lazy = true,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double maxWidth;

  /// False for forms: every child stays built, so fields scrolled out of
  /// view keep what the user typed.
  final bool lazy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.maxWidth > maxWidth
          ? (box.maxWidth - maxWidth) / 2
          : 0.0;
      final pad =
          padding.add(EdgeInsets.symmetric(horizontal: side)) as EdgeInsets;
      if (!lazy) {
        return SingleChildScrollView(
          padding: pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        );
      }
      return ListView(padding: pad, children: children);
    },
  );
}
