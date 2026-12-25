import 'package:flutter/material.dart';

import '../../core/topic_matcher.dart';
import '../../models/alert_rule.dart';
import '../../models/responder_rule.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import '../widgets/topic_field.dart';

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
      appBar: AppBar(title: const Text('Auto-responders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('New responder'),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final rules = session.responders;
          if (rules.isEmpty) {
            return const EmptyState(
              icon: Icons.quickreply_outlined,
              title: 'No auto-responders',
              message:
                  'Let the app play a device or service while you test: '
                  'when a matching message arrives, it publishes a reply. '
                  'For example, answer "devices/+/get" with the device\'s '
                  'state, acknowledge commands, or reply to MQTT 5 requests.',
            );
          }
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              SwitchListTile(
                title: const Text('Send replies'),
                subtitle: Text(
                  session.profile.readOnly
                      ? 'This connection is read-only.'
                      : 'Only while this connection is open.'
                            '${session.profile.production ? ' On a production broker this starts out off.' : ''}',
                ),
                value: !session.respondersPaused && !session.profile.readOnly,
                onChanged: session.profile.readOnly
                    ? null
                    : (v) async {
                        if (v &&
                            session.profile.production &&
                            !await mayPublish(
                              context,
                              session,
                              action: 'Send automatic replies?',
                              automated: true,
                              confirmLabel: 'Allow',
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
                    '${r.when.describe()}\nReplies on '
                    '${r.replyTopic.isEmpty ? 'the MQTT 5 response topic' : r.replyTopic}'
                    '${(session.responderCounts[r.id] ?? 0) > 0 ? ' · ${session.responderCounts[r.id]} sent' : ''}',
                    style: theme.textTheme.bodySmall,
                  ),
                  isThreeLine: true,
                  secondary: IconButton(
                    tooltip: 'Edit',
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
            widget.initial == null ? 'New responder' : 'Edit responder',
          ),
          actions: [
            if (widget.initial != null)
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  widget.session.removeResponder(_r.id);
                  Navigator.pop(context);
                },
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(onPressed: _save, child: const Text('Save')),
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
                decoration: const InputDecoration(
                  labelText: 'Name (optional)',
                  hintText: 'e.g. Fake thermostat',
                ),
                onSaved: (v) => _r.name = v!.trim(),
              ),
              const SectionHeader(
                'When',
                padding: EdgeInsets.fromLTRB(0, 20, 0, 4),
              ),
              TopicField(
                controller: _filter,
                topics: () => widget.session.tree.allTopicNames,
                label: 'Topic filter',
                hint: 'devices/+/get',
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return 'Required';
                  return TopicMatcher.validateFilter(s);
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: w.field,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'JSON field (optional)',
                  hintText: 'e.g. cmd',
                ),
                onSaved: (v) => w.field = v!.trim(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<AlertCondition>(
                      initialValue: w.condition,
                      decoration: const InputDecoration(labelText: 'Condition'),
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
                        decoration: const InputDecoration(labelText: 'Value'),
                        onSaved: (v) => w.value = v!.trim(),
                      ),
                    ),
                  ],
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ignore retained messages'),
                subtitle: const Text('Old state replayed when subscribing'),
                value: w.ignoreRetained,
                onChanged: (v) => setState(() => w.ignoreRetained = v),
              ),
              const SectionHeader(
                'Reply',
                padding: EdgeInsets.fromLTRB(0, 16, 0, 4),
              ),
              TextFormField(
                initialValue: _r.replyTopic,
                autocorrect: false,
                style: AppTheme.mono(context, size: 13),
                decoration: const InputDecoration(
                  labelText: 'Reply topic',
                  hintText: 'devices/{{topic:1}}/state',
                  helperText:
                      'Empty: the request\'s MQTT 5 response topic. '
                      '{{topic}} and {{topic:N}} (level N, -1 = last) work here.',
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
                decoration: const InputDecoration(
                  labelText: 'Reply payload',
                  hintText: '{"ok": true, "echo": {{payload}}}',
                  helperText:
                      '{{payload}} {{value}} {{field:path}} {{topic}} plus '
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
                title: const Text('Retain replies'),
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
                decoration: const InputDecoration(
                  labelText: 'Delay before replying (seconds)',
                ),
                validator: (v) {
                  final d = double.tryParse(v?.trim() ?? '');
                  return d == null || d < 0 || d > 3600 ? '0 to 3600' : null;
                },
                onSaved: (v) {
                  final d = double.tryParse(v!.trim());
                  if (d != null) _r.delayMs = (d * 1000).round();
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Replies to the app\'s own replies are ignored, and a rule that '
                'fires more than ${BrokerSession.responderBurstLimit} times a '
                'second is paused to stop loops.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
