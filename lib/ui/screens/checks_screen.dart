import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/topic_matcher.dart';
import '../../models/payload_check.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';
import 'topic_detail_screen.dart';
import '../../l10n/l10n.dart';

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
        title: Text(l10n.payloadChecks),
        actions: [
          IconButton(
            tooltip: l10n.clearResults,
            icon: const Icon(Icons.clear_all),
            onPressed: session.clearCheckLog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.newCheck),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final checks = session.checks;
          if (checks.isEmpty) {
            return EmptyState(
              icon: Icons.rule,
              title: l10n.noPayloadChecks,
              message: l10n.describeWhatPayloadsOnATopic,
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
                      l10n.fieldFields(c.fields.length),
                      if (session.checkStats[c.id] case (final n, final bad))
                        l10n.checkedFailed(Fmt.compact(n), Fmt.compact(bad))
                      else if (c.enabled)
                        l10n.noMessageYet,
                      if (!c.enabled) l10n.offShort,
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: () => _edit(context, c),
                ),
              if (log.isNotEmpty) SectionHeader(l10n.recentProblems),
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
      showSnack(context, l10n.enterAValidTopicFilterFirst, error: true);
      return;
    }
    final samples = [
      for (final n in widget.session.tree.allTopics)
        if (TopicMatcher.matches(f, n.path)) ...n.history.take(50),
    ];
    final learned = PayloadCheck.learn(samples);
    if (learned.isEmpty) {
      showSnack(context, l10n.noJsonPayloadsOnMatchingTopics, error: true);
      return;
    }
    setState(() {
      _form.currentState?.save();
      _c.fields = learned;
      _version++;
    });
    showSnack(
      context,
      l10n.foundFieldFieldsInMessageMessages(learned.length, samples.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return guardEdits(
      Scaffold(
        appBar: AppBar(
          title: Text(widget.initial == null ? l10n.newCheck : l10n.editCheck),
          actions: [
            if (widget.initial != null)
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  widget.session.removeCheck(_c.id);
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
                initialValue: _c.name,
                decoration: InputDecoration(
                  labelText: l10n.nameOptional,
                  hintText: l10n.eGThermostatTelemetry,
                ),
                onSaved: (v) => _c.name = v!.trim(),
              ),
              const SizedBox(height: 8),
              TopicField(
                controller: _filter,
                topics: () => widget.session.tree.allTopicNames,
                label: l10n.topicFilter,
                hint: 'sensors/+/state',
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return l10n.requiredLabel;
                  return TopicMatcher.validateFilter(s);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.onLabel2),
                value: _c.enabled,
                onChanged: (v) => setState(() => _c.enabled = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.mustBeValidJson),
                value: _c.mustBeJson,
                onChanged: (v) => setState(() => _c.mustBeJson = v),
              ),
              TextFormField(
                initialValue: _c.maxBytes == 0 ? '' : '${_c.maxBytes ~/ 1024}',
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.maximumSizeKbOptional,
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
                title: Text(l10n.alertMeAboutProblems),
                subtitle: Text(l10n.systemNotificationAtMostOnceA),
                value: _c.notify,
                onChanged: (v) => setState(() => _c.notify = v),
              ),
              SectionHeader(
                l10n.fields,
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
                trailing: TextButton.icon(
                  onPressed: _learn,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text(l10n.learnFromData),
                ),
              ),
              if (_c.fields.isEmpty)
                Text(
                  l10n.noFieldRulesOnlyJsonValidity,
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
                label: Text(l10n.addField),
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
                    decoration: InputDecoration(labelText: l10n.jsonField),
                    onChanged: (v) => f.path = v.trim(),
                  ),
                ),
                IconButton(
                  tooltip: l10n.remove,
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
                          style: Theme.of(context).textTheme.bodyLarge,
                          initialValue: f.type,
                          decoration: InputDecoration(labelText: l10n.type),
                          items: [
                            for (final t in FieldType.values)
                              DropdownMenuItem(value: t, child: Text(t.label)),
                          ],
                          onChanged: (t) => setState(() => f.type = t!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.requiredLabel),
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
                            decoration: InputDecoration(labelText: l10n.min),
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
                            decoration: InputDecoration(labelText: l10n.max),
                            onChanged: (v) => f.max = double.tryParse(v.trim()),
                          ),
                        ),
                      ],
                    ),
                  if (f.type != FieldType.object && f.type != FieldType.array)
                    TextFormField(
                      initialValue: f.allowed,
                      decoration: InputDecoration(
                        labelText: l10n.allowedValuesOptional,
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
