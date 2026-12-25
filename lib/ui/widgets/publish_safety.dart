import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/payload_codec.dart';
import '../../core/redactor.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/mqtt_transport.dart';
import '../theme.dart';
import 'common.dart';
import '../../l10n/l10n.dart';

/// Checks everything that can stand in the way of publishing, and asks the
/// user when it has to. Returns true when the caller may go ahead; pass
/// `confirmed: true` to the session then.
///
/// * Not connected or read-only: explains and refuses.
/// * Production connection: asks, showing what goes where. Single messages can
///   be let through for a few minutes; retained ones, which stay on the broker,
///   and everything else can't.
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
    showSnack(context, l10n.thisIsARecordingNotA, error: true);
    return false;
  }
  if (session.readOnly) {
    showSnack(context, '${PublishBlocked.readOnly}', error: true);
    return false;
  }
  if (!session.isConnected) {
    showSnack(context, l10n.notConnectedNothingWasSent, error: true);
    return false;
  }
  final mark = Redactor.placeholder(Sensitive.secrets);
  final incomplete =
      request != null &&
      (request.topic.contains(mark) ||
          utf8.decode(request.payload, allowMalformed: true).contains(mark));
  if (incomplete) {
    // From a connection someone shared: a device would take it literally.
    action = l10n.sendPlaceholderTitle;
    confirmLabel = l10n.publishAnyway;
    note = l10n.sendPlaceholderDetail(mark);
  }
  final production = session.production;
  final always =
      danger != null ||
      note != null ||
      production && (automated || (request?.retain ?? false));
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
              _Target(l10n.broker, session.profile.name, session: session),
              if (topic ?? request?.topic case final t?)
                _Target(l10n.topic, t, mono: true),
              if (request != null && danger == null) ...[
                _Target(
                  l10n.payload,
                  request.payload.isEmpty
                      ? l10n.emptyPlaceholder
                      : PayloadCodec.preview(
                          PayloadCodec.decode(request.payload),
                          request.payload,
                          maxLength: 300,
                        ),
                  mono: true,
                ),
                _Target(
                  l10n.sentWith,
                  l10n.qosRetainedTheBrokerKeepsIt(
                    request.qos,
                    request.retain ? 'yes' : 'no',
                  ),
                ),
              ],
              if (danger ?? note case final text?) ...[
                const SizedBox(height: 12),
                Text(text),
              ],
              if (automated) ...[
                const SizedBox(height: 12),
                Text(l10n.keepsPublishingUntilYouStopIt),
              ],
              if (production && !always)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.dontAskForSingleMessagesFor),
                  value: unlock,
                  onChanged: (v) => setState(() => unlock = v!),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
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
              confirmLabel ?? (danger != null ? l10n.delete : l10n.publish),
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
  Widget build(BuildContext context) => ProfileFlags(
    profile: session.profile,
    production: session.production,
    readOnly: session.readOnly,
  );
}

/// How sure we are that a published message arrived, in words.
({String label, String detail, IconData icon}) describeDelivery(
  MqttMessageRecord m,
) {
  final d = m.delivery;
  final ms = d?.answeredAfter?.inMilliseconds;
  return switch (d?.state) {
    null => (
      label: l10n.published,
      detail: l10n.noDeliveryInformationWasRecordedFor,
      icon: Icons.north_east,
    ),
    DeliveryState.sent => (
      label: l10n.sent3,
      detail: l10n.handedToTheConnectionMqttNever,
      icon: Icons.check,
    ),
    DeliveryState.waiting => (
      label: l10n.waitingForBroker,
      detail: l10n.sentWithQosTheBrokerHas(m.qos),
      icon: Icons.schedule,
    ),
    DeliveryState.acknowledged => (
      label: l10n.acknowledgedByBroker,
      detail: l10n.theBrokerTookTheSelectAfter(
        ms == null ? 'none' : '$ms',
        d!.noSubscribers ? 'yes' : 'no',
      ),
      icon: Icons.done_all,
    ),
    DeliveryState.rejected => (
      label: l10n.refusedByBroker,
      detail: l10n.reasonGiven(d!.reason ?? '-'),
      icon: Icons.block,
    ),
    DeliveryState.timedOut => (
      label: l10n.noAnswerFromBroker,
      detail: l10n.noAcknowledgementWithinSTheMessage(
        BrokerSession.ackTimeout.inSeconds,
      ),
      icon: Icons.timer_off_outlined,
    ),
    DeliveryState.unknown => (
      label: l10n.outcomeUnknown,
      detail: l10n.theConnectionEndedBeforeTheBroker,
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
        text: l10n.publishingToProductionWithoutAskingLeft(
          '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
        ),
        action: TextButton(
          onPressed: widget.session.lockProduction,
          child: Text(l10n.askAgain),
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
              : l10n.automationsArePublishing(running.length),
          action: TextButton(
            onPressed: session.stopAutomation,
            child: Text(running.length == 1 ? l10n.stop : l10n.stopAll),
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
      title: l10n.disconnectFrom(session.profile.name),
      message: [
        if (running > 0) l10n.automatedPublishingStops,
        if (waiting > 0) l10n.messageIsStillWaitingForThe(waiting),
        if (session.isRecording) l10n.theRecordingStaysOpenButReceives,
      ].join('\n'),
      confirmLabel: l10n.disconnect,
    );
    if (!ok) return;
  }
  await session.disconnect();
}
