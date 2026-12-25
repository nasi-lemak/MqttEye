import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/payload_codec.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/mqtt_transport.dart';
import '../theme.dart';
import 'common.dart';

/// Checks everything that can stand in the way of publishing, and asks the
/// user when it has to. Returns true when the caller may go ahead; pass
/// `confirmed: true` to the session then.
///
/// * Not connected or read-only: explains and refuses.
/// * Production connection: asks, showing what goes where. Single messages can
///   be let through for a few minutes; nothing else can.
/// * [danger] or [note] set: always asks, with that text. For deletes, and for
///   whatever sends many messages or commands a device.
/// * [automated]: always asks on a production connection.
Future<bool> mayPublish(
  BuildContext context,
  BrokerSession session, {
  required String action,
  String? topic,
  PublishRequest? request,
  String? danger,
  String? note,
  String? confirmLabel,
  bool automated = false,
}) async {
  if (session.isReplay) {
    showSnack(context, 'This is a recording, not a broker', error: true);
    return false;
  }
  if (session.profile.readOnly) {
    showSnack(context, '${PublishBlocked.readOnly}', error: true);
    return false;
  }
  if (!session.isConnected) {
    showSnack(context, 'Not connected. Nothing was sent.', error: true);
    return false;
  }
  final production = session.profile.production;
  final always = danger != null || note != null || production && automated;
  if (!always && !session.needsConfirmation) return true;

  var unlock = false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(action),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Target('Broker', session.profile.name, session: session),
              if (topic ?? request?.topic case final t?)
                _Target('Topic', t, mono: true),
              if (request != null && danger == null) ...[
                _Target(
                  'Payload',
                  request.payload.isEmpty
                      ? '(empty)'
                      : PayloadCodec.preview(
                          PayloadCodec.decode(request.payload),
                          request.payload,
                          maxLength: 300,
                        ),
                  mono: true,
                ),
                _Target(
                  'Sent with',
                  'QoS ${request.qos}, '
                      '${request.retain ? 'retained: the broker keeps it for new subscribers' : 'not retained'}',
                ),
              ],
              if (danger ?? note case final text?) ...[
                const SizedBox(height: 12),
                Text(text),
              ],
              if (automated) ...[
                const SizedBox(height: 12),
                const Text('Keeps publishing until you stop it.'),
              ],
              if (production && !always)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    "Don't ask for single messages for 5 minutes",
                  ),
                  value: unlock,
                  onChanged: (v) => setState(() => unlock = v!),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: production || danger != null
                  ? Theme.of(ctx).colorScheme.error
                  : null,
              foregroundColor: production || danger != null
                  ? Theme.of(ctx).colorScheme.onError
                  : null,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmLabel ?? (danger != null ? 'Delete' : 'Publish'),
            ),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return false;
  if (unlock) session.unlockProduction(const Duration(minutes: 5));
  return true;
}

class _Target extends StatelessWidget {
  const _Target(this.label, this.value, {this.session, this.mono = false});
  final String label;
  final String value;
  final BrokerSession? session;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: mono
                ? AppTheme.mono(context, size: 14)
                : theme.textTheme.titleSmall,
          ),
          if (session case final s?) ConnectionFlags(session: s),
        ],
      ),
    );
  }
}

/// "Production", "Read-only", "Demo" and "Unverified TLS" markers.
class ConnectionFlags extends StatelessWidget {
  const ConnectionFlags({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) => ProfileFlags(profile: session.profile);
}

/// How sure we are that a published message arrived, in words.
({String label, String detail, IconData icon}) describeDelivery(
  MqttMessageRecord m,
) {
  final d = m.delivery;
  final ms = d?.answeredAfter?.inMilliseconds;
  return switch (d?.state) {
    null => (
      label: 'Published',
      detail: 'No delivery information was recorded for this message.',
      icon: Icons.north_east,
    ),
    DeliveryState.sent => (
      label: 'Sent',
      detail:
          'Handed to the connection. MQTT never confirms QoS 0, so whether '
          'the broker got it is not known. Use QoS 1 to find out.',
      icon: Icons.check,
    ),
    DeliveryState.waiting => (
      label: 'Waiting for broker',
      detail: 'Sent with QoS ${m.qos}. The broker has not answered yet.',
      icon: Icons.schedule,
    ),
    DeliveryState.acknowledged => (
      label: 'Acknowledged by broker',
      detail:
          'The broker took the message${ms == null ? '' : ' after $ms ms'}. '
          '${d!.noSubscribers ? 'It reported that nobody is subscribed to this topic. ' : ''}'
          'This does not tell whether a device received or acted on it, and '
          'brokers may acknowledge messages they then drop.',
      icon: Icons.done_all,
    ),
    DeliveryState.rejected => (
      label: 'Refused by broker',
      detail: 'Reason given: ${d!.reason ?? 'none'}.',
      icon: Icons.block,
    ),
    DeliveryState.timedOut => (
      label: 'No answer from broker',
      detail:
          'No acknowledgement within '
          '${BrokerSession.ackTimeout.inSeconds} s. The message may still '
          'have arrived.',
      icon: Icons.timer_off_outlined,
    ),
    DeliveryState.unknown => (
      label: 'Outcome unknown',
      detail:
          'The connection ended before the broker answered. The message may '
          'or may not have arrived. Check the topic before sending it again.',
      icon: Icons.help_outline,
    ),
  };
}

Color deliveryColor(BuildContext context, MqttMessageRecord m) =>
    switch (m.delivery?.state) {
      DeliveryState.acknowledged => context.colors.success,
      DeliveryState.rejected => context.colors.danger,
      DeliveryState.timedOut || DeliveryState.unknown => context.colors.warning,
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };

/// One line with the delivery state of [message]; [detailed] adds what it
/// means.
class DeliveryStatus extends StatelessWidget {
  const DeliveryStatus({
    super.key,
    required this.message,
    this.detailed = false,
  });
  final MqttMessageRecord message;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = describeDelivery(message);
    final color = deliveryColor(context, message);
    return Semantics(
      liveRegion: detailed,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(d.icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detailed)
                  Text(
                    d.detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Says what became of [m], updating while the broker answers.
void showDeliverySnack(
  BuildContext context,
  BrokerSession session,
  MqttMessageRecord m,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: ListenableBuilder(
          listenable: session,
          builder: (context, _) =>
              Text('${describeDelivery(m).label}: ${m.topic}'),
        ),
      ),
    );
}

/// Shown while a production connection lets single messages through unasked.
class UnlockedBar extends StatefulWidget {
  const UnlockedBar({super.key, required this.session});
  final BrokerSession session;

  @override
  State<UnlockedBar> createState() => _UnlockedBarState();
}

class _UnlockedBarState extends State<UnlockedBar> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final until = widget.session.productionUnlockedUntil;
      if (until == null) {
        _tick?.cancel();
        _tick = null;
        return const SizedBox.shrink();
      }
      _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      final left = until.difference(DateTime.now()).inSeconds.clamp(0, 3600);
      return StatusStrip(
        icon: Icons.lock_open,
        color: context.colors.danger,
        text:
            'Publishing to production without asking, '
            '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')} left',
        action: TextButton(
          onPressed: widget.session.lockProduction,
          child: const Text('Ask again'),
        ),
      );
    },
  );
}

/// Shown on every workspace tab while something publishes by itself.
class AutomationBar extends StatelessWidget {
  const AutomationBar({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final running = session.automations;
        if (running.isEmpty) return const SizedBox.shrink();
        return StatusStrip(
          icon: Icons.autorenew,
          color: context.colors.outgoing,
          text: running.length == 1
              ? running.single.label
              : '${running.length} automations are publishing',
          action: TextButton(
            onPressed: session.stopAutomation,
            child: Text(running.length == 1 ? 'Stop' : 'Stop all'),
          ),
        );
      },
    );
  }
}

/// Disconnects, asking first when that would cut off something in progress.
Future<void> disconnectSafely(
  BuildContext context,
  BrokerSession session,
) async {
  final running = session.automations
      .where((a) => a.kind != AutomationKind.responders)
      .length;
  final waiting = session.waitingForAck;
  if (running > 0 || waiting > 0 || session.isRecording) {
    final ok = await confirm(
      context,
      title: 'Disconnect from ${session.profile.name}?',
      message: [
        if (running > 0) 'Automated publishing stops.',
        if (waiting > 0)
          '$waiting message(s) are still waiting for the broker; their '
              'outcome will be unknown.',
        if (session.isRecording)
          'The recording stays open but receives '
              'nothing until you reconnect.',
      ].join('\n'),
      confirmLabel: 'Disconnect',
    );
    if (!ok) return;
  }
  await session.disconnect();
}
