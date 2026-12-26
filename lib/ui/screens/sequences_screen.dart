import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/placeholders.dart';
import '../../core/redactor.dart';
import '../../core/topic_matcher.dart';
import '../../models/publish_sequence.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import '../widgets/topic_field.dart';
import '../../l10n/l10n.dart';

/// Saved publish sequences for a connection, with a player.
class SequencesScreen extends StatelessWidget {
  const SequencesScreen({super.key, required this.session});
  final BrokerSession session;

  Future<void> _edit(BuildContext context, [PublishSequence? seq]) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SequenceEditorScreen(session: session, initial: seq),
        ),
      );

  static String _repeatLabel(PublishSequence s) => switch (s.repeat) {
    0 => l10n.repeatsUntilStopped,
    1 => l10n.runsOnce,
    final n => l10n.runs(n),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: BrokerPageTitle(l10n.sequences, session: session)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.newSequence),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final list = session.sequences;
          final running = session.runningSequence;
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.playlist_play,
              title: l10n.noSequencesYet,
              message: l10n.aSequencePublishesSeveralMessagesWith,
            );
          }
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              if (running != null)
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  color: theme.colorScheme.primaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.play_circle),
                    title: Text(l10n.playing2(running.name)),
                    subtitle: Text(
                      l10n.stepOf(
                        session.sequenceStep + 1,
                        running.steps.length,
                        running.repeat == 1
                            ? ''
                            : running.repeat > 1
                            ? l10n.sequenceRoundOf(
                                session.sequenceRound + 1,
                                running.repeat,
                              )
                            : l10n.sequenceRound(session.sequenceRound + 1),
                      ),
                    ),
                    trailing: FilledButton(
                      onPressed: session.stopSequence,
                      child: Text(l10n.stop),
                    ),
                  ),
                ),
              if (session.sequenceError case final err? when running == null)
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  color: context.colors.danger.withValues(alpha: 0.12),
                  child: ListTile(
                    leading: Icon(
                      Icons.error_outline,
                      color: context.colors.danger,
                    ),
                    title: Text(l10n.lastRunStopped),
                    subtitle: Text(err),
                  ),
                ),
              for (final s in list)
                ListTile(
                  title: Text(s.name),
                  subtitle: Text(
                    l10n.stepSteps(
                      s.steps.length,
                      Fmt.duration(s.duration),
                      _repeatLabel(s),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: () => _edit(context, s),
                  trailing: running?.id == s.id
                      ? IconButton(
                          tooltip: l10n.stop,
                          icon: const Icon(Icons.stop_circle_outlined),
                          onPressed: session.stopSequence,
                        )
                      : IconButton(
                          tooltip: l10n.run,
                          icon: const Icon(Icons.play_arrow),
                          onPressed: session.canPublish && s.steps.isNotEmpty
                              ? () async {
                                  final mark = Redactor.placeholder(
                                    Sensitive.secrets,
                                  );
                                  if (await mayPublish(
                                    context,
                                    session,
                                    action: l10n.run2(s.name),
                                    topic: {for (final x in s.steps) x.topic}
                                        .join('\n'),
                                    automated: true,
                                    confirmLabel: l10n.run,
                                    note:
                                        s.steps.any(
                                          (x) => '${x.topic} ${x.payload}'
                                              .contains(mark),
                                        )
                                        ? l10n.sendPlaceholderDetail(mark)
                                        : null,
                                  )) {
                                    session.runSequence(s, confirmed: true);
                                  }
                                }
                              : null,
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Edits the steps of a sequence.
class SequenceEditorScreen extends StatefulWidget {
  const SequenceEditorScreen({super.key, required this.session, this.initial});
  final BrokerSession session;
  final PublishSequence? initial;

  @override
  State<SequenceEditorScreen> createState() => _SequenceEditorScreenState();
}

class _SequenceEditorScreenState extends State<SequenceEditorScreen>
    with UnsavedEdits {
  late final PublishSequence _seq =
      widget.initial?.copy() ?? PublishSequence(steps: [SequenceStep()]);
  final _form = GlobalKey<FormState>();

  /// Keys keep step fields attached to the right step when reordering.
  final _keys = <SequenceStep, GlobalKey>{};

  bool _save() {
    if (!_form.currentState!.validate()) return false;
    _form.currentState!.save();
    widget.session.saveSequence(_seq);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return guardEdits(
      Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initial == null ? l10n.newSequence : l10n.editSequence,
          ),
          actions: [
            if (widget.initial != null)
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (!await confirm(
                    context,
                    title: l10n.delete3(_seq.name),
                    confirmLabel: l10n.delete,
                    destructive: true,
                  )) {
                    return;
                  }
                  widget.session.removeSequence(_seq.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                onPressed: () {
                  if (_save()) Navigator.pop(context);
                },
                child: Text(l10n.save),
              ),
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
                initialValue: _seq.name,
                decoration: InputDecoration(labelText: l10n.name),
                onSaved: (v) =>
                    _seq.name = v!.trim().isEmpty ? l10n.sequence2 : v.trim(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(l10n.run),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _seq.repeat,
                    items: [
                      for (final (n, label) in [
                        (1, l10n.repeatOnce),
                        (2, '2×'),
                        (5, '5×'),
                        (10, '10×'),
                        (100, '100×'),
                        (0, l10n.untilStopped),
                        // Imported sequences may use another count.
                        if (!const {0, 1, 2, 5, 10, 100}.contains(_seq.repeat))
                          (_seq.repeat, '${_seq.repeat}×'),
                      ])
                        DropdownMenuItem(value: n, child: Text(label)),
                    ],
                    onChanged: (v) => setState(() => _seq.repeat = v!),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(Placeholders.help, style: theme.textTheme.bodySmall),
              for (final (i, step) in _seq.steps.indexed)
                _StepCard(
                  key: _keys.putIfAbsent(step, GlobalKey.new),
                  index: i,
                  step: step,
                  session: widget.session,
                  canMoveUp: i > 0,
                  canMoveDown: i < _seq.steps.length - 1,
                  onMove: (d) => setState(() {
                    _form.currentState!.save();
                    _seq.steps
                      ..removeAt(i)
                      ..insert(i + d, step);
                  }),
                  onDuplicate: () => setState(() {
                    _form.currentState!.save();
                    _seq.steps.insert(i + 1, step.copy());
                  }),
                  onRemove: _seq.steps.length == 1
                      ? null
                      : () => setState(() {
                          _form.currentState!.save();
                          _seq.steps.removeAt(i);
                        }),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _form.currentState!.save();
                  final last = _seq.steps.lastOrNull;
                  _seq.steps.add(
                    SequenceStep(topic: last?.topic ?? '', qos: last?.qos ?? 0),
                  );
                }),
                icon: const Icon(Icons.add),
                label: Text(l10n.addStep),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepCard extends StatefulWidget {
  const _StepCard({
    super.key,
    required this.index,
    required this.step,
    required this.session,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMove,
    required this.onDuplicate,
    required this.onRemove,
  });
  final int index;
  final SequenceStep step;
  final BrokerSession session;
  final bool canMoveUp;
  final bool canMoveDown;
  final void Function(int delta) onMove;
  final VoidCallback onDuplicate;
  final VoidCallback? onRemove;

  @override
  State<_StepCard> createState() => _StepCardState();
}

class _StepCardState extends State<_StepCard> {
  late final _topic = TextEditingController(text: widget.step.topic);

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.step;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  l10n.step(widget.index + 1),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const Spacer(),
                IconButton(
                  tooltip: l10n.moveUp,
                  icon: const Icon(Icons.arrow_upward, size: 20),
                  onPressed: widget.canMoveUp ? () => widget.onMove(-1) : null,
                ),
                IconButton(
                  tooltip: l10n.moveDown,
                  icon: const Icon(Icons.arrow_downward, size: 20),
                  onPressed: widget.canMoveDown ? () => widget.onMove(1) : null,
                ),
                IconButton(
                  tooltip: l10n.duplicate,
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: widget.onDuplicate,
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
                  TopicField(
                    controller: _topic,
                    topics: () => widget.session.tree.allTopicNames,
                    validator: (v) =>
                        TopicMatcher.validateTopic(v?.trim() ?? ''),
                    onChanged: (v) => s.topic = v.trim(),
                  ),
                  TextFormField(
                    initialValue: s.payload,
                    minLines: 1,
                    maxLines: 5,
                    style: AppTheme.mono(context, size: 13),
                    decoration: InputDecoration(labelText: l10n.payload),
                    onSaved: (v) => s.payload = v!,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('QoS 0')),
                          ButtonSegment(value: 1, label: Text('1')),
                          ButtonSegment(value: 2, label: Text('2')),
                        ],
                        selected: {s.qos},
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        onSelectionChanged: (v) =>
                            setState(() => s.qos = v.first),
                      ),
                      const Spacer(),
                      Text(l10n.retain),
                      Switch(
                        value: s.retain,
                        onChanged: (v) => setState(() => s.retain = v),
                      ),
                    ],
                  ),
                  TextFormField(
                    initialValue: _secs(s.waitMs),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.thenWaitSeconds,
                    ),
                    validator: (v) {
                      final d = double.tryParse(v?.trim() ?? '');
                      return d == null || d < 0 ? l10n.secondsOrMore : null;
                    },
                    // save() also runs before reordering/adding steps,
                    // without validation: keep the old value if invalid.
                    onSaved: (v) {
                      final d = double.tryParse(v?.trim() ?? '');
                      if (d != null && d >= 0) s.waitMs = (d * 1000).round();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _secs(int ms) =>
      ms % 1000 == 0 ? '${ms ~/ 1000}' : '${ms / 1000}';
}
