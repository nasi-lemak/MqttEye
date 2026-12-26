import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/json_text.dart';
import '../../core/payload_codec.dart';
import '../../core/placeholders.dart';
import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/mqtt_transport.dart';
import '../theme.dart';
import '../../services/session_view.dart';
import 'session_screen.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import 'message_sheet.dart';
import 'sequences_screen.dart';
import '../../l10n/l10n.dart';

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
  );
}

class PublishTab extends StatefulWidget {
  const PublishTab({super.key, required this.session, this.strips});

  /// State of the connection, shown above the send bar so that the button
  /// keeps its place.
  final Widget? strips;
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
    session.removeListener(_sessionChanged);
    _formScroll.dispose();
    super.dispose();
  }

  /// Loading a message replaces what was typed.
  void _offerUndo(BuildContext context) {
    final before = _form.currentState?.replaced;
    if (before == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(l10n.yourTextWasReplaced),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _form.currentState?.loadTemplate(before),
          ),
        ),
      );
  }

  void _loaded() {
    if (_formScroll.hasClients) _formScroll.jumpTo(0);
  }

  late bool _readOnly = session.readOnly;

  @override
  void initState() {
    super.initState();
    session.addListener(_sessionChanged);
  }

  /// Read-only can change while this page is open.
  void _sessionChanged() {
    if (_readOnly != session.readOnly) {
      setState(() => _readOnly = session.readOnly);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (session.isReplay) {
      return EmptyState(
        icon: Icons.history,
        title: l10n.thisIsARecording,
        message: l10n.toPublishItsMessagesOpenRecordings,
      );
    }
    if (_readOnly) {
      return EmptyState(
        icon: Icons.lock_outline,
        title: l10n.readOnlyConnection,
        message: l10n.mqtteyePublishesNothingHereFromAny,
      );
    }
    final library = LiveBuilder(
      listenable: session,
      builder: (context) => _Library(
        session: session,
        onTemplate: (t) {
          _form.currentState?.loadTemplate(t);
          _loaded();
          _offerUndo(context);
        },
        onMessage: (m) {
          _form.currentState?.loadMessage(m);
          _loaded();
          _offerUndo(context);
        },
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final form = PublishForm(
          key: _form,
          session: session,
          scroll: _formScroll,
          below: wide ? null : library,
          strips: widget.strips,
          onWatch: () {
            final sent = _form.currentState?._sent;
            if (sent == null) return;
            final up = sent.topic.lastIndexOf('/');
            session.view.showInStream(
              up > 0 ? sent.topic.substring(0, up) : sent.topic,
              WorkspaceTab.stream,
            );
          },
        );
        if (!wide) return form;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: form),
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
      ? l10n.deleteTheRetainedMessage
      : l10n.publishToAProductionBroker,
  request: r,
  automated: automated,
  danger: r.retain && r.payload.isEmpty
      ? l10n.anEmptyRetainedMessageRemovesThe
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
    this.scroll,
    this.strips,
    this.onWatch,
    this.below,
  });

  final ScrollController? scroll;
  final Widget? strips;

  /// Shows what arrives around the topic that was published to.
  final VoidCallback? onWatch;

  /// Shown under the fields, scrolling with them.
  final Widget? below;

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
  final _topicKey = GlobalKey();
  final _payloadKey = GlobalKey();

  /// Explain the chosen QoS and retain rather than what became of the last
  /// message.
  bool _explain = false;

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
  bool get _isV5 => session.version == MqttVersion.v5;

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

  /// What stood in the form before the last load, or null when that was
  /// nothing worth keeping.
  PublishTemplate? replaced;

  void _remember() {
    replaced = _payload.text.trim().isEmpty || _sent != null
        ? null
        : PublishTemplate(
            name: '',
            topic: _topic.text,
            payload: _payload.text,
            encoding: _encoding.index,
            qos: _qos,
            retain: _retain,
            contentType: _contentType.text,
            responseTopic: _responseTopic.text,
            userProperties: {
              for (final (k, v) in _props)
                if (k.text.isNotEmpty) k.text: v.text,
            },
          );
  }

  void loadTemplate(PublishTemplate t) {
    _remember();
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
    _remember();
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
    if (topicErr == null && payloadErr == null) return r;
    // The button stays on the screen while the field may not.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = (topicErr != null ? _topicKey : _payloadKey).currentContext;
      if (field == null || !field.mounted) return;
      Scrollable.ensureVisible(
        field,
        duration: const Duration(milliseconds: 200),
        // The payload's error is under it.
        alignment: topicErr != null ? 0 : 1,
      );
    });
    return null;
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
        _explain = false;
        _cooldown = Timer(const Duration(milliseconds: 600), () {
          if (mounted) setState(() {});
        });
      });
    } catch (e) {
      showSnack(context, l10n.nothingWasSent(e), error: true);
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
          () => _requestError = l10n.noReplyOnWithin10S(
            r.responseTopic!,
            r.topic,
          ),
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
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(l10n.waitingForReply),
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
          l10n.replyInMs(
            _replyAfter!.inMilliseconds,
            PayloadCodec.formatBytes(reply.size),
          ),
        ),
        subtitle: Text(
          PayloadCodec.preview(
            PayloadCodec.decode(reply.payload),
            reply.payload,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.mono(context, size: 12.5),
        ),
        onTap: () => showMessageSheet(context, session, reply),
      ),
    );
  }

  Future<void> _askRepeat() async {
    if (_buildRequest() == null) return;
    final start = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.repeatTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.repeatExplained),
            if (session.repeating case final running?) ...[
              const SizedBox(height: 8),
              Text(
                l10n.repeatReplaces(running.topic),
                style: Theme.of(ctx).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _repeatEvery,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.repeatEvery,
                suffixText: 's',
              ),
              onSubmitted: (_) => Navigator.pop(ctx, true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.start),
          ),
        ],
      ),
    );
    if (start == true && mounted) await _startRepeat();
  }

  Future<void> _startRepeat() async {
    final secs = double.tryParse(_repeatEvery.text.trim().replaceAll(',', '.'));
    if (secs == null || secs < 0.05) {
      showSnack(context, l10n.theIntervalMustBeAtLeast, error: true);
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
      showSnack(context, l10n.nothingWasSent(e), error: true);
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
          title: Text(l10n.saveMessage),
          content: TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.name),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.save),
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
        title: l10n.replace(label),
        message: l10n.anotherSavedMessageHasThisName,
        confirmLabel: l10n.replace2,
      )) {
        return;
      }
    }
    session.saveTemplate(snapshot);
    if (mounted) showSnack(context, l10n.saved(label));
  }

  void _formatJson({required bool pretty}) {
    try {
      final text = _payload.text;
      jsonDecode(text); // Only to see whether it is valid.
      setState(() {
        // Without decoding, which would round large numbers.
        _payload.text = pretty ? JsonText.pretty(text) : JsonText.minify(text);
        _payloadError = null;
      });
    } on FormatException catch (e) {
      setState(() => _payloadError = l10n.invalidJson(e.message));
    }
  }

  static List<(String, String)> get _placeholders => [
    ('{{timestamp}}', l10n.millisecondsSince1970),
    ('{{unix}}', l10n.secondsSince1970),
    ('{{iso}}', l10n.dateAndTime),
    ('{{counter}}', l10n.countsUpWithEveryMessage),
    ('{{uuid}}', l10n.randomId),
    ('{{random:0:10}}', l10n.randomNumberBetweenAnd10),
    ('{{randomInt:1:6}}', l10n.randomWholeNumber),
    ('{{choice:on|off}}', l10n.oneOfTheseWords),
    ('{{bool}}', l10n.trueOrFalse),
    ('{{sine:60:18:25}}', l10n.waveBetween18And25Every),
    ('{{ramp:30:0:100}}', l10n.climbsFromTo100Every30),
    ('{{walk:50:1:0:100}}', l10n.wandersFrom50InStepsUp),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(l10n.filledInAnewForEveryMessage),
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
    return LayoutBuilder(
      builder: (context, box) {
        // With the keyboard open on a small phone the fields need all the
        // height there is.
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final fixed = box.maxHeight >= 160 + 110 * scale * scale;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              fit: widget.compact ? FlexFit.loose : FlexFit.tight,
              child: SingleChildScrollView(
                controller: widget.scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  widget.compact ? 0 : 12,
                  16,
                  widget.compact ? 12 : 32,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _fields(context),
                        if (!fixed) _sendBar(context),
                        ?widget.below,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.strips case final strips?)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: max(
                    48,
                    (box.maxHeight - 110 * scale * scale) * 0.6,
                  ),
                ),
                child: SingleChildScrollView(child: strips),
              ),
            if (fixed)
              Material(
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: SafeArea(
                  top: false,
                  bottom: widget.compact,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: _sendBar(context),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _fields(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListenableBuilder(
          listenable: session,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The page itself has the broker in its title.
              if (widget.compact)
                Row(
                  children: [
                    StatusDot(state: session.state, size: 8),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        session.isConnected
                            ? l10n.publishTo(session.profile.name)
                            : l10n.isNotConnected(session.profile.name),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              if (widget.compact) ...[
                ConnectionFlags(session: session),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        _topicField(context),
        if (_restoredDraft)
          Row(
            children: [
              Expanded(child: Text(l10n.yourUnsentTextFromBefore)),
              TextButton(
                onPressed: () => setState(() {
                  _payload.text = _opened;
                  _restoredDraft = false;
                }),
                child: Text(l10n.useLatestValue),
              ),
            ],
          ),
        const SizedBox(height: 10),
        TextField(
          key: _payloadKey,
          controller: _payload,
          minLines: widget.compact ? 3 : 5,
          maxLines: 14,
          autocorrect: false,
          enableSuggestions: false,
          style: AppTheme.mono(context, size: 13.5),
          decoration: InputDecoration(
            labelText: l10n.payload,
            alignLabelWithHint: true,
            errorText: _payloadError,
          ),
          onChanged: (_) {
            _saveDraft();
            if (_payloadError != null) setState(() => _payloadError = null);
          },
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            MenuAnchor(
              menuChildren: [
                for (final e in PayloadEncoding.values)
                  MenuItemButton(
                    leadingIcon: Icon(e == _encoding ? Icons.check : null),
                    onPressed: () => setState(() {
                      _encoding = e;
                      _payloadError = null;
                      _saveDraft();
                    }),
                    child: Text(l10n.writeAs(e.label)),
                  ),
              ],
              builder: (context, menu, _) => Tooltip(
                message: l10n.payloadEncoding,
                child: TextButton.icon(
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_drop_down, size: 20),
                  label: Text(_encoding.label),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            if (_encoding == PayloadEncoding.json ||
                _encoding == PayloadEncoding.sparkplug)
              MenuAnchor(
                menuChildren: [
                  MenuItemButton(
                    onPressed: () => _formatJson(pretty: true),
                    child: Text(l10n.prettyPrint),
                  ),
                  MenuItemButton(
                    onPressed: () => _formatJson(pretty: false),
                    child: Text(l10n.minify),
                  ),
                ],
                builder: (context, menu, _) => TextButton(
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  child: Text(l10n.formatShort),
                ),
              ),
            TextButton(
              onPressed: _insertPlaceholder,
              child: Text(l10n.placeholderShort),
            ),
            TextButton(onPressed: _saveTemplate, child: Text(l10n.save)),
            if (!widget.compact)
              TextButton(onPressed: _askRepeat, child: Text(l10n.repeatMenu)),
          ],
        ),
        if (_isV5)
          _v5Section(context)
        else
          Text(
            l10n.propertiesResponseTopicAndRequestsNeed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  /// How it is sent, the button, and what became of the last message: always
  /// in the same place, however long the payload is.
  Widget _sendBar(BuildContext context) {
    final theme = Theme.of(context);
    final cooling = _cooldown?.isActive ?? false;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    void choose(VoidCallback change) => setState(() {
      change();
      _explain = true;
      _saveDraft();
    });
    final Widget says = _sent != null && !_explain
        ? ListenableBuilder(
            listenable: session,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DeliveryStatus(message: _sent!, detailed: true),
                if (widget.onWatch case final watch?)
                  TextButton(
                    onPressed: watch,
                    child: Text(l10n.seeWhatComesBack),
                  ),
              ],
            ),
          )
        : Text(
            '${[l10n.qosSentOnceNeverConfirmed, l10n.qosTheBrokerConfirmsMayArrive, l10n.qosTheBrokerConfirmsArrivesOnce][_qos]}'
            '${_retain ? l10n.retainTheBrokerKeepsItFor : ''}',
            style: small,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('QoS'),
                const SizedBox(width: 8),
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(16) * 3 + 72,
                  child: SegmentedButton<int>(
                    expandedInsets: EdgeInsets.zero,
                    segments: const [
                      ButtonSegment(value: 0, label: Text('0')),
                      ButtonSegment(value: 1, label: Text('1')),
                      ButtonSegment(value: 2, label: Text('2')),
                    ],
                    selected: {_qos},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => choose(() => _qos = s.first),
                  ),
                ),
              ],
            ),
            MergeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.retain),
                  const SizedBox(width: 6),
                  Switch(
                    value: _retain,
                    onChanged: (v) => choose(() => _retain = v),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          // The text grows upwards: the button stays under the finger.
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: says),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: cooling ? null : _send,
              icon: const Icon(Icons.send, size: 18),
              label: Text(l10n.publish),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                // The same red as the word "Production" in the title.
                backgroundColor: session.production
                    ? AppColors.light.danger
                    : null,
                foregroundColor: session.production ? Colors.white : null,
              ),
            ),
          ],
        ),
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
        key: _topicKey,
        controller: controller,
        focusNode: focus,
        autocorrect: false,
        style: AppTheme.mono(context, size: 14),
        decoration: InputDecoration(
          labelText: l10n.topic,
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
    return ExpansionTile(
      initiallyExpanded: _showV5,
      onExpansionChanged: (v) => _showV5 = v,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: EdgeInsets.zero,
      title: Text(l10n.mqttProperties),
      childrenPadding: const EdgeInsets.only(top: 4, bottom: 12),
      children: [
        TextField(
          controller: _contentType,
          decoration: InputDecoration(
            labelText: l10n.contentType,
            hintText: 'application/json',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _expiry,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.expiryInSeconds,
            hintText: l10n.never,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _responseTopic,
          decoration: InputDecoration(labelText: l10n.responseTopic2),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _correlation,
          decoration: InputDecoration(labelText: l10n.correlationData),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _awaitingReply ? null : _sendRequest,
            icon: const Icon(Icons.swap_horiz),
            label: Text(l10n.sendAndWaitForReply),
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
                    decoration: InputDecoration(labelText: l10n.key),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: p.$2,
                    decoration: InputDecoration(labelText: l10n.value),
                  ),
                ),
                IconButton(
                  tooltip: l10n.removeProperty,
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
            label: Text(l10n.userProperty),
          ),
        ),
      ],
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
        SectionHeader(
          l10n.savedMessages2,
          padding: const EdgeInsets.fromLTRB(0, 24, 0, 4),
        ),
        if (templates.isEmpty)
          Text(l10n.savedMessagesEmpty, style: theme.textTheme.bodySmall),
        for (final t in templates)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.name),
            subtitle: Text(
              '${t.topic}${t.retain ? l10n.retained : ''}\n'
              // One tap sends it, so it has to say what that is.
              '${t.payload.trim().isEmpty ? l10n.emptyPlaceholder : t.payload.trim().replaceAll(RegExp(r'\s+'), ' ')}',
              style: AppTheme.mono(context, size: 12),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => onTemplate(t),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.sendNow,
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => _sendTemplate(context, t),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) =>
                      v == 'load' ? onTemplate(t) : _delete(context, t),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'load',
                      child: Text(l10n.openInTheForm),
                    ),
                    PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                  ],
                ),
              ],
            ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.sequences),
          subtitle: Text(
            session.runningSequence != null
                ? l10n.playing(session.runningSequence!.name)
                : session.sequences.isEmpty
                ? l10n.publishSeveralMessagesWithPausesIn
                : l10n.saved2(session.sequences.length),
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
          SectionHeader(
            l10n.publishedThisSession,
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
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
        '${m.decoded.isEmpty ? l10n.emptyPlaceholder : PayloadCodec.fields(m.decoded)?.map((f) => '${f.$1} ${f.$2}').join('  ') ?? PayloadCodec.preview(m.decoded, m.payload, maxLength: 60)}',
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
          content: Text(l10n.deleted(t.name)),
          action: SnackBarAction(
            label: l10n.undo,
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
        showSnack(context, l10n.nothingWasSent(e), error: true);
      }
    }
  }
}
