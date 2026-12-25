import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/placeholders.dart';
import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/mqtt_transport.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'message_sheet.dart';
import 'sequences_screen.dart';

/// Opens the publish form in a bottom sheet, optionally pre-filled.
Future<void> showPublishSheet(
  BuildContext context,
  BrokerSession session, {
  String? topic,
  String? payload,
  MqttMessageRecord? fromMessage,
  MqttMessageRecord? replyTo,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: PublishForm(
          session: session,
          initialTopic: topic ?? fromMessage?.topic,
          initialPayload: payload ?? fromMessage?.decoded.text,
          initialMessage: fromMessage,
          replyTo: replyTo,
          compact: true,
          onPublished: () => Navigator.pop(ctx),
        ),
      ),
    ),
  );
}

class PublishTab extends StatefulWidget {
  const PublishTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<PublishTab> createState() => _PublishTabState();
}

class _PublishTabState extends State<PublishTab>
    with AutomaticKeepAliveClientMixin {
  final _form = GlobalKey<PublishFormState>();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CenteredList(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        PublishForm(key: _form, session: widget.session),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: widget.session,
          builder: (context, _) {
            final running = widget.session.runningSequence;
            final count = widget.session.sequences.length;
            return Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(
                  running == null ? Icons.playlist_play : Icons.play_circle,
                ),
                title: const Text('Sequences'),
                subtitle: Text(
                  running != null
                      ? 'Playing "${running.name}"'
                      : count == 0
                      ? 'Publish several messages with pauses in between'
                      : '$count saved',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SequencesScreen(session: widget.session),
                  ),
                ),
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: widget.session,
          builder: (context, _) => _Library(
            session: widget.session,
            onTemplate: (t) => _form.currentState?.loadTemplate(t),
            onMessage: (m) => _form.currentState?.loadMessage(m),
          ),
        ),
      ],
    );
  }
}

/// Composer for a single MQTT message.
class PublishForm extends StatefulWidget {
  const PublishForm({
    super.key,
    required this.session,
    this.initialTopic,
    this.initialPayload,
    this.initialMessage,
    this.replyTo,
    this.compact = false,
    this.onPublished,
  });

  final BrokerSession session;
  final String? initialTopic;
  final String? initialPayload;
  final MqttMessageRecord? initialMessage;

  /// An MQTT 5 request to answer: pre-fills its response topic and
  /// correlation data.
  final MqttMessageRecord? replyTo;
  final bool compact;
  final VoidCallback? onPublished;

  @override
  State<PublishForm> createState() => PublishFormState();
}

class PublishFormState extends State<PublishForm> {
  late final _topic = TextEditingController(text: widget.initialTopic ?? '');
  late final _payload = TextEditingController(
    text: widget.initialPayload ?? '',
  );
  final _contentType = TextEditingController();
  final _responseTopic = TextEditingController();
  final _correlation = TextEditingController();
  final _expiry = TextEditingController();
  final _repeatEvery = TextEditingController(text: '1');
  final _topicFocus = FocusNode();
  final List<(TextEditingController, TextEditingController)> _props = [];

  PayloadEncoding _encoding = PayloadEncoding.text;
  int _qos = 0;
  bool _retain = false;
  bool _showV5 = false;
  String? _topicError;
  String? _payloadError;

  Timer? _repeat;
  int _counter = 0;

  // Request / response state.
  bool _awaitingReply = false;
  MqttMessageRecord? _reply;
  Duration? _replyAfter;
  String? _requestError;

  // Correlation data of the request being answered, kept as raw bytes so
  // binary values survive while the text field is left untouched.
  Uint8List? _replyCorrelation;
  String? _replyCorrelationText;

  BrokerSession get session => widget.session;
  bool get _isV5 => session.profile.version == MqttVersion.v5;

  @override
  void initState() {
    super.initState();
    final reply = widget.replyTo;
    if (reply != null) {
      _topic.text = reply.responseTopic ?? '';
      _replyCorrelation = reply.correlationData;
      _replyCorrelationText = reply.correlationData == null
          ? ''
          : utf8.decode(reply.correlationData!, allowMalformed: true);
      _correlation.text = _replyCorrelationText!;
      _showV5 = true;
    }
    final m = widget.initialMessage;
    if (m != null) {
      _qos = m.qos;
      _retain = m.retain;
      _applyPayload(m);
      _contentType.text = m.contentType ?? '';
      _responseTopic.text = m.responseTopic ?? '';
      for (final e in m.userProperties.entries) {
        _props.add((
          TextEditingController(text: e.key),
          TextEditingController(text: e.value),
        ));
      }
      _showV5 = m.hasProperties;
    } else if (widget.initialPayload != null) {
      final d = PayloadCodec.decode(
        Uint8List.fromList(utf8.encode(widget.initialPayload!)),
      );
      if (d.isJson &&
          widget.initialPayload!.trim().startsWith(RegExp(r'[{\[]'))) {
        _encoding = PayloadEncoding.json;
      }
    }
  }

  @override
  void dispose() {
    _repeat?.cancel();
    _topicFocus.dispose();
    for (final c in [
      _topic,
      _payload,
      _contentType,
      _responseTopic,
      _correlation,
      _expiry,
      _repeatEvery,
    ]) {
      c.dispose();
    }
    for (final p in _props) {
      p.$1.dispose();
      p.$2.dispose();
    }
    super.dispose();
  }

  void loadTemplate(PublishTemplate t) {
    setState(() {
      _topic.text = t.topic;
      _payload.text = t.payload;
      _encoding = PayloadEncoding
          .values[t.encoding.clamp(0, PayloadEncoding.values.length - 1)];
      _qos = t.qos;
      _retain = t.retain;
      _contentType.text = t.contentType ?? '';
      _responseTopic.text = t.responseTopic ?? '';
      final old = List.of(_props);
      _props.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final p in old) {
          p.$1.dispose();
          p.$2.dispose();
        }
      });
      for (final e in t.userProperties.entries) {
        _props.add((
          TextEditingController(text: e.key),
          TextEditingController(text: e.value),
        ));
      }
      _showV5 =
          _isV5 &&
          (t.contentType != null ||
              t.responseTopic != null ||
              t.userProperties.isNotEmpty);
      _topicError = null;
      _payloadError = null;
    });
  }

  void loadMessage(MqttMessageRecord m) {
    setState(() {
      _topic.text = m.topic;
      _qos = m.qos;
      _retain = m.retain;
      _applyPayload(m);
    });
  }

  /// Fills the payload editor from a received message in the best encoding.
  void _applyPayload(MqttMessageRecord m) {
    final d = m.decoded;
    if (d.decoder == 'Sparkplug B' && d.json is Map) {
      final j = d.json as Map;
      _encoding = PayloadEncoding.sparkplug;
      _payload.text = const JsonEncoder.withIndent('  ').convert({
        if (j['seq'] != null) 'seq': j['seq'],
        'metrics': j['metrics'],
      });
    } else if (d.isBinary || d.isStructured) {
      // Structured payloads (CBOR, MessagePack, gzip, custom decoders) are
      // shown decoded, but resending must use the original bytes.
      _encoding = PayloadEncoding.hex;
      _payload.text = PayloadCodec.toHex(m.payload);
    } else {
      _encoding = d.isJson ? PayloadEncoding.json : PayloadEncoding.text;
      _payload.text = d.text ?? '';
    }
  }

  /// Replaces `{{...}}` placeholders so repeated sends can vary.
  final _placeholderState = PlaceholderState();

  String _expand(String input) =>
      Placeholders.expand(input, counter: _counter, state: _placeholderState);

  PublishRequest? _buildRequest() {
    final topic = _topic.text.trim();
    final topicErr = TopicMatcher.validateTopic(topic);
    Uint8List payload;
    String? payloadErr;
    try {
      payload = PayloadCodec.encode(_expand(_payload.text), _encoding);
    } on FormatException catch (e) {
      payloadErr = e.message;
      payload = Uint8List(0);
    }
    setState(() {
      _topicError = topicErr;
      _payloadError = payloadErr;
    });
    if (topicErr != null || payloadErr != null) return null;

    final props = <String, String>{
      for (final p in _props)
        if (p.$1.text.trim().isNotEmpty) p.$1.text.trim(): p.$2.text,
    };
    return PublishRequest(
      topic: topic,
      payload: payload,
      qos: _qos,
      retain: _retain,
      userProperties: _isV5 ? props : const {},
      contentType: _isV5 && _contentType.text.trim().isNotEmpty
          ? _contentType.text.trim()
          : null,
      responseTopic: _isV5 && _responseTopic.text.trim().isNotEmpty
          ? _responseTopic.text.trim()
          : null,
      correlationData: !_isV5 || _correlation.text.isEmpty
          ? null
          : _replyCorrelation != null &&
                _correlation.text == _replyCorrelationText
          ? _replyCorrelation
          : Uint8List.fromList(utf8.encode(_correlation.text)),
      messageExpiryInterval: _isV5 ? int.tryParse(_expiry.text.trim()) : null,
    );
  }

  bool _send({bool quiet = false}) {
    if (!session.isConnected) {
      if (!quiet) showSnack(context, 'Not connected', error: true);
      return false;
    }
    final r = _buildRequest();
    if (r == null) return false;
    try {
      session.publish(r);
      _counter++;
      if (!quiet) {
        showSnack(
          context,
          'Published ${PayloadCodec.formatBytes(r.payload.length)} to ${r.topic}',
        );
      }
      return true;
    } catch (e) {
      showSnack(context, 'Publish failed: $e', error: true);
      return false;
    }
  }

  /// Sends the message as an MQTT 5 request and waits for the reply.
  ///
  /// Fills in a unique response topic and correlation data when empty.
  Future<void> _sendRequest() async {
    if (!session.isConnected) {
      showSnack(context, 'Not connected', error: true);
      return;
    }
    final rand = Random();
    String hex(int n) =>
        List.generate(n, (_) => rand.nextInt(16).toRadixString(16)).join();
    if (_responseTopic.text.trim().isEmpty) {
      _responseTopic.text = 'mqtteye/reply/${hex(8)}';
    }
    if (_correlation.text.isEmpty) _correlation.text = hex(12);
    final r = _buildRequest();
    if (r == null) return;
    setState(() {
      _awaitingReply = true;
      _reply = null;
      _replyAfter = null;
      _requestError = null;
    });
    final sw = Stopwatch()..start();
    try {
      final reply = await session.request(r);
      if (!mounted) return;
      setState(() {
        _reply = reply;
        _replyAfter = sw.elapsed;
      });
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _requestError =
              'No reply on ${r.responseTopic} within 10 s. Is a responder '
              'listening on ${r.topic}?',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _requestError = '$e');
    } finally {
      if (mounted) setState(() => _awaitingReply = false);
    }
  }

  Widget _requestResult(BuildContext context) {
    final theme = Theme.of(context);
    if (_awaitingReply) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Waiting for reply…'),
          ],
        ),
      );
    }
    if (_requestError != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          _requestError!,
          style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.danger),
        ),
      );
    }
    final reply = _reply;
    if (reply == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: AppTheme.success.withValues(alpha: 0.12),
      child: ListTile(
        leading: const Icon(Icons.reply, color: AppTheme.success),
        title: Text(
          'Reply in ${_replyAfter!.inMilliseconds} ms · '
          '${PayloadCodec.formatBytes(reply.size)}',
        ),
        subtitle: Text(
          PayloadCodec.preview(
            PayloadCodec.decode(reply.payload),
            reply.payload,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
        ),
        onTap: () => showMessageSheet(context, session, reply),
      ),
    );
  }

  void _toggleRepeat() {
    if (_repeat != null) {
      setState(() {
        _repeat!.cancel();
        _repeat = null;
      });
      return;
    }
    final secs = double.tryParse(_repeatEvery.text.trim());
    if (secs == null || secs < 0.05) {
      showSnack(context, 'Interval must be at least 0.05 s', error: true);
      return;
    }
    _counter = 0;
    if (!_send(quiet: true)) return;
    setState(() {
      _repeat = Timer.periodic(Duration(milliseconds: (secs * 1000).round()), (
        _,
      ) {
        if (!mounted || !_send(quiet: true)) {
          _repeat?.cancel();
          if (mounted) setState(() => _repeat = null);
        } else {
          setState(() {});
        }
      });
    });
  }

  Future<void> _saveTemplate() async {
    if (_buildRequest() == null) return;
    final name = TextEditingController(text: _topic.text.split('/').last);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => DisposeWith(
        controllers: [name],
        child: AlertDialog(
          title: const Text('Save message'),
          content: TextField(
            controller: name,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    session.saveTemplate(
      PublishTemplate(
        name: name.text.trim(),
        topic: _topic.text.trim(),
        payload: _payload.text,
        encoding: _encoding.index,
        qos: _qos,
        retain: _retain,
        contentType: _contentType.text.trim().isEmpty
            ? null
            : _contentType.text.trim(),
        responseTopic: _responseTopic.text.trim().isEmpty
            ? null
            : _responseTopic.text.trim(),
        userProperties: {
          for (final p in _props)
            if (p.$1.text.trim().isNotEmpty) p.$1.text.trim(): p.$2.text,
        },
      ),
    );
    if (mounted) showSnack(context, 'Saved "${name.text.trim()}"');
  }

  void _formatJson({required bool pretty}) {
    try {
      final v = jsonDecode(_payload.text);
      setState(() {
        _payload.text = pretty
            ? const JsonEncoder.withIndent('  ').convert(v)
            : jsonEncode(v);
        _payloadError = null;
      });
    } on FormatException catch (e) {
      setState(() => _payloadError = 'Invalid JSON: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.compact) ...[
          Text('Publish', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
        ],
        _topicField(context),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<PayloadEncoding>(
                  segments: [
                    for (final e in PayloadEncoding.values)
                      ButtonSegment(value: e, label: Text(e.label)),
                  ],
                  selected: {_encoding},
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  onSelectionChanged: (s) => setState(() {
                    _encoding = s.first;
                    _payloadError = null;
                  }),
                ),
              ),
            ),
            if (_encoding == PayloadEncoding.json ||
                _encoding == PayloadEncoding.sparkplug)
              PopupMenuButton<bool>(
                tooltip: 'Format JSON',
                icon: const Icon(Icons.auto_fix_high_outlined),
                onSelected: (pretty) => _formatJson(pretty: pretty),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: true, child: Text('Pretty print')),
                  PopupMenuItem(value: false, child: Text('Minify')),
                ],
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _payload,
          minLines: widget.compact ? 3 : 5,
          maxLines: 14,
          autocorrect: false,
          enableSuggestions: false,
          style: AppTheme.mono(context, size: 13),
          decoration: InputDecoration(
            labelText: 'Payload',
            alignLabelWithHint: true,
            errorText: _payloadError,
            helperText: Placeholders.help,
            helperMaxLines: 3,
          ),
          onChanged: (_) {
            if (_payloadError != null) setState(() => _payloadError = null);
          },
        ),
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
              selected: {_qos},
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              onSelectionChanged: (s) => setState(() => _qos = s.first),
            ),
            const Spacer(),
            const Text('Retain'),
            Switch(
              value: _retain,
              onChanged: (v) => setState(() => _retain = v),
            ),
          ],
        ),
        if (_isV5) _v5Section(context),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _repeat != null
                    ? null
                    : () {
                        if (_send() && widget.onPublished != null) {
                          widget.onPublished!();
                        }
                      },
                icon: const Icon(Icons.send),
                label: const Text('Publish'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Save to library',
              onPressed: _saveTemplate,
              icon: const Icon(Icons.bookmark_add_outlined),
            ),
          ],
        ),
        if (!widget.compact) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.repeat, size: 18),
              const SizedBox(width: 8),
              const Text('Repeat every'),
              const SizedBox(width: 8),
              SizedBox(
                width: 64,
                child: TextField(
                  controller: _repeatEvery,
                  enabled: _repeat == null,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(suffixText: 's'),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _toggleRepeat,
                icon: Icon(_repeat == null ? Icons.play_arrow : Icons.stop),
                label: Text(
                  _repeat == null ? 'Start' : 'Stop ($_counter sent)',
                ),
                style: _repeat == null
                    ? null
                    : TextButton.styleFrom(foregroundColor: AppTheme.danger),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _topicField(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: _topic,
      focusNode: _topicFocus,
      optionsBuilder: (v) {
        final q = v.text.trim().toLowerCase();
        if (q.isEmpty) return const Iterable<String>.empty();
        return session.tree.allTopicNames
            .where((t) => t.toLowerCase().contains(q) && t != v.text)
            .take(8);
      },
      fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
        controller: controller,
        focusNode: focus,
        autocorrect: false,
        style: AppTheme.mono(context, size: 14),
        decoration: InputDecoration(
          labelText: 'Topic',
          hintText: 'devices/lamp/set',
          errorText: _topicError,
        ),
        onChanged: (_) {
          if (_topicError != null) setState(() => _topicError = null);
        },
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260, maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options)
                  ListTile(
                    dense: true,
                    title: Text(o, style: AppTheme.mono(context, size: 13)),
                    onTap: () => onSelected(o),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _v5Section(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ExpansionTile(
        initiallyExpanded: _showV5,
        onExpansionChanged: (v) => _showV5 = v,
        shape: const Border(),
        title: const Text('MQTT 5 properties'),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _contentType,
                  decoration: const InputDecoration(
                    labelText: 'Content type',
                    hintText: 'application/json',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _expiry,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Expiry (s)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _responseTopic,
            decoration: const InputDecoration(labelText: 'Response topic'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _correlation,
            decoration: const InputDecoration(labelText: 'Correlation data'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _awaitingReply ? null : _sendRequest,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Send request & wait for reply'),
            ),
          ),
          _requestResult(context),
          const SizedBox(height: 8),
          for (final p in _props)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: p.$1,
                      decoration: const InputDecoration(labelText: 'Key'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: p.$2,
                      decoration: const InputDecoration(labelText: 'Value'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() => _props.remove(p));
                      // Dispose once the row has left the tree.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        p.$1.dispose();
                        p.$2.dispose();
                      });
                    },
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(
                () => _props.add((
                  TextEditingController(),
                  TextEditingController(),
                )),
              ),
              icon: const Icon(Icons.add),
              label: const Text('User property'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Saved templates and recently published messages.
class _Library extends StatelessWidget {
  const _Library({
    required this.session,
    required this.onTemplate,
    required this.onMessage,
  });
  final BrokerSession session;
  final void Function(PublishTemplate) onTemplate;
  final void Function(MqttMessageRecord) onMessage;

  @override
  Widget build(BuildContext context) {
    final templates = session.profile.templates;
    final recent = session.published.take(20).toList();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          'Saved messages',
          padding: EdgeInsets.fromLTRB(0, 28, 0, 8),
        ),
        if (templates.isEmpty)
          Text(
            'Tap the bookmark button to save a message for quick reuse.',
            style: theme.textTheme.bodySmall,
          ),
        for (final t in templates)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(t.name),
              subtitle: Text(
                t.topic,
                style: AppTheme.mono(context, size: 12),
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => onTemplate(t),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Send now',
                    icon: const Icon(Icons.send),
                    onPressed: () => _sendTemplate(context, t),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => session.deleteTemplate(t),
                  ),
                ],
              ),
            ),
          ),
        if (recent.isNotEmpty) ...[
          const SectionHeader(
            'Recently published',
            padding: EdgeInsets.fromLTRB(0, 20, 0, 8),
          ),
          for (final m in recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(
                Icons.north_east,
                size: 18,
                color: AppTheme.outgoing,
              ),
              title: Text(
                m.topic,
                style: AppTheme.mono(context, size: 12.5),
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${Fmt.time(m.timestamp)} · ${PayloadCodec.preview(m.decoded, m.payload, maxLength: 60)}',
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => onMessage(m),
            ),
        ],
      ],
    );
  }

  void _sendTemplate(BuildContext context, PublishTemplate t) {
    if (!session.isConnected) {
      showSnack(context, 'Not connected', error: true);
      return;
    }
    try {
      final enc = PayloadEncoding
          .values[t.encoding.clamp(0, PayloadEncoding.values.length - 1)];
      session.publish(
        PublishRequest(
          topic: t.topic,
          payload: PayloadCodec.encode(t.payload, enc),
          qos: t.qos,
          retain: t.retain,
          userProperties: t.userProperties,
          contentType: t.contentType,
          responseTopic: t.responseTopic,
        ),
      );
      showSnack(context, 'Sent "${t.name}"');
    } catch (e) {
      showSnack(context, 'Publish failed: $e', error: true);
    }
  }
}
