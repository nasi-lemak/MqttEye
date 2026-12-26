import 'package:flutter/material.dart';

import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../../l10n/l10n.dart';

/// Bottom sheet to add or edit a topic filter subscription.
Future<SubscriptionSpec?> showSubscriptionEditor(
  BuildContext context, {
  SubscriptionSpec? initial,
  required bool isV5,
}) {
  return showModalBottomSheet<SubscriptionSpec>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SubscriptionEditor(initial: initial, isV5: isV5),
  );
}

class _SubscriptionEditor extends StatefulWidget {
  const _SubscriptionEditor({this.initial, required this.isV5});
  final SubscriptionSpec? initial;
  final bool isV5;

  @override
  State<_SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends State<_SubscriptionEditor> {
  late final SubscriptionSpec s =
      widget.initial?.copy() ?? SubscriptionSpec(filter: '');
  late final _controller = TextEditingController(text: s.filter);
  String? _error;

  static const _suggestions = [
    '#',
    r'$SYS/#',
    '+/+',
    'home/#',
    'devices/+/status',
  ];

  void _submit() {
    final f = _controller.text.trim();
    final err = TopicMatcher.validateFilter(f);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    s.filter = f;
    Navigator.pop(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.initial == null
                  ? l10n.addSubscription
                  : l10n.editSubscription,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: widget.initial == null,
              autocorrect: false,
              style: AppTheme.mono(context, size: 15),
              decoration: InputDecoration(
                labelText: l10n.topicFilter,
                hintText: 'sensors/+/temperature',
                errorText: _error,
                helperText: l10n.matchesOneLevelMatchesAllRemaining,
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final sug in _suggestions)
                  ActionChip(
                    label: Text(sug, style: AppTheme.mono(context, size: 12)),
                    onPressed: () => setState(() {
                      _controller.text = sug;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l10n.maxQos),
                const Spacer(),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('0')),
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                  ],
                  selected: {s.qos},
                  onSelectionChanged: (v) => setState(() => s.qos = v.first),
                  showSelectedIcon: false,
                ),
              ],
            ),
            if (widget.isV5) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.noLocal),
                subtitle: Text(l10n.dontReceiveMessagesYouPublish),
                value: s.noLocal,
                onChanged: (v) => setState(() => s.noLocal = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.retainAsPublished),
                subtitle: Text(l10n.keepTheOriginalRetainFlag),
                value: s.retainAsPublished,
                onChanged: (v) => setState(() => s.retainAsPublished = v),
              ),
              DropdownButtonFormField<RetainHandling>(
                style: Theme.of(context).textTheme.bodyLarge,
                initialValue: s.retainHandling,
                decoration: InputDecoration(labelText: l10n.retainHandling),
                items: [
                  for (final r in RetainHandling.values)
                    DropdownMenuItem(value: r, child: Text(r.label)),
                ],
                onChanged: (v) => setState(() => s.retainHandling = v!),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submit,
              child: Text(widget.initial == null ? l10n.subscribe : l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lists a live session's subscriptions with their broker status.
class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final subs = session.profile.subscriptions;
        final isV5 = session.version == MqttVersion.v5;
        return Scaffold(
          appBar: AppBar(
            title: BrokerPageTitle(l10n.subscriptions, session: session),
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(l10n.subscribe),
            onPressed: () async {
              final spec = await showSubscriptionEditor(context, isV5: isV5);
              if (spec != null) session.addSubscription(spec);
            },
          ),
          body: subs.isEmpty
              ? EmptyState(
                  icon: Icons.filter_alt_outlined,
                  title: l10n.noSubscriptions,
                  message: l10n.subscribeToATopicFilterSuch,
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: subs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final s = subs[i];
                    final status = session.subscriptionStatus(s.filter);
                    final matched = session.tree.allTopics
                        .where((n) => TopicMatcher.matches(s.filter, n.path))
                        .length;
                    return ListTile(
                      leading: Semantics(
                        label: l10n.receive(s.filter),
                        child: Switch(
                          value: s.enabled,
                          onChanged: (v) =>
                              session.setSubscriptionEnabled(s.filter, v),
                        ),
                      ),
                      title: Text(
                        s.filter,
                        style: AppTheme.mono(context, size: 14),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _StatusTag(status, connected: session.isConnected),
                            QosTag(s.qos),
                            Tag(l10n.topicTopics2(matched)),
                            if (isV5 && s.noLocal) Tag(l10n.noLocal),
                          ],
                        ),
                      ),
                      onTap: () async {
                        final spec = await showSubscriptionEditor(
                          context,
                          initial: s,
                          isV5: isV5,
                        );
                        if (spec == null) return;
                        if (spec.filter != s.filter) {
                          session.removeSubscription(s.filter);
                        }
                        session.addSubscription(spec);
                      },
                      trailing: IconButton(
                        tooltip: l10n.unsubscribe,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          session.removeSubscription(s.filter);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                persist: false,
                                content: Text(l10n.unsubscribedFrom2(s.filter)),
                                action: SnackBarAction(
                                  label: l10n.undo,
                                  onPressed: () => session.addSubscription(s),
                                ),
                              ),
                            );
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag(this.status, {required this.connected});
  final SubscriptionStatus status;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case SubscriptionStatus.active:
        return Tag(l10n.receiving, color: context.colors.success);
      case SubscriptionStatus.pending:
        return connected
            ? Tag(l10n.waitingForBroker, color: context.colors.warning)
            : Tag(l10n.notConnected);
      case SubscriptionStatus.failed:
        return Tag(l10n.refusedByBroker, color: context.colors.danger);
      case SubscriptionStatus.inactive:
        return Tag(l10n.off);
    }
  }
}
