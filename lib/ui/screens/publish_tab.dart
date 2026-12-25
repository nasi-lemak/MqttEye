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
import '../../services/session_view.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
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

  /// Offer text typed here earlier and not sent.
  bool keepDraft = false,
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
          draftKey: keepDraft ? topic : null,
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

class _PublishTabState extends State<PublishTab> {
  final _form = GlobalKey<PublishFormState>();
  final _formScroll = ScrollController();

  BrokerSession get session => widget.session;

  @override
  void dispose() {
    _formScroll.dispose();
    super.dispose();
  }

  void _loaded() {
    if (_formScroll.hasClients) _formScroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    if (session.isReplay) {
      return const EmptyState(
        icon: Icons.history,
        title: 'This is a recording',
        message:
            'To publish its messages, open Recordings from the list of '
            'connections and choose "Replay to a broker".',
      );
    }
    if (session.profile.readOnly) {
      return const EmptyState(
        icon: Icons.lock_outline,
        title: 'Read-only connection',
        message:
            'MqttEye publishes nothing here, from any screen. You can change '
            'this under Edit connection.',
      );
    }
    final form = PublishForm(key: _form, session: session);
    final library = LiveBuilder(
      listenable: session,
      builder: (context) => _Library(
        session: session,
        onTemplate: (t) {
          _form.currentState?.loadTemplate(t);
          _loaded();
        },
        onMessage: (m) {
          _form.currentState?.loadMessage(m);
          _loaded();
        },
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  controller: _formScroll,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: form,
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 2,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  child: library,
                ),
              ),
            ],
          );
        }
        return SingleChildScrollView(
          controller: _formScroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [form, library],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The request a saved message stands for, with placeholders filled in.
PublishRequest buildPublish(
  PublishTemplate t, {
  int counter = 0,
  PlaceholderState? state,
  Uint8List? correlationData,
  int? expiry,
}) => PublishRequest(
  topic: t.topic,
  payload: PayloadCodec.encode(
    Placeholders.expand(t.payload, counter: counter, state: state),
    PayloadEncoding.values[t.encoding.clamp(
      0,
      PayloadEncoding.values.length - 1,
    )],
  ),
  qos: t.qos,
  retain: t.retain,
  userProperties: t.userProperties,
  contentType: t.contentType,
  responseTopic: t.responseTopic,
  correlationData: correlationData,
  messageExpiryInterval: expiry,
);

/// Asks what has to be asked before sending [r] (see [mayPublish]); an empty
/// retained message always counts as a delete.
Future<bool> _mayPublishRequest(
  BuildContext context,
  BrokerSession session,
  PublishRequest r, {
  bool automated = false,
}) => mayPublish(
  context,
  session,
  action: r.retain && r.payload.isEmpty
      ? 'Delete the retained message?'
      : 'Publish to a production broker?',
  request: r,
  automated: automated,
  danger: r.retain && r.payload.isEmpty
      ? 'An empty retained message removes the value the broker has stored '
            'for this topic, for everyone.'
      : null,
);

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
    this.draftKey,
  });

  /// Where a sheet keeps text that was typed but not sent.
  final String? draftKey;

  final BrokerSession session;
  final String? initialTopic;
  final String? initialPayload;
  final MqttMessageRecord? initialMessage;

  /// An MQTT 5 request to answer: pre-fills its response topic and
  /// correlation data.
  final MqttMessageRecord? replyTo;

  /// Shown in a sheet: no repeating, and nothing is kept as a draft.
  final bool compact;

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

  /// The last message sent from this form, to show what became of it.
  MqttMessageRecord? _sent;
  int _counter = 0;

  /// Ignores a second tap on Publish right after the first.
  Timer? _cooldown;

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

  /// What is typed, kept with the session (not for sheets).
  PublishDraft? get _draft => widget.compact ? null : session.view.draft;

  /// The payload a sheet opened with, to tell whether something was typed.
  String _opened = '';
  bool _restoredDraft = false;

  void _restoreSheetDraft() {
    _opened = _payload.text;
    final d = session.view.sheetDrafts[widget.draftKey];
    if (d == null) return;
    _payload.text = d.payload;
    _encoding = PayloadEncoding.values[d.encoding];
    _qos = d.qos;
    _retain = d.retain;
    _restoredDraft = true;
  }

  void _keepSheetDraft() {
    final key = widget.draftKey;
    if (key == null) return;
    if (_sent != null || _payload.text == _opened || _payload.text.isEmpty) {
      session.view.sheetDrafts.remove(key);
      return;
    }
    session.view.sheetDrafts[key] = PublishDraft()
      ..payload = _payload.text
      ..encoding = _encoding.index
      ..qos = _qos
      ..retain = _retain;
  }

  void _restoreDraft() {
    final d = _draft;
    if (d == null) return;
    _topic.text = d.topic;
    _payload.text = d.payload;
    _encoding = PayloadEncoding.values[d.encoding];
    _qos = d.qos;
    _retain = d.retain;
    _contentType.text = d.contentType;
    _responseTopic.text = d.responseTopic;
    _correlation.text = d.correlation;
    _expiry.text = d.expiry;
    for (final (k, v) in d.properties) {
      _props.add((
        TextEditingController(text: k),
        TextEditingController(text: v),
      ));
    }
    _showV5 =
        d.contentType.isNotEmpty ||
        d.responseTopic.isNotEmpty ||
        d.properties.isNotEmpty;
  }

  void _saveDraft() {
    final d = _draft;
    if (d == null) return;
    d
      ..topic = _topic.text
      ..payload = _payload.text
      ..encoding = _encoding.index
      ..qos = _qos
      ..retain = _retain
      ..contentType = _contentType.text
      ..responseTopic = _responseTopic.text
      ..correlation = _correlation.text
      ..expiry = _expiry.text
      ..properties = [for (final p in _props) (p.$1.text, p.$2.text)];
  }

  @override
  void initState() {
    super.initState();
    _restoreDraft();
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
    if (widget.draftKey != null) _restoreSheetDraft();
  }

  @override
  void dispose() {
    _saveDraft();
    _keepSheetDraft();
    _cooldown?.cancel();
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
      _sent = null;
    });
    _saveDraft();
  }

  void loadMessage(MqttMessageRecord m) {
    setState(() {
      _topic.text = m.topic;
      _qos = m.qos;
      _retain = m.retain;
      _applyPayload(m);
      _sent = null;
    });
    _saveDraft();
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

  final _placeholderState = PlaceholderState();

  /// The form as it is now, before placeholders are filled in.
  PublishTemplate _snapshot([String name = '']) => PublishTemplate(
    name: name,
    topic: _topic.text.trim(),
    payload: _payload.text,
    encoding: _encoding.index,
    qos: _qos,
    retain: _retain,
    contentType: _isV5 && _contentType.text.trim().isNotEmpty
        ? _contentType.text.trim()
        : null,
    responseTopic: _isV5 && _responseTopic.text.trim().isNotEmpty
        ? _responseTopic.text.trim()
        : null,
    userProperties: {
      if (_isV5)
        for (final p in _props)
          if (p.$1.text.trim().isNotEmpty) p.$1.text.trim(): p.$2.text,
    },
  );

  Uint8List? get _correlationBytes => !_isV5 || _correlation.text.isEmpty
      ? null
      : _replyCorrelation != null && _correlation.text == _replyCorrelationText
      ? _replyCorrelation
      : Uint8List.fromList(utf8.encode(_correlation.text));

  int? get _expirySeconds => _isV5 ? int.tryParse(_expiry.text.trim()) : null;

  /// The request to send now, or null after marking what is wrong.
  PublishRequest? _buildRequest() {
    final topicErr = TopicMatcher.validateTopic(_topic.text.trim());
    PublishRequest? r;
    String? payloadErr;
    try {
      r = buildPublish(
        _snapshot(),
        counter: _counter,
        state: _placeholderState,
        correlationData: _correlationBytes,
        expiry: _expirySeconds,
      );
    } on FormatException catch (e) {
      payloadErr = e.message;
    }
    setState(() {
      _topicError = topicErr;
      _payloadError = payloadErr;
    });
    return topicErr != null || payloadErr != null ? null : r;
  }

  Future<void> _send() async {
    if (_cooldown?.isActive ?? false) return;
    final r = _buildRequest();
    if (r == null) return;
    if (!await _mayPublishRequest(context, session, r) || !mounted) return;
    try {
      final rec = session.publish(r, confirmed: true);
      _counter++;
      setState(() {
        _sent = rec;
        _cooldown = Timer(const Duration(milliseconds: 600), () {
          if (mounted) setState(() {});
        });
      });
    } catch (e) {
      showSnack(context, 'Nothing was sent: $e', error: true);
    }
  }

  /// Sends the message as an MQTT 5 request and waits for the reply.
  ///
  /// Fills in a unique response topic and correlation data when empty.
  Future<void> _sendRequest() async {
    final rand = Random();
    String hex(int n) =>
        List.generate(n, (_) => rand.nextInt(16).toRadixString(16)).join();
    if (_responseTopic.text.trim().isEmpty) {
      _responseTopic.text = 'mqtteye/reply/${hex(8)}';
    }
    if (_correlation.text.isEmpty) _correlation.text = hex(12);
    final r = _buildRequest();
    if (r == null) return;
    if (!await _mayPublishRequest(context, session, r) || !mounted) return;
    setState(() {
      _awaitingReply = true;
      _reply = null;
      _replyAfter = null;
      _requestError = null;
    });
    final sw = Stopwatch()..start();
    try {
      final reply = await session.request(r, confirmed: true);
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
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.colors.danger,
          ),
        ),
      );
    }
    final reply = _reply;
    if (reply == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: context.colors.success.withValues(alpha: 0.12),
      child: ListTile(
        leading: Icon(Icons.reply, color: context.colors.success),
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

  Future<void> _startRepeat() async {
    final secs = double.tryParse(_repeatEvery.text.trim().replaceAll(',', '.'));
    if (secs == null || secs < 0.05) {
      showSnack(context, 'The interval must be at least 0.05 s', error: true);
      return;
    }
    final first = _buildRequest();
    if (first == null) return;
    if (!await _mayPublishRequest(context, session, first, automated: true) ||
        !mounted) {
      return;
    }
    // Everything is taken from the form now: later edits must not leak into
    // messages that are already going out.
    final t = _snapshot();
    final correlation = _correlationBytes;
    final expiry = _expirySeconds;
    final state = PlaceholderState();
    try {
      session.startRepeat(
        (n) => buildPublish(
          t,
          counter: n,
          state: state,
          correlationData: correlation,
          expiry: expiry,
        ),
        Duration(milliseconds: (secs * 1000).round()),
        confirmed: true,
      );
      setState(() => _sent = null);
    } catch (e) {
      showSnack(context, 'Nothing was sent: $e', error: true);
    }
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
    final label = name.text.trim();
    final snapshot = _snapshot(label);
    if (session.profile.templates.any((t) => t.name == label)) {
      if (!mounted) return;
      if (!await confirm(
        context,
        title: 'Replace "$label"?',
        message: 'Another saved message has this name.',
        confirmLabel: 'Replace',
      )) {
        return;
      }
    }
    session.saveTemplate(snapshot);
    if (mounted) showSnack(context, 'Saved "$label"');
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

  static const _placeholders = [
    ('{{timestamp}}', 'Milliseconds since 1970'),
    ('{{unix}}', 'Seconds since 1970'),
    ('{{iso}}', 'Date and time'),
    ('{{counter}}', 'Counts up with every message'),
    ('{{uuid}}', 'Random ID'),
    ('{{random:0:10}}', 'Random number between 0 and 10'),
    ('{{randomInt:1:6}}', 'Random whole number'),
    ('{{choice:on|off}}', 'One of these words'),
    ('{{bool}}', 'true or false'),
    ('{{sine:60:18:25}}', 'Wave between 18 and 25 every 60 s'),
    ('{{ramp:30:0:100}}', 'Climbs from 0 to 100 every 30 s'),
    ('{{walk:50:1:0:100}}', 'Wanders from 50 in steps up to 1'),
  ];

  Future<void> _insertPlaceholder() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Filled in anew for every message sent, handy with Repeat.',
              ),
            ),
            for (final (code, what) in _placeholders)
              ListTile(
                title: Text(code, style: AppTheme.mono(ctx, size: 14)),
                subtitle: Text(what),
                onTap: () => Navigator.pop(ctx, code),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final sel = _payload.selection;
    final text = _payload.text;
    final at = sel.isValid ? sel : TextSelection.collapsed(offset: text.length);
    _payload.value = TextEditingValue(
      text: text.replaceRange(at.start, at.end, picked),
      selection: TextSelection.collapsed(offset: at.start + picked.length),
    );
    _saveDraft();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cooling = _cooldown?.isActive ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListenableBuilder(
          listenable: session,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusDot(state: session.state, size: 8),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        session.isConnected
                            ? 'Publish to ${session.profile.name}'
                            : '${session.profile.name} is not connected',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                ConnectionFlags(session: session),
              ],
            ),
          ),
        ),
        _topicField(context),
        if (_restoredDraft)
          Row(
            children: [
              const Expanded(child: Text('Your unsent text from before.')),
              TextButton(
                onPressed: () => setState(() {
                  _payload.text = _opened;
                  _restoredDraft = false;
                }),
                child: const Text('Use latest value'),
              ),
            ],
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _payload,
          minLines: widget.compact ? 3 : 5,
          maxLines: 14,
          autocorrect: false,
          enableSuggestions: false,
          style: AppTheme.mono(context, size: 13.5),
          decoration: InputDecoration(
            labelText: 'Payload',
            alignLabelWithHint: true,
            errorText: _payloadError,
          ),
          onChanged: (_) {
            _saveDraft();
            if (_payloadError != null) setState(() => _payloadError = null);
          },
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: DropdownButton<PayloadEncoding>(
                  value: _encoding,
                  isExpanded: false,
                  underline: const SizedBox.shrink(),
                  style: theme.textTheme.bodyMedium,
                  items: [
                    for (final e in PayloadEncoding.values)
                      DropdownMenuItem(
                        value: e,
                        child: Text('Write as ${e.label}'),
                      ),
                  ],
                  onChanged: (e) => setState(() {
                    _encoding = e!;
                    _payloadError = null;
                    _saveDraft();
                  }),
                ),
              ),
            ),
            if (_encoding == PayloadEncoding.json ||
                _encoding == PayloadEncoding.sparkplug)
              PopupMenuButton<bool>(
                tooltip: 'Format JSON',
                icon: const Icon(Icons.format_align_left),
                onSelected: (pretty) => _formatJson(pretty: pretty),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: true, child: Text('Pretty print')),
                  PopupMenuItem(value: false, child: Text('Minify')),
                ],
              ),
            IconButton(
              tooltip: 'Insert placeholder',
              icon: const Icon(Icons.data_object),
              onPressed: _insertPlaceholder,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 4,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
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
                  onSelectionChanged: (s) => setState(() {
                    _qos = s.first;
                    _saveDraft();
                  }),
                ),
              ],
            ),
            MergeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Retain'),
                  Switch(
                    value: _retain,
                    onChanged: (v) => setState(() {
                      _retain = v;
                      _saveDraft();
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
        Text(
          '${const ['QoS 0: sent once, never confirmed.', 'QoS 1: the broker confirms; may arrive twice.', 'QoS 2: the broker confirms; arrives once.'][_qos]}'
          '${_retain ? ' Retain: the broker keeps it for new subscribers.' : ''}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_isV5)
          _v5Section(context)
        else
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Properties, response topic and requests need MQTT 5. This '
              'connection uses MQTT 3.1.1; the version is in its settings.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: cooling ? null : _send,
                icon: const Icon(Icons.send, size: 18),
                label: const Text('Publish'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Save this message',
              onPressed: _saveTemplate,
              icon: const Icon(Icons.bookmark_add_outlined),
            ),
          ],
        ),
        if (_sent case final sent?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DeliveryStatus(message: sent, detailed: true),
                  Padding(
                    padding: const EdgeInsets.only(left: 24, top: 2),
                    child: Text(
                      '${Fmt.time(sent.timestamp)} · ${sent.topic} · '
                      '${PayloadCodec.formatBytes(sent.size)}',
                      style: AppTheme.mono(
                        context,
                        size: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (!widget.compact) ...[
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: session,
            builder: (context, _) => _repeatRow(context),
          ),
        ],
      ],
    );
  }

  Widget _repeatRow(BuildContext context) {
    final theme = Theme.of(context);
    final job = session.repeating;
    if (job != null) {
      return Row(
        children: [
          Icon(Icons.repeat, size: 18, color: context.colors.outgoing),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Repeating every ${Fmt.interval(job.every)}, '
                  '${job.sent} sent',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  '${job.topic}. Edits above are not picked up.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: session.stopRepeat,
            icon: const Icon(Icons.stop, size: 18),
            label: const Text('Stop'),
          ),
        ],
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        const Text('Repeat every'),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.textScalerOf(context).scale(76),
          ),
          child: TextField(
            controller: _repeatEvery,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(suffixText: 's'),
          ),
        ),
        TextButton(onPressed: _startRepeat, child: const Text('Start')),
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
          _saveDraft();
          if (_topicError != null) setState(() => _topicError = null);
        },
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(Corner.control),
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
          TextField(
            controller: _contentType,
            decoration: const InputDecoration(
              labelText: 'Content type',
              hintText: 'application/json',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _expiry,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Expiry in seconds',
              hintText: 'Never',
            ),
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
              label: const Text('Send and wait for reply'),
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
                    tooltip: 'Remove property',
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
          padding: EdgeInsets.fromLTRB(0, 24, 0, 4),
        ),
        if (templates.isEmpty)
          Text(
            'Save a message with the bookmark button to send it again later.',
            style: theme.textTheme.bodySmall,
          ),
        for (final t in templates)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.name),
            subtitle: Text(
              '${t.topic}${t.retain ? ' · retained' : ''}',
              style: AppTheme.mono(context, size: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => onTemplate(t),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Send now',
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => _sendTemplate(context, t),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) =>
                      v == 'load' ? onTemplate(t) : _delete(context, t),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'load',
                      child: Text('Open in the form'),
                    ),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sequences'),
          subtitle: Text(
            session.runningSequence != null
                ? 'Playing "${session.runningSequence!.name}"'
                : session.sequences.isEmpty
                ? 'Publish several messages with pauses in between'
                : '${session.sequences.length} saved',
          ),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SequencesScreen(session: session),
            ),
          ),
        ),
        if (recent.isNotEmpty) ...[
          const SectionHeader(
            'Published this session',
            padding: EdgeInsets.fromLTRB(0, 16, 0, 4),
          ),
          for (final m in recent) _recent(context, m),
        ],
      ],
    );
  }

  Widget _recent(BuildContext context, MqttMessageRecord m) {
    final d = describeDelivery(m);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        m.topic,
        style: AppTheme.mono(context, size: 13),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${Fmt.time(m.timestamp, millis: false)} · '
        '${m.decoded.isEmpty ? '(empty)' : PayloadCodec.preview(m.decoded, m.payload, maxLength: 60)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Tooltip(
        message: d.label,
        child: Icon(d.icon, size: 18, color: deliveryColor(context, m)),
      ),
      onTap: () => onMessage(m),
    );
  }

  void _delete(BuildContext context, PublishTemplate t) {
    session.deleteTemplate(t);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text('Deleted "${t.name}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => session.saveTemplate(t),
          ),
        ),
      );
  }

  Future<void> _sendTemplate(BuildContext context, PublishTemplate t) async {
    try {
      final r = buildPublish(t);
      if (!await _mayPublishRequest(context, session, r) || !context.mounted) {
        return;
      }
      final rec = session.publish(r, confirmed: true);
      showDeliverySnack(context, session, rec);
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Nothing was sent: $e', error: true);
      }
    }
  }
}
