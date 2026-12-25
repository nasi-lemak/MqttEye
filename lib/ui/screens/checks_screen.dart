import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/topic_matcher.dart';
import '../../models/payload_check.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';
import 'topic_detail_screen.dart';

/// Payload checks for one connection, with the latest problems found.
class ChecksScreen extends StatelessWidget {
  const ChecksScreen({super.key, required this.session});
  final BrokerSession session;

  Future<void> _edit(BuildContext context, [PayloadCheck? check]) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CheckEditorScreen(session: session, initial: check),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payload checks'),
        actions: [
          IconButton(
            tooltip: 'Clear results',
            icon: const Icon(Icons.clear_all),
            onPressed: session.clearCheckLog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('New check'),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final checks = session.checks;
          if (checks.isEmpty) {
            return const EmptyState(
              icon: Icons.rule,
              title: 'No payload checks',
              message:
                  'Describe what payloads on a topic should look like '
                  '(valid JSON, required fields, types, ranges, allowed '
                  'values, maximum size) and every message is checked as it '
                  'arrives. Catches devices sending broken or out-of-range '
                  'data. "Learn from data" fills the fields in for you.',
            );
          }
          final now = DateTime.now();
          final log = session.checkLog.take(100).toList();
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final c in checks)
                ListTile(
                  leading: Icon(
                    (session.checkStats[c.id]?.$2 ?? 0) > 0
                        ? Icons.error_outline
                        // Nothing looked at yet is not a pass.
                        : (session.checkStats[c.id]?.$1 ?? 0) == 0
                        ? Icons.hourglass_empty
                        : Icons.check_circle_outline,
                    color:
                        !c.enabled || (session.checkStats[c.id]?.$1 ?? 0) == 0
                        ? theme.colorScheme.outline
                        : (session.checkStats[c.id]?.$2 ?? 0) > 0
                        ? context.colors.danger
                        : context.colors.success,
                  ),
                  title: Text(c.displayName),
                  subtitle: Text(
                    [
                      c.topicFilter,
                      '${c.fields.length} field${c.fields.length == 1 ? '' : 's'}',
                      if (session.checkStats[c.id] case (final n, final bad))
                        '${Fmt.compact(n)} checked, ${Fmt.compact(bad)} failed'
                      else if (c.enabled)
                        'no message yet',
                      if (!c.enabled) 'off',
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: () => _edit(context, c),
                ),
              if (log.isNotEmpty) const SectionHeader('Recent problems'),
              for (final f in log)
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.warning_amber_rounded,
                    color: context.colors.warning,
                  ),
                  title: Text(
                    session.label(f.topic),
                    style: AppTheme.mono(context, size: 12.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${f.problems.join(' · ')}\n${f.check.displayName} · ${Fmt.ago(f.time, now)}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          TopicDetailScreen(session: session, topic: f.topic),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class CheckEditorScreen extends StatefulWidget {
  const CheckEditorScreen({super.key, required this.session, this.initial});
  final BrokerSession session;
  final PayloadCheck? initial;

  @override
  State<CheckEditorScreen> createState() => _CheckEditorScreenState();
}

class _CheckEditorScreenState extends State<CheckEditorScreen>
    with UnsavedEdits {
  late final PayloadCheck _c = widget.initial?.copy() ?? PayloadCheck();
  final _form = GlobalKey<FormState>();
  late final _filter = TextEditingController(text: _c.topicFilter);

  /// Rebuilds field rows after "learn" replaced them.
  int _version = 0;

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    _c.topicFilter = _filter.text.trim();
    widget.session.saveCheck(_c);
    Navigator.pop(context);
  }

  void _learn() {
    final f = _filter.text.trim();
    if (TopicMatcher.validateFilter(f) != null || f.isEmpty) {
      showSnack(context, 'Enter a valid topic filter first', error: true);
      return;
    }
    final samples = [
      for (final n in widget.session.tree.allTopics)
        if (TopicMatcher.matches(f, n.path)) ...n.history.take(50),
    ];
    final learned = PayloadCheck.learn(samples);
    if (learned.isEmpty) {
      showSnack(
        context,
        'No JSON payloads on matching topics yet',
        error: true,
      );
      return;
    }
    setState(() {
      _form.currentState?.save();
      _c.fields = learned;
      _version++;
    });
    showSnack(
      context,
      'Found ${learned.length} field${learned.length == 1 ? '' : 's'} in '
      '${samples.length} message${samples.length == 1 ? '' : 's'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return guardEdits(
      Scaffold(
        appBar: AppBar(
          title: Text(widget.initial == null ? 'New check' : 'Edit check'),
          actions: [
            if (widget.initial != null)
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  widget.session.removeCheck(_c.id);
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
                initialValue: _c.name,
                decoration: const InputDecoration(
                  labelText: 'Name (optional)',
                  hintText: 'e.g. Thermostat telemetry',
                ),
                onSaved: (v) => _c.name = v!.trim(),
              ),
              const SizedBox(height: 8),
              TopicField(
                controller: _filter,
                topics: () => widget.session.tree.allTopicNames,
                label: 'Topic filter',
                hint: 'sensors/+/state',
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return 'Required';
                  return TopicMatcher.validateFilter(s);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('On'),
                value: _c.enabled,
                onChanged: (v) => setState(() => _c.enabled = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Must be valid JSON'),
                value: _c.mustBeJson,
                onChanged: (v) => setState(() => _c.mustBeJson = v),
              ),
              TextFormField(
                initialValue: _c.maxBytes == 0 ? '' : '${_c.maxBytes ~/ 1024}',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Maximum size (KB, optional)',
                ),
                validator: (v) {
                  final s = v?.trim() ?? '';
                  return s.isEmpty || (int.tryParse(s) ?? -1) >= 0
                      ? null
                      : 'KB';
                },
                onSaved: (v) =>
                    _c.maxBytes = (int.tryParse(v!.trim()) ?? 0) * 1024,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Alert me about problems'),
                subtitle: const Text(
                  'System notification, at most once a minute per topic',
                ),
                value: _c.notify,
                onChanged: (v) => setState(() => _c.notify = v),
              ),
              SectionHeader(
                'Fields',
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
                trailing: TextButton.icon(
                  onPressed: _learn,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Learn from data'),
                ),
              ),
              if (_c.fields.isEmpty)
                Text(
                  'No field rules: only JSON validity and size are checked.',
                  style: theme.textTheme.bodySmall,
                ),
              for (final (i, f) in _c.fields.indexed)
                _FieldRow(
                  key: ValueKey((_version, f)),
                  field: f,
                  onRemove: () => setState(() {
                    _form.currentState?.save();
                    _c.fields.removeAt(i);
                  }),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _form.currentState?.save();
                  _c.fields.add(FieldExpectation());
                }),
                icon: const Icon(Icons.add),
                label: const Text('Add field'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatefulWidget {
  const _FieldRow({super.key, required this.field, required this.onRemove});
  final FieldExpectation field;
  final VoidCallback onRemove;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  static String _n(double? v) =>
      v == null ? '' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: f.path,
                    autocorrect: false,
                    style: AppTheme.mono(context, size: 13),
                    decoration: const InputDecoration(labelText: 'JSON field'),
                    onChanged: (v) => f.path = v.trim(),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: widget.onRemove,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<FieldType>(
                          initialValue: f.type,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: [
                            for (final t in FieldType.values)
                              DropdownMenuItem(value: t, child: Text(t.label)),
                          ],
                          onChanged: (t) => setState(() => f.type = t!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Required'),
                      Switch(
                        value: f.required,
                        onChanged: (v) => setState(() => f.required = v),
                      ),
                    ],
                  ),
                  if (f.type == FieldType.number || f.type == FieldType.any)
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: _n(f.min),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(labelText: 'Min'),
                            onChanged: (v) => f.min = double.tryParse(v.trim()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: _n(f.max),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(labelText: 'Max'),
                            onChanged: (v) => f.max = double.tryParse(v.trim()),
                          ),
                        ),
                      ],
                    ),
                  if (f.type != FieldType.object && f.type != FieldType.array)
                    TextFormField(
                      initialValue: f.allowed,
                      decoration: const InputDecoration(
                        labelText: 'Allowed values (optional)',
                        hintText: 'on, off',
                      ),
                      onChanged: (v) => f.allowed = v.trim(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
