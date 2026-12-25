import 'package:flutter/material.dart';

import '../../core/json_path.dart';
import '../../core/topic_matcher.dart';
import '../../models/dashboard.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';

/// Opens the editor for [tile], or for a new tile (optionally for [topic]).
Future<void> showTileEditor(
  BuildContext context,
  BrokerSession session, {
  DashboardTile? tile,
  String? topic,
  TileType? type,
  String? page,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    // Dragging it away would skip the question about unsaved changes.
    enableDrag: false,
    useSafeArea: true,
    builder: (_) => _TileEditor(
      session: session,
      original: tile,
      initial:
          tile?.copy() ??
          DashboardTile(
            type: type ?? TileType.value,
            topic: topic ?? '',
            title: topic?.split('/').last ?? '',
            page: page ?? session.currentPageId,
          ),
    ),
  );
}

class _TileEditor extends StatefulWidget {
  const _TileEditor({
    required this.session,
    required this.original,
    required this.initial,
  });
  final BrokerSession session;
  final DashboardTile? original;
  final DashboardTile initial;

  @override
  State<_TileEditor> createState() => _TileEditorState();
}

class _TileEditorState extends State<_TileEditor> with UnsavedEdits {
  final _form = GlobalKey<FormState>();
  late final DashboardTile t = widget.initial;
  late final _topic = TextEditingController(text: t.topic);
  late final _field = TextEditingController(text: t.field);

  static const _colors = [
    null,
    0xFF3F7CF4,
    0xFF2BB673,
    0xFFF5A623,
    0xFFE5484D,
    0xFF7B61FF,
    0xFF00B8D9,
  ];

  @override
  void dispose() {
    _topic.dispose();
    _field.dispose();
    super.dispose();
  }

  bool get _needsState => t.type != TileType.button && t.type != TileType.text;

  void _save() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    t.topic = _topic.text.trim();
    t.field = _field.text.trim();
    widget.session.saveTile(t);
    Navigator.pop(context);
  }

  List<String> _fieldSuggestions() {
    final m = widget.session.tree.find(_topic.text.trim())?.last;
    if (m == null || !m.decoded.isJson) return const [];
    return JsonPath.scalarPaths(m.decoded.json);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fields = _fieldSuggestions();
    final pad = EdgeInsets.fromLTRB(
      16,
      0,
      16,
      MediaQuery.of(context).viewInsets.bottom + 24,
    );

    return guardEdits(
      Padding(
        padding: pad,
        child: Form(
          key: _form,
          onChanged: markEdited,
          // Not a lazy list: fields scrolled away keep their edits.
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.original == null ? 'Add tile' : 'Edit tile',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final type in TileType.values)
                      ChoiceChip(
                        label: Text(type.label),
                        selected: t.type == type,
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          t.type = type;
                          if (type == TileType.chart ||
                              type == TileType.image) {
                            t.wide = true;
                          }
                        }),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: Text(
                    t.type.description,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextFormField(
                  initialValue: t.title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  onSaved: (v) => t.title = v!.trim(),
                ),
                const SizedBox(height: 12),
                TopicField(
                  controller: _topic,
                  topics: () => widget.session.tree.allTopicNames,
                  label: _needsState ? 'State topic' : 'Topic',
                  helper: _needsState
                      ? 'Where the current value is read from'
                      : 'Where commands are published',
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) {
                      return _needsState || t.commandTopic.trim().isEmpty
                          ? 'Required'
                          : null;
                    }
                    return TopicMatcher.validateTopic(s);
                  },
                ),
                if (_needsState) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _field,
                    autocorrect: false,
                    style: AppTheme.mono(context, size: 14),
                    decoration: const InputDecoration(
                      labelText: 'JSON field (optional)',
                      hintText: 'e.g. state or sensor.temperature',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (fields.isNotEmpty)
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
                ],
                if (t.type != TileType.button &&
                    t.type != TileType.text &&
                    t.type != TileType.toggle &&
                    t.type != TileType.image) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: ValueKey('unit$_convVersion'),
                    initialValue: t.unit,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: '°C, %, W…',
                    ),
                    onChanged: (v) => t.unit = v.trim(),
                    onSaved: (v) => t.unit = v!.trim(),
                  ),
                ],
                if (t.convertsValues) ..._conversion(context),
                if (t.type == TileType.gauge || t.type == TileType.slider) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _num('Min', t.min, (v) => t.min = v)),
                      const SizedBox(width: 8),
                      Expanded(child: _num('Max', t.max, (v) => t.max = v)),
                      if (t.type == TileType.slider) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: _num('Step', t.step, (v) => t.step = v),
                        ),
                      ],
                    ],
                  ),
                ],
                if (t.type == TileType.toggle) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: t.onPayload,
                          decoration: const InputDecoration(
                            labelText: 'On payload',
                          ),
                          onSaved: (v) => t.onPayload = v!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: t.offPayload,
                          decoration: const InputDecoration(
                            labelText: 'Off payload',
                          ),
                          onSaved: (v) => t.offPayload = v!,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: t.stateOn,
                          decoration: const InputDecoration(
                            labelText: 'State when on',
                            hintText: 'Same as on payload',
                          ),
                          onSaved: (v) => t.stateOn = v!.trim(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: t.stateOff,
                          decoration: const InputDecoration(
                            labelText: 'State when off',
                            hintText: 'Same as off payload',
                          ),
                          onSaved: (v) => t.stateOff = v!.trim(),
                        ),
                      ),
                    ],
                  ),
                ],
                if (t.type.isControl) ...[
                  const SectionHeader(
                    'Command',
                    padding: EdgeInsets.fromLTRB(0, 20, 0, 8),
                  ),
                  TextFormField(
                    initialValue: t.commandTopic,
                    autocorrect: false,
                    style: AppTheme.mono(context, size: 14),
                    decoration: InputDecoration(
                      labelText: 'Command topic',
                      hintText: _topic.text.isEmpty
                          ? 'devices/lamp/set'
                          : _topic.text,
                      helperText:
                          t.type == TileType.button || t.type == TileType.text
                          ? null
                          : 'Leave empty to publish to the state topic',
                    ),
                    onChanged: (v) => t.commandTopic = v,
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return null;
                      return TopicMatcher.validateTopic(s);
                    },
                    onSaved: (v) => t.commandTopic = v!.trim(),
                  ),
                  if (t.type != TileType.toggle) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: t.payload,
                      autocorrect: false,
                      style: AppTheme.mono(context, size: 13),
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: t.type == TileType.button
                            ? 'Payload'
                            : 'Payload template',
                        hintText: t.type == TileType.button
                            ? 'ON'
                            : '{"brightness": {{value}}}',
                        helperText: t.type == TileType.button ? null : '{{value}} is replaced; empty sends the value as is',
                      ),
                      onSaved: (v) => t.payload = v!,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('QoS'),
                      const SizedBox(width: 10),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('0')),
                          ButtonSegment(value: 1, label: Text('1')),
                          ButtonSegment(value: 2, label: Text('2')),
                        ],
                        selected: {t.qos},
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        onSelectionChanged: (s) =>
                            setState(() => t.qos = s.first),
                      ),
                      const Spacer(),
                      const Text('Retain'),
                      Switch(
                        value: t.retain,
                        onChanged: (v) => setState(() => t.retain = v),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ask before sending'),
                    subtitle: const Text(
                      'For things like doors, locks or pumps, where a mistaken tap '
                      'matters',
                    ),
                    value: t.confirm,
                    onChanged: (v) => setState(() => t.confirm = v),
                  ),
                ],
                const SectionHeader(
                  'Look',
                  padding: EdgeInsets.fromLTRB(0, 20, 0, 8),
                ),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in _colors)
                        GestureDetector(
                          onTap: () => setState(() => t.color = c),
                          child: Container(
                            width: 30,
                            height: 30,
                            margin: const EdgeInsets.only(right: 10),
                            decoration: BoxDecoration(
                              color: c == null
                                  ? theme.colorScheme.primary
                                  : Color(c),
                              shape: BoxShape.circle,
                              border: t.color == c
                                  ? Border.all(
                                      color: theme.colorScheme.onSurface,
                                      width: 3,
                                    )
                                  : null,
                            ),
                            child: c == null
                                ? const Icon(
                                    Icons.auto_awesome,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Full width'),
                  value: t.wide,
                  onChanged: (v) => setState(() => t.wide = v),
                ),
                if (widget.session.pages.length > 1)
                  DropdownButtonFormField<String>(
                    initialValue: widget.session.pageOf(t),
                    decoration: const InputDecoration(labelText: 'Page'),
                    items: [
                      for (final p in widget.session.pages)
                        DropdownMenuItem(value: p.id, child: Text(p.name)),
                    ],
                    onChanged: (v) => setState(() => t.page = v ?? t.page),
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
                          widget.session.removeTile(t.id);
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
      ),
    );
  }

  /// Bumped when a preset changes the conversion fields, to reset them.
  int _convVersion = 0;

  List<Widget> _conversion(BuildContext context) {
    final t = this.t;
    void preset(double scale, double offset, [String? unit]) => setState(() {
      t.scale = scale;
      t.offset = offset;
      if (unit != null) t.unit = unit;
      _convVersion++;
    });
    return [
      const SectionHeader(
        'Conversion',
        padding: EdgeInsets.fromLTRB(0, 20, 0, 4),
      ),
      Text(
        'Shown value = reported × multiply + add. For raw readings, other '
        'units or percentages.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 8),
      Row(
        key: ValueKey('conv$_convVersion'),
        children: [
          Expanded(child: _num('Multiply', t.scale, (v) => t.scale = v)),
          const SizedBox(width: 8),
          Expanded(child: _num('Add', t.offset, (v) => t.offset = v)),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<int?>(
              initialValue: t.decimals,
              decoration: const InputDecoration(labelText: 'Decimals'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Auto')),
                for (var i = 0; i <= 4; i++)
                  DropdownMenuItem(value: i, child: Text('$i')),
              ],
              onChanged: (v) => setState(() => t.decimals = v),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          ActionChip(
            label: const Text('°C to °F'),
            onPressed: () => preset(1.8, 32, '°F'),
          ),
          ActionChip(
            label: const Text('°F to °C'),
            onPressed: () => preset(5 / 9, -160 / 9, '°C'),
          ),
          ActionChip(
            label: const Text('÷ 1000'),
            onPressed: () => preset(0.001, 0),
          ),
          ActionChip(
            label: const Text('0–1 to %'),
            onPressed: () => preset(100, 0, '%'),
          ),
          ActionChip(
            label: const Text('No conversion'),
            onPressed: () => preset(1, 0),
          ),
        ],
      ),
    ];
  }

  Widget _num(String label, double value, void Function(double) set) =>
      TextFormField(
        initialValue: _fmt(value),
        decoration: InputDecoration(labelText: label),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        validator: (v) =>
            double.tryParse(v?.trim() ?? '') == null ? 'Number' : null,
        onSaved: (v) => set(double.parse(v!.trim())),
      );

  static String _fmt(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';
}
