import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/json_path.dart';
import '../../core/topic_matcher.dart';
import '../../models/alert_rule.dart';
import '../../services/alert_notifier.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';

/// Alert rules and the history of fired alerts for one connection.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.session, this.initialTab = 0});
  final BrokerSession session;
  final int initialTab;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => session.markAlertsSeen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: ListenableBuilder(
        listenable: session,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: const Text('Alerts'),
            bottom: TabBar(
              tabs: [
                Tab(text: 'Rules (${session.alertRules.length})'),
                Tab(text: 'History (${session.alertLog.length})'),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add_alert_outlined),
            label: const Text('New rule'),
            onPressed: () => showAlertRuleEditor(context, session),
          ),
          body: TabBarView(children: [_rules(context), _history(context)]),
        ),
      ),
    );
  }

  Widget _rules(BuildContext context) {
    final rules = session.alertRules;
    if (rules.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none,
        title: 'No alert rules',
        message:
            'Get notified when a value crosses a threshold, a sensor stops '
            'reporting, or any message arrives on a topic.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rules.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = rules[i];
        return ListTile(
          leading: Semantics(
            label: 'Alert ${r.displayName}',
            child: Switch(
              value: r.enabled,
              onChanged: (v) {
                r.enabled = v;
                session.saveAlertRule(r);
              },
            ),
          ),
          title: Text(r.displayName),
          subtitle: Text(
            '${r.describe()} · '
            '${r.condition == AlertCondition.silent ? 'once per silence' : 'at most every ${Fmt.interval(Duration(seconds: r.cooldownSeconds))}'}'
            '${r.notify ? '' : ' · in-app only'}',
            style: AppTheme.mono(context, size: 11.5),
          ),
          onTap: () => showAlertRuleEditor(context, session, rule: r),
        );
      },
    );
  }

  Widget _history(BuildContext context) {
    final events = session.alertLog.toList();
    if (events.isEmpty) {
      return const EmptyState(
        icon: Icons.history,
        title: 'Nothing has fired yet',
      );
    }
    final theme = Theme.of(context);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: session.clearAlertLog,
            child: const Text('Clear history'),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: events.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final e = events[i];
              return ListTile(
                leading: Icon(
                  Icons.notifications_active_outlined,
                  color: context.colors.warning,
                ),
                title: Text(e.rule.displayName),
                subtitle: Text(
                  e.describe(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(context, size: 12),
                ),
                trailing: Text(
                  '${Fmt.time(e.time, millis: false)}\n${Fmt.ago(e.time, DateTime.now())}',
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelSmall,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Opens the rule editor; [topic]/[field] prefill a new rule.
Future<void> showAlertRuleEditor(
  BuildContext context,
  BrokerSession session, {
  AlertRule? rule,
  String? topic,
  String? field,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _RuleEditor(
      session: session,
      original: rule,
      rule:
          rule?.copy() ??
          AlertRule(topicFilter: topic ?? '', field: field ?? ''),
    ),
  );
}

class _RuleEditor extends StatefulWidget {
  const _RuleEditor({
    required this.session,
    required this.original,
    required this.rule,
  });
  final BrokerSession session;
  final AlertRule? original;
  final AlertRule rule;

  @override
  State<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<_RuleEditor> {
  final _form = GlobalKey<FormState>();
  late final AlertRule r = widget.rule;
  late final _topic = TextEditingController(text: r.topicFilter);
  late final _field = TextEditingController(text: r.field);

  @override
  void dispose() {
    _topic.dispose();
    _field.dispose();
    super.dispose();
  }

  List<String> _fieldSuggestions() {
    final t = _topic.text.trim();
    if (t.isEmpty) return const [];
    final node = TopicMatcher.isWildcard(t)
        ? widget.session.tree.allTopics
              .where((n) => TopicMatcher.matches(t, n.path))
              .firstOrNull
        : widget.session.tree.find(t);
    final m = node?.last;
    if (m == null || !m.decoded.isJson) return const [];
    return JsonPath.scalarPaths(m.decoded.json);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    r.topicFilter = _topic.text.trim();
    r.field = _field.text.trim();
    widget.session.saveAlertRule(r);
    if (r.notify) await SystemNotifications().requestPermission();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fields = _fieldSuggestions();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _form,
        // Not a lazy list: fields scrolled away keep their edits.
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.original == null ? 'New alert rule' : 'Edit alert rule',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TopicField(
                controller: _topic,
                topics: () => widget.session.tree.allTopicNames,
                label: 'Topic or filter',
                hint: 'sensors/+/temperature',
                onChanged: (_) => setState(() {}),
                validator: (v) => TopicMatcher.validateFilter(v?.trim() ?? ''),
              ),
              if (r.condition != AlertCondition.silent)
                const SizedBox(height: 12),
              if (r.condition != AlertCondition.silent)
                TextFormField(
                  controller: _field,
                  autocorrect: false,
                  style: AppTheme.mono(context, size: 14),
                  decoration: const InputDecoration(
                    labelText: 'JSON field (optional)',
                    hintText: 'e.g. temperature or status.online',
                  ),
                ),
              if (fields.isNotEmpty && r.condition != AlertCondition.silent)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final f in fields.take(16))
                        ActionChip(
                          label: Text(
                            f,
                            style: AppTheme.mono(context, size: 11),
                          ),
                          onPressed: () => setState(() => _field.text = f),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<AlertCondition>(
                      initialValue: r.condition,
                      decoration: const InputDecoration(labelText: 'When'),
                      items: [
                        for (final c in AlertCondition.values)
                          DropdownMenuItem(value: c, child: Text(c.label)),
                      ],
                      onChanged: (v) => setState(() => r.condition = v!),
                    ),
                  ),
                  if (r.condition.needsValue) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: r.value,
                        decoration: InputDecoration(
                          labelText: r.condition == AlertCondition.silent
                              ? 'Minutes'
                              : 'Value',
                        ),
                        validator: (v) {
                          final s = v?.trim() ?? '';
                          if (s.isEmpty) return 'Required';
                          if (r.condition == AlertCondition.silent) {
                            final n = double.tryParse(s);
                            return n == null || n <= 0 ? 'Above 0' : null;
                          }
                          if ((r.condition == AlertCondition.above ||
                                  r.condition == AlertCondition.below) &&
                              double.tryParse(s) == null) {
                            return 'Number';
                          }
                          return null;
                        },
                        onSaved: (v) => r.value = v!.trim(),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: r.name,
                decoration: const InputDecoration(
                  labelText: 'Name (optional)',
                  hintText: 'Freezer too warm',
                ),
                onSaved: (v) => r.name = v!.trim(),
              ),
              if (r.condition == AlertCondition.silent) ...[
                const SizedBox(height: 8),
                Text(
                  'Reports each silence once. Only time while this app is '
                  'connected counts. With wildcards, topics seen since '
                  'connecting are watched.',
                  style: theme.textTheme.bodySmall,
                ),
              ] else ...[
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: '${r.cooldownSeconds}',
                  decoration: const InputDecoration(
                    labelText: 'Cooldown (seconds)',
                    helperText:
                        'Minimum time between alerts for the same topic',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    return n == null || n < 0 ? 'Whole number' : null;
                  },
                  onSaved: (v) => r.cooldownSeconds = int.parse(v!.trim()),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('System notification'),
                subtitle: const Text('When the app is in the background'),
                value: r.notify,
                onChanged: (v) => setState(() => r.notify = v),
              ),
              if (r.condition != AlertCondition.silent)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ignore retained messages'),
                  subtitle: const Text(
                    'Skip old state replayed when subscribing',
                  ),
                  value: r.ignoreRetained,
                  onChanged: (v) => setState(() => r.ignoreRetained = v),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (widget.original != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.danger,
                      ),
                      onPressed: () {
                        widget.session.removeAlertRule(r.id);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  const Spacer(),
                  FilledButton(onPressed: _save, child: const Text('Save')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
