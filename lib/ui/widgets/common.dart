import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/sparkplug.dart';
import '../../core/topic_tree.dart';
import '../../models/connection_profile.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import 'publish_safety.dart';
import '../theme.dart';
import '../../l10n/l10n.dart';

Color stateColor(BuildContext context, SessionState s) {
  switch (s) {
    case SessionState.connected:
      return context.colors.success;
    case SessionState.connecting:
    case SessionState.reconnecting:
      return context.colors.warning;
    case SessionState.disconnected:
      return Theme.of(context).colorScheme.outline;
  }
}

String stateLabel(SessionState s) {
  switch (s) {
    case SessionState.connected:
      return l10n.connected;
    case SessionState.connecting:
      return l10n.connecting;
    case SessionState.reconnecting:
      return l10n.reconnecting;
    case SessionState.disconnected:
      return l10n.disconnected;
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
    final color = stateColor(context, widget.state);
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Compact label for a fact about a message, such as `QoS 1`.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.tooltip, this.icon});
  final String text;
  final Color? color;
  final String? tooltip;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    final w = Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color ?? scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: c),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ),
        ],
      ),
    );
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

/// Markers that change how careful one should be with a connection.
class ProfileFlags extends StatelessWidget {
  const ProfileFlags({
    super.key,
    required this.profile,
    this.production,
    this.readOnly,
  });
  final ConnectionProfile profile;

  /// What applies right now, when that differs from the saved settings.
  final bool? production, readOnly;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final tags = [
      if (production ?? p.production)
        Tag(
          l10n.production,
          color: context.colors.danger,
          tooltip: l10n.publishingAsksForConfirmation,
        ),
      if (readOnly ?? p.readOnly)
        Tag(
          l10n.readOnly,
          icon: Icons.lock_outline,
          tooltip: l10n.thisAppNeverPublishesOnThis,
        ),
      if (p.isDemo)
        Tag(l10n.demo, tooltip: l10n.simulatedOnThisDeviceNoNetwork),
      if (p.protocol.isSecure && p.allowUntrusted)
        Tag(
          l10n.certificateNotChecked,
          color: context.colors.warning,
          tooltip: l10n.anyoneOnTheNetworkCouldImpersonate,
        ),
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(spacing: 6, runSpacing: 4, children: tags),
    );
  }
}

/// A one-line notice across the top of a workspace, with an optional action.
class StatusStrip extends StatelessWidget {
  const StatusStrip({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
    this.action,
  });
  final IconData icon;
  final Color color;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 40),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            color.withValues(alpha: 0.10),
            theme.colorScheme.surface,
          ),
          border: Border(left: BorderSide(color: color, width: 3)),
        ),
        padding: const EdgeInsets.fromLTRB(13, 4, 8, 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// Title of a page that belongs to one broker, with the broker's name and
/// whether publishing there needs care.
class BrokerPageTitle extends StatelessWidget {
  const BrokerPageTitle(this.title, {super.key, required this.session});
  final String title;
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.35,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            Text(
              [
                if (session.production) l10n.production,
                if (session.readOnly) l10n.readOnly,
                session.profile.name,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: session.production
                    ? context.colors.danger
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: session.production ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QosTag extends StatelessWidget {
  const QosTag(this.qos, {super.key});
  final int qos;
  @override
  Widget build(BuildContext context) =>
      Tag('QoS $qos', tooltip: l10n.qualityOfService(qos));
}

class RetainTag extends StatelessWidget {
  const RetainTag({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: l10n.retained2,
    excludeSemantics: true,
    child: Tag('R', tooltip: l10n.deliveredAsARetainedMessageThe),
  );
}

/// A name and its value, for lists of facts.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: SelectableText(value, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

/// Search box used above lists.
class FilterField extends StatelessWidget {
  const FilterField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => TextField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 20),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: l10n.clear,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
      ),
      onChanged: onChanged,
    ),
  );
}

/// Adds [topic] to the dashboard or takes it off, saying so.
void togglePinWithUndo(
  BuildContext context,
  BrokerSession session,
  String topic,
) {
  session.togglePin(topic);
  showSnack(
    context,
    session.isPinned(topic) ? l10n.addedToDashboard : l10n.removedFromDashboard,
  );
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
            Icon(icon, size: 40, color: theme.colorScheme.outline),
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

Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  String? what,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(what ?? l10n.copied),
        duration: const Duration(milliseconds: 1200),
      ),
    );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  // The bar would appear behind a sheet, where nobody sees it.
  if (error && ModalRoute.of(context) is ModalBottomSheetRoute) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.error_outline, color: Theme.of(ctx).colorScheme.error),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.ok),
          ),
        ],
      ),
    );
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: error
              ? TextStyle(color: Theme.of(context).colorScheme.onError)
              : null,
        ),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
}

/// For editors: asks before Back throws away what was entered.
///
/// Every setState counts as an edit, because that is what an editor uses it
/// for; text fields report through [markEdited].
mixin UnsavedEdits<T extends StatefulWidget> on State<T> {
  bool _edited = false;

  @override
  void setState(VoidCallback fn) {
    _edited = true;
    super.setState(fn);
  }

  void markEdited() {
    if (!_edited) setState(() {});
  }

  Widget guardEdits(Widget child) => PopScope(
    canPop: !_edited,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final leave = await confirm(
        context,
        title: l10n.discardChanges,
        message: l10n.whatYouEnteredHereHasNot,
        confirmLabel: l10n.discard,
        destructive: true,
      );
      if (leave && mounted) Navigator.pop(context);
    },
    child: child,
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
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                )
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
  String? confirmLabel,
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
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(confirmLabel ?? l10n.save),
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
  if (!await mayPublish(
        context,
        session,
        action: l10n.requestRebirthFrom2(edge),
        topic: SparkplugTopic.ncmdTopic(group, edge),
        note: l10n.thisIsACommandToThe,
        confirmLabel: l10n.sendCommand,
      ) ||
      !context.mounted) {
    return;
  }
  try {
    final t = session.requestSparkplugRebirth(group, edge, confirmed: true);
    if (context.mounted) {
      showSnack(context, l10n.rebirthRequestSentToWatchFor(t));
    }
  } catch (e) {
    if (context.mounted) showSnack(context, '$e', error: true);
  }
}

/// Clears the retained message on [node] (or everything retained below it).
/// The topics leave the tree when the broker confirms.
Future<void> deleteRetainedWithConfirm(
  BuildContext context,
  BrokerSession session,
  TopicNode node, {
  bool subtree = false,
}) async {
  final n = subtree
      ? node.descendants().where((d) => d.knownRetained).length
      : 1;
  final ask =
      session.production || context.read<AppSettings>().confirmDestructive;
  if (!await mayPublish(
        context,
        session,
        action: n == 1
            ? l10n.deleteTheRetainedMessage
            : l10n.deleteRetainedMessages(n),
        topic: subtree ? '${node.path}/#' : node.path,
        danger: ask
            ? '${l10n.ifTheBrokerHasStoredA(n, subtree ? 'yes' : 'no')}'
                  '\n\n${l10n.deleteRetainedLocalToo}'
            : null,
      ) ||
      !context.mounted) {
    return;
  }
  try {
    if (subtree) {
      session.deleteRetainedSubtree(node, confirmed: true);
    } else {
      session.deleteRetained(node.path, confirmed: true);
    }
    showSnack(context, l10n.deleteRequestSentTheTopicDisappears(n));
  } catch (e) {
    showSnack(context, '$e', error: true);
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
    title: l10n.friendlyName2,
    initial: session.nameOf(topic) ?? '',
    label: l10n.name,
    hint: l10n.eGKitchenSensor,
    helper: l10n.shownInsteadOfInTheTree(topic),
  );
  if (name != null) session.setTopicName(topic, name);
}

/// A topic on one line. When it doesn't fit, the start is shortened: the last
/// levels tell topics apart.
class TopicText extends StatelessWidget {
  const TopicText(this.topic, {super.key, this.style, this.endOnly = false});
  final String topic;

  /// Leaves out the first levels (`…/pump/state`) rather than the middle.
  final bool endOnly;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    Widget text(String s) =>
        Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final cut = topic.lastIndexOf('/');
    if (cut <= 0) return text(topic);
    return LayoutBuilder(
      builder: (context, box) {
        bool fits(String s) {
          final painter = TextPainter(
            text: TextSpan(
              text: s,
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            maxLines: 1,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final ok = painter.width <= box.maxWidth;
          painter.dispose();
          return ok;
        }

        if (fits(topic)) return text(topic);
        if (endOnly) {
          var rest = topic;
          do {
            rest = rest.substring(rest.indexOf('/', 1) + 1);
          } while (rest.contains('/') && !fits('…/$rest'));
          return Semantics(
            label: topic,
            excludeSemantics: true,
            child: text('…/$rest'),
          );
        }
        return Semantics(
          label: topic,
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: text(topic.substring(0, cut))),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.75),
                child: text(topic.substring(cut)),
              ),
            ],
          ),
        );
      },
    );
  }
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
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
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
      canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.12));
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
