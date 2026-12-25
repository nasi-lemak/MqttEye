import 'package:flutter/material.dart';

import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../models/custom_decoder.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/payload_view.dart';
import '../widgets/topic_field.dart';

/// Lists the connection's custom payload decoders.
class DecodersScreen extends StatelessWidget {
  const DecodersScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final list = session.decoders;
        return Scaffold(
          appBar: AppBar(title: const Text('Decoders')),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('New decoder'),
            onPressed: () => _open(context, null),
          ),
          body: list.isEmpty
              ? const EmptyState(
                  icon: Icons.transform,
                  title: 'No custom decoders',
                  message:
                      'Turn binary sensor payloads, LoRaWAN uplinks, CSV lines '
                      'or key=value text into JSON so they can be charted, '
                      'watched and alerted on.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final d = list[i];
                    return ListTile(
                      leading: Switch(
                        value: d.enabled,
                        onChanged: (v) {
                          d.enabled = v;
                          session.saveDecoder(d);
                        },
                      ),
                      title: Text(d.displayName),
                      subtitle: Text(
                        '${d.kind.label} · ${d.topicFilter}',
                        style: AppTheme.mono(context, size: 11.5),
                      ),
                      onTap: () => _open(context, d),
                    );
                  },
                ),
        );
      },
    );
  }

  void _open(BuildContext context, CustomDecoder? d) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DecoderEditorScreen(session: session, decoder: d),
    ),
  );
}

class DecoderEditorScreen extends StatefulWidget {
  const DecoderEditorScreen({
    super.key,
    required this.session,
    this.decoder,
    this.topic,
  });
  final BrokerSession session;
  final CustomDecoder? decoder;
  final String? topic;

  @override
  State<DecoderEditorScreen> createState() => _DecoderEditorScreenState();
}

class _DecoderEditorScreenState extends State<DecoderEditorScreen>
    with UnsavedEdits {
  late final CustomDecoder d =
      widget.decoder?.copy() ?? CustomDecoder(topicFilter: widget.topic ?? '#');
  late final _topic = TextEditingController(text: d.topicFilter);

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  /// Latest message on a topic matching the filter, for the live preview.
  MqttMessageRecord? get _sample {
    final f = _topic.text.trim();
    if (TopicMatcher.validateFilter(f) != null) return null;
    MqttMessageRecord? best;
    for (final n in widget.session.tree.allTopics) {
      if (!TopicMatcher.matches(f, n.path)) continue;
      final m = n.last!;
      if (best == null || m.timestamp.isAfter(best.timestamp)) best = m;
    }
    return best;
  }

  void _save() {
    final err = TopicMatcher.validateFilter(_topic.text.trim());
    if (err != null) {
      showSnack(context, err, error: true);
      return;
    }
    d.topicFilter = _topic.text.trim();
    widget.session.saveDecoder(d);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sample = _sample;
    // Decode a fresh copy so the preview ignores any existing decoding.
    Map<String, Object?>? preview;
    if (sample != null) {
      final fresh = MqttMessageRecord(
        id: sample.id,
        topic: sample.topic,
        payload: sample.payload,
        qos: sample.qos,
        retain: sample.retain,
        timestamp: sample.timestamp,
      );
      d.topicFilter = _topic.text.trim();
      preview = d.decode(fresh);
    }

    return guardEdits(
      Scaffold(
        appBar: AppBar(
          title: Text(widget.decoder == null ? 'New decoder' : 'Edit decoder'),
          actions: [
            if (widget.decoder != null)
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  widget.session.removeDecoder(d.id);
                  Navigator.pop(context);
                },
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(onPressed: _save, child: const Text('Save')),
            ),
          ],
        ),
        // Not a lazy list: fields scrolled away keep their edits.
        body: Form(
          onChanged: markEdited,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  initialValue: d.name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  onChanged: (v) => d.name = v,
                ),
                const SizedBox(height: 12),
                TopicField(
                  controller: _topic,
                  topics: () => widget.session.tree.allTopicNames,
                  label: 'Topic filter',
                  hint: 'sensors/+/raw',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DecoderKind>(
                  isExpanded: true,
                  initialValue: d.kind,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [
                    for (final k in DecoderKind.values)
                      DropdownMenuItem(value: k, child: Text(k.label)),
                  ],
                  onChanged: (v) => setState(() => d.kind = v!),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    d.kind.description,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 12),
                ...switch (d.kind) {
                  DecoderKind.binary => _binaryEditor(context),
                  DecoderKind.delimited => _delimitedEditor(),
                  DecoderKind.regex => _regexEditor(),
                  DecoderKind.keyValue => _kvEditor(),
                },
                const SectionHeader(
                  'Preview',
                  padding: EdgeInsets.fromLTRB(0, 24, 0, 8),
                ),
                if (sample == null)
                  Text(
                    'No message received on a matching topic yet.',
                    style: theme.textTheme.bodySmall,
                  )
                else ...[
                  Text(
                    '${sample.topic} · ${PayloadCodec.preview(sample.decoded, sample.payload, maxLength: 60)}',
                    style: AppTheme.mono(context, size: 11.5),
                  ),
                  const SizedBox(height: 8),
                  preview == null
                      ? Text(
                          'The latest payload does not fit this decoder.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.colors.danger,
                          ),
                        )
                      : PayloadView(
                          message:
                              MqttMessageRecord(
                                  id: 0,
                                  topic: sample.topic,
                                  payload: sample.payload,
                                  qos: 0,
                                  retain: false,
                                  timestamp: sample.timestamp,
                                )
                                ..decoded = DecodedPayload.structured(
                                  'Preview',
                                  preview,
                                ),
                        ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _binaryEditor(BuildContext context) => [
    DropdownButtonFormField<BinarySource>(
      isExpanded: true,
      initialValue: d.source,
      decoration: const InputDecoration(labelText: 'Bytes come from'),
      items: [
        for (final s in BinarySource.values)
          DropdownMenuItem(value: s, child: Text(s.label)),
      ],
      onChanged: (v) => setState(() => d.source = v!),
    ),
    if (d.source.fromJson) ...[
      const SizedBox(height: 12),
      TextFormField(
        initialValue: d.sourceField,
        decoration: const InputDecoration(
          labelText: 'JSON field',
          hintText: 'uplink_message.frm_payload',
        ),
        autocorrect: false,
        onChanged: (v) => setState(() => d.sourceField = v.trim()),
      ),
    ],
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Little endian'),
      subtitle: const Text('Least significant byte first'),
      value: d.littleEndian,
      onChanged: (v) => setState(() => d.littleEndian = v),
    ),
    const SectionHeader('Fields', padding: EdgeInsets.fromLTRB(0, 12, 0, 8)),
    for (var i = 0; i < d.fields.length; i++) _fieldRow(context, i),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => setState(
          () => d.fields.add(StructField(name: 'field${d.fields.length + 1}')),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add field'),
      ),
    ),
  ];

  Widget _fieldRow(BuildContext context, int i) {
    final f = d.fields[i];
    return Card(
      // Keyed so a removed row's text fields don't carry over to the next.
      key: ObjectKey(f),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: ValueKey('name-${f.hashCode}'),
                    initialValue: f.name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    onChanged: (v) => setState(() => f.name = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<FieldType>(
                    initialValue: f.type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: [
                      for (final t in FieldType.values)
                        DropdownMenuItem(value: t, child: Text(t.name)),
                    ],
                    onChanged: (v) => setState(() => f.type = v!),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => d.fields.removeAt(i)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (f.type.size == 0)
                  Expanded(
                    child: _numField(
                      'Bytes',
                      f.length.toDouble(),
                      (v) => f.length = v.round(),
                    ),
                  )
                else ...[
                  Expanded(
                    child: _numField('× scale', f.scale, (v) => f.scale = v),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField('+ offset', f.offset, (v) => f.offset = v),
                  ),
                ],
                const SizedBox(width: 48),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(String label, double value, void Function(double) set) =>
      TextFormField(
        initialValue: value == value.roundToDouble()
            ? '${value.toInt()}'
            : '$value',
        decoration: InputDecoration(labelText: label),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        onChanged: (v) {
          final n = double.tryParse(v.trim());
          if (n != null) setState(() => set(n));
        },
      );

  List<Widget> _delimitedEditor() => [
    TextFormField(
      initialValue: d.delimiter,
      decoration: const InputDecoration(labelText: 'Delimiter'),
      onChanged: (v) => setState(() => d.delimiter = v),
    ),
    const SizedBox(height: 12),
    TextFormField(
      initialValue: d.names,
      decoration: const InputDecoration(
        labelText: 'Field names (comma separated)',
        hintText: 'temperature, humidity, status',
      ),
      onChanged: (v) => setState(() => d.names = v),
    ),
  ];

  List<Widget> _regexEditor() => [
    TextFormField(
      initialValue: d.pattern,
      style: AppTheme.mono(context, size: 13),
      decoration: const InputDecoration(
        labelText: 'Pattern',
        hintText: r'T=(?<temp>[\d.]+) H=(?<hum>\d+)',
        helperText: 'Named groups (?<name>...) become fields',
      ),
      onChanged: (v) => setState(() => d.pattern = v),
    ),
  ];

  List<Widget> _kvEditor() => [
    Row(
      children: [
        Expanded(
          child: TextFormField(
            initialValue: d.pairSeparator,
            decoration: const InputDecoration(labelText: 'Pair separator'),
            onChanged: (v) => setState(() => d.pairSeparator = v),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            initialValue: d.kvSeparator,
            decoration: const InputDecoration(labelText: 'Key/value separator'),
            onChanged: (v) => setState(() => d.kvSeparator = v),
          ),
        ),
      ],
    ),
  ];
}
