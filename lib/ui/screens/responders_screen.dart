import 'package:flutter/material.dart';

import '../../core/topic_matcher.dart';
import '../../models/alert_rule.dart';
import '../../models/responder_rule.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import '../widgets/topic_field.dart';
import '../../l10n/l10n.dart';

/// Auto-responders for one connection.
class RespondersScreen extends StatelessWidget {
  const RespondersScreen({super.key, required this.session});
  final BrokerSession session;

  Future<void> _edit(BuildContext context, [ResponderRule? rule]) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ResponderEditorScreen(session: session, initial: rule),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: BrokerPageTitle(l10n.autoResponders, session: session),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.newResponder),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final rules = session.responders;
          if (rules.isEmpty) {
            return EmptyState(
              icon: Icons.quickreply_outlined,
              title: l10n.noAutoResponders,
              message: l10n.letTheAppPlayADevice,
            );
          }
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              SwitchListTile(
                title: Text(l10n.sendReplies),
                subtitle: Text(
                  session.readOnly
                      ? l10n.thisConnectionIsReadOnly
                      : l10n.onlyWhileThisConnectionIsOpen(
                          session.production ? 'yes' : 'no',
                        ),
                ),
                value: !session.respondersPaused && !session.readOnly,
                onChanged: session.readOnly
                    ? null
                    : (v) async {
                        if (v &&
                            session.production &&
                            !await mayPublish(
                              context,
                              session,
                              action: l10n.sendAutomaticReplies,
                              automated: true,
                              confirmLabel: l10n.allow,
                            )) {
                          return;
                        }
                        session.respondersPaused = !v;
                      },
              ),
              const Divider(),
              for (final r in rules)
                SwitchListTile(
                  value: r.enabled,
                  onChanged: (v) => session.setResponderEnabled(r.id, v),
                  title: Text(r.displayName),
                  subtitle: Text(
                    l10n.repliesOnSent(
                      r.when.describe(),
                      r.replyTopic.isEmpty
                          ? l10n.theMqtt5ResponseTopic
                          : r.replyTopic,
                      session.responderCounts[r.id] ?? 0,
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  isThreeLine: true,
                  secondary: IconButton(
                    tooltip: l10n.edit,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(context, r),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ResponderEditorScreen extends StatefulWidget {
  const ResponderEditorScreen({super.key, required this.session, this.initial});
  final BrokerSession session;
  final ResponderRule? initial;

  @override
  State<ResponderEditorScreen> createState() => _ResponderEditorScreenState();
}

class _ResponderEditorScreenState extends State<ResponderEditorScreen>
    with UnsavedEdits {
  late final ResponderRule _r = widget.initial?.copy() ?? ResponderRule();
  final _form = GlobalKey<FormState>();
  late final _filter = TextEditingController(text: _r.when.topicFilter);

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    _r.when.topicFilter = _filter.text.trim();
    widget.session.saveResponder(_r);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = _r.when;
    return guardEdits(
      Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initial == null ? l10n.newResponder : l10n.editResponder,
          ),
          actions: [
            if (widget.initial != null)
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  widget.session.removeResponder(_r.id);
                  Navigator.pop(context);
                },
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(onPressed: _save, child: Text(l10n.save)),
            ),
          ],
        ),
        body: Form(
          key: _form,
          onChanged: markEdited,
          child: CenteredList(
            lazy: false,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              TextFormField(
                initialValue: _r.name,
                decoration: InputDecoration(
                  labelText: l10n.nameOptional,
                  hintText: l10n.eGFakeThermostat,
                ),
                onSaved: (v) => _r.name = v!.trim(),
              ),
              SectionHeader(
                l10n.whenLabel,
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 4),
              ),
              TopicField(
                controller: _filter,
                topics: () => widget.session.tree.allTopicNames,
                label: l10n.topicFilter,
                hint: 'devices/+/get',
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return l10n.requiredLabel;
                  return TopicMatcher.validateFilter(s);
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: w.field,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.jsonFieldOptional,
                  hintText: l10n.eGCmd,
                ),
                onSaved: (v) => w.field = v!.trim(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<AlertCondition>(
                      style: Theme.of(context).textTheme.bodyLarge,
                      initialValue: w.condition,
                      decoration: InputDecoration(labelText: l10n.condition),
                      items: [
                        for (final c in AlertCondition.values)
                          DropdownMenuItem(value: c, child: Text(c.label)),
                      ],
                      onChanged: (c) => setState(() => w.condition = c!),
                    ),
                  ),
                  if (w.condition.needsValue) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: w.value,
                        decoration: InputDecoration(labelText: l10n.value),
                        onSaved: (v) => w.value = v!.trim(),
                      ),
                    ),
                  ],
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.ignoreRetainedMessages),
                subtitle: Text(l10n.oldStateReplayedWhenSubscribing),
                value: w.ignoreRetained,
                onChanged: (v) => setState(() => w.ignoreRetained = v),
              ),
              SectionHeader(
                l10n.reply,
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
              ),
              TextFormField(
                initialValue: _r.replyTopic,
                autocorrect: false,
                style: AppTheme.mono(context, size: 13),
                decoration: InputDecoration(
                  labelText: l10n.replyTopic,
                  hintText: 'devices/{{topic:1}}/state',
                  helperText: l10n.emptyTheRequestsMqttResponseTopic(
                    '{{topic}}',
                    '{{topic:N}}',
                  ),
                  helperMaxLines: 3,
                ),
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty || s.contains('{{')) return null;
                  return TopicMatcher.validateTopic(s);
                },
                onSaved: (v) => _r.replyTopic = v!.trim(),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: _r.replyPayload,
                minLines: 2,
                maxLines: 8,
                autocorrect: false,
                style: AppTheme.mono(context, size: 13),
                decoration: InputDecoration(
                  labelText: l10n.replyPayload,
                  hintText: '{"ok": true, "echo": {{payload}}}',
                  helperText:
                      '{{payload}} {{value}} {{field:path}} {{topic}} '
                      '{{counter}} {{timestamp}} {{sine:60:18:25}} {{choice:a|b}}…',
                  helperMaxLines: 3,
                  alignLabelWithHint: true,
                ),
                onSaved: (v) => _r.replyPayload = v!,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('QoS 0')),
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                  ],
                  selected: {_r.qos},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _r.qos = v.first),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.retainReplies),
                value: _r.retain,
                onChanged: (v) => setState(() => _r.retain = v),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: '${_r.delayMs / 1000}'.replaceFirst(
                  RegExp(r'\.0$'),
                  '',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.delayBeforeReplyingSeconds,
                ),
                validator: (v) {
                  final d = double.tryParse(v?.trim() ?? '');
                  return d == null || d < 0 || d > 3600 ? l10n.to3600 : null;
                },
                onSaved: (v) {
                  final d = double.tryParse(v!.trim());
                  if (d != null) _r.delayMs = (d * 1000).round();
                },
              ),
              const SizedBox(height: 16),
              Text(
                l10n.repliesToTheAppsOwnReplies(
                  BrokerSession.responderBurstLimit,
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
