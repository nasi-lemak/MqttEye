import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/payload_codec.dart';
import '../core/placeholders.dart';
import '../core/reply_template.dart';
import '../core/session_stats.dart';
import '../core/sparkplug.dart';
import '../core/topic_matcher.dart';
import '../core/topic_tree.dart';
import '../models/connection_profile.dart';
import '../models/alert_rule.dart';
import '../models/custom_decoder.dart';
import '../models/dashboard.dart';
import '../models/mqtt_message.dart';
import '../models/payload_check.dart';
import '../models/publish_sequence.dart';
import '../models/responder_rule.dart';
import 'mqtt_transport.dart';
import 'recorder.dart';

enum SessionState { disconnected, connecting, connected, reconnecting }

enum SubscriptionStatus { inactive, pending, active, failed }

enum EventLevel { info, success, warning, error }

/// An entry in the session's connection log.
class SessionEvent {
  SessionEvent(this.level, this.message) : time = DateTime.now();
  final DateTime time;
  final EventLevel level;
  final String message;
}

typedef TransportFactory = MqttTransport Function(ConnectionProfile profile);

/// A live (or idle) connection to one broker, holding everything the UI
/// shows: the topic tree, message stream, subscriptions and statistics.
class BrokerSession extends ChangeNotifier {
  BrokerSession({
    required this._profile,
    int historyPerTopic = 200,
    this._chartHistory = Duration.zero,
    this._streamLimit = 5000,
    this.onProfileChanged,
    this.isReplay = false,
    TransportFactory? transportFactory,
  }) : tree = TopicTree(maxHistoryPerTopic: historyPerTopic),
       _transportFactory = transportFactory ?? MqttTransport.forProfile {
    _syncLongHistory();
  }

  Duration _chartHistory;

  /// How much history dashboard topics keep (and save across restarts).
  Duration get chartHistory => _chartHistory;
  set chartHistory(Duration d) {
    _chartHistory = d;
    _syncLongHistory();
  }

  /// Topics whose history the dashboard shows (values, gauges, charts).
  Set<String> get dashboardTopics => {
    for (final t in _profile.dashboard)
      if (t.type == TileType.chart ||
          t.type == TileType.value ||
          t.type == TileType.gauge)
        for (final s in t.allSeries) s.topic,
  };

  void _syncLongHistory() =>
      tree.setLongHistory(dashboardTopics, _chartHistory);

  ConnectionProfile _profile;
  ConnectionProfile get profile => _profile;

  /// Replaces the profile (after it was edited). Takes effect on the next
  /// connect for connection parameters.
  set profile(ConnectionProfile p) {
    _profile = p;
    _syncLongHistory();
    notifyListeners();
  }

  /// Called whenever this session mutates its profile (subscriptions, pins,
  /// templates) so the change can be persisted.
  final void Function(ConnectionProfile profile)? onProfileChanged;

  /// Offline session showing a recording (no broker connection).
  final bool isReplay;
  final TransportFactory _transportFactory;

  final TopicTree tree;
  final SessionStats stats = SessionStats();
  final ListQueue<MqttMessageRecord> _stream = ListQueue();
  final ListQueue<SessionEvent> _events = ListQueue();
  final Map<String, SubscriptionStatus> _subStatus = {};
  final ListQueue<MqttMessageRecord> _published = ListQueue();

  int _streamLimit;
  int get streamLimit => _streamLimit;
  set streamLimit(int v) {
    _streamLimit = v;
    _trimStream();
  }

  MqttTransport? _transport;
  StreamSubscription<IncomingMessage>? _messageSub;
  SessionState _state = SessionState.disconnected;
  String? _error;
  String? _connectedClientId;
  int _seq = 0;
  int _connectGeneration = 0;

  Timer? _notifyTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  DateTime? _nextReconnectAt;
  bool _disposed = false;

  SessionState get state => _state;
  bool get isConnected => _state == SessionState.connected;
  bool get isBusy =>
      _state == SessionState.connecting || _state == SessionState.reconnecting;
  String? get error => _error;
  String? get connectedClientId => _connectedClientId;
  DateTime? get nextReconnectAt => _nextReconnectAt;

  /// Live message stream, oldest first.
  Iterable<MqttMessageRecord> get stream => _stream;
  int get streamLength => _stream.length;

  /// Connection log, oldest first.
  Iterable<SessionEvent> get events => _events;

  /// Recently published messages, newest first.
  Iterable<MqttMessageRecord> get published => _published;

  SubscriptionStatus subscriptionStatus(String filter) =>
      _subStatus[filter] ?? SubscriptionStatus.inactive;

  // ---------------------------------------------------------------------------
  // Connection lifecycle
  // ---------------------------------------------------------------------------

  Future<void> connect() async {
    if (_state == SessionState.connecting || _state == SessionState.connected) {
      return;
    }
    _cancelReconnect();
    await _open(isReconnect: false);
  }

  /// Skips the reconnect back-off and tries immediately.
  Future<void> reconnectNow() async {
    if (_state != SessionState.reconnecting) return;
    _cancelReconnect();
    await _open(isReconnect: true);
  }

  Future<void> _open({required bool isReconnect}) async {
    final generation = ++_connectGeneration;
    _state = isReconnect ? SessionState.reconnecting : SessionState.connecting;
    _error = null;
    _nextReconnectAt = null;
    _closeTransport();
    notifyListeners();

    final p = _profile;
    final clientId = p.effectiveClientId();
    _log(
      EventLevel.info,
      '${isReconnect ? 'Reconnecting' : 'Connecting'} to ${p.uri} as "$clientId" (MQTT ${p.version.label})',
    );

    final t = _transportFactory(p);
    _transport = t;
    t.onConnectionLost = (reason) => _onLost(t, reason);
    t.onSubscribeResult = _onSubscribeResult;
    t.onPingLatency = (ms) {
      stats.latencyMs = ms;
      _markDirty();
    };
    _messageSub = t.messages.listen(_onMessage);

    try {
      await t.connect(clientId);
    } catch (e) {
      if (generation != _connectGeneration || _disposed) return;
      _closeTransport();
      final msg = MqttTransport.describeError(e);
      _error = msg;
      _log(EventLevel.error, msg);
      if (isReconnect && p.autoReconnect) {
        _scheduleReconnect();
      } else {
        _state = SessionState.disconnected;
      }
      notifyListeners();
      return;
    }
    if (generation != _connectGeneration || _disposed) {
      t.dispose();
      return;
    }

    _state = SessionState.connected;
    _connectedClientId = clientId;
    _reconnectAttempt = 0;
    stats.connectedAt = DateTime.now();
    if (isReconnect) stats.reconnects++;
    _log(EventLevel.success, 'Connected');
    p.lastConnected = DateTime.now();
    onProfileChanged?.call(p);

    _subStatus.clear();
    for (final s in p.subscriptions.where((s) => s.enabled)) {
      _subscribe(s);
    }
    notifyListeners();
  }

  void _onLost(MqttTransport t, String reason) {
    if (!identical(t, _transport) || _disposed) return;
    _log(EventLevel.warning, reason);
    _closeTransport();
    stats.connectedAt = null;
    stats.latencyMs = null;
    _markSubscriptionsInactive();
    if (_profile.autoReconnect) {
      _scheduleReconnect();
    } else {
      _state = SessionState.disconnected;
      _error = reason;
    }
    notifyListeners();
  }

  void _scheduleReconnect() {
    _state = SessionState.reconnecting;
    // 1, 2, 4, 8, 16, then 30 s (no pow: it overflows after ~63 tries).
    final delay = _reconnectAttempt >= 5 ? 30 : 1 << _reconnectAttempt;
    _reconnectAttempt++;
    _nextReconnectAt = DateTime.now().add(Duration(seconds: delay));
    _log(EventLevel.info, 'Reconnecting in ${delay}s');
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delay), () {
      _reconnectTimer = null;
      if (_state == SessionState.reconnecting && !_disposed) {
        _open(isReconnect: true);
      }
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _nextReconnectAt = null;
  }

  Future<void> disconnect() async {
    _connectGeneration++;
    _cancelReconnect();
    _reconnectAttempt = 0;
    final wasActive = _state != SessionState.disconnected;
    _closeTransport();
    _state = SessionState.disconnected;
    _error = null;
    stats.connectedAt = null;
    stats.latencyMs = null;
    _markSubscriptionsInactive();
    if (wasActive) _log(EventLevel.info, 'Disconnected');
    notifyListeners();
  }

  void _closeTransport() {
    _messageSub?.cancel();
    _messageSub = null;
    final t = _transport;
    _transport = null;
    if (t != null) {
      t.onConnectionLost = null;
      t.dispose();
    }
  }

  void _markSubscriptionsInactive() {
    for (final k in _subStatus.keys.toList()) {
      _subStatus[k] = SubscriptionStatus.inactive;
    }
  }

  // ---------------------------------------------------------------------------
  // Messages
  // ---------------------------------------------------------------------------

  void _onMessage(IncomingMessage m) {
    final now = DateTime.now();
    final rec = MqttMessageRecord(
      id: ++_seq,
      topic: m.topic,
      payload: m.payload,
      qos: m.qos,
      retain: m.retain,
      duplicate: m.duplicate,
      timestamp: now,
      userProperties: m.userProperties,
      contentType: m.contentType,
      responseTopic: m.responseTopic,
      correlationData: m.correlationData,
      messageExpiryInterval: m.messageExpiryInterval,
      payloadFormatUtf8: m.payloadFormatUtf8,
    );
    ingest(rec);
  }

  /// Adds a received message to the tree, stream and statistics.
  @visibleForTesting
  void ingest(MqttMessageRecord rec) {
    if (_requests.isNotEmpty) _matchResponse(rec);
    _decodeSparkplug(rec);
    _applyDecoders(rec);
    if (!_loadingRecording) _checkAlerts(rec);
    if (_profile.checks.isNotEmpty && !_loadingRecording) _runChecks(rec);
    final previous = _profile.responders.isEmpty
        ? null
        : tree.find(rec.topic)?.last;
    _record(rec);
    stats.recordIncoming(rec.size, rec.timestamp);
    tree.add(rec);
    _stream.addLast(rec);
    _trimStream();
    _markDirty();
    if (_profile.responders.isNotEmpty && !_loadingRecording && !isReplay) {
      _runResponders(rec, previous);
    }
  }

  // Payload checks ------------------------------------------------------------

  List<PayloadCheck> get checks => _profile.checks;

  /// Per check: messages checked and failed in this session.
  final Map<String, (int checked, int failed)> checkStats = {};

  /// Latest problems per topic (cleared when a later message passes).
  final Map<String, CheckFailure> checkFailures = {};
  final ListQueue<CheckFailure> _checkLog = ListQueue();
  Iterable<CheckFailure> get checkLog => _checkLog;

  void saveCheck(PayloadCheck c) {
    final i = _profile.checks.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      _profile.checks[i] = c;
    } else {
      _profile.checks.add(c);
    }
    checkStats.remove(c.id);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeCheck(String id) {
    _profile.checks.removeWhere((c) => c.id == id);
    checkStats.remove(id);
    checkFailures.removeWhere((_, f) => f.check.id == id);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void clearCheckLog() {
    _checkLog.clear();
    checkFailures.clear();
    checkStats.clear();
    notifyListeners();
  }

  void _runChecks(MqttMessageRecord rec) {
    var failedAny = false;
    for (final c in _profile.checks) {
      if (!c.appliesTo(rec)) continue;
      final problems = c.problems(rec);
      final (checked, failed) = checkStats[c.id] ?? (0, 0);
      checkStats[c.id] = (checked + 1, failed + (problems.isEmpty ? 0 : 1));
      if (problems.isEmpty) continue;
      failedAny = true;
      final f = CheckFailure(c, rec.topic, problems, rec.timestamp);
      checkFailures[rec.topic] = f;
      _checkLog.addFirst(f);
      while (_checkLog.length > 300) {
        _checkLog.removeLast();
      }
      if (c.notify) _alertForCheck(f, rec);
    }
    if (!failedAny) checkFailures.remove(rec.topic);
  }

  void _alertForCheck(CheckFailure f, MqttMessageRecord rec) {
    final key = 'check|${f.check.id}|${rec.topic}';
    final last = _lastAlert[key];
    if (last != null && rec.timestamp.difference(last).inSeconds < 60) return;
    _lastAlert[key] = rec.timestamp;
    final event = AlertEvent(
      rule: AlertRule(
        id: 'check-${f.check.id}',
        name: 'Check failed: ${f.check.displayName}',
        topicFilter: f.check.topicFilter,
        condition: AlertCondition.any,
      ),
      topic: rec.topic,
      topicLabel: label(rec.topic),
      value: f.problems.join('; '),
      time: rec.timestamp,
      connection: _profile.name,
      profileId: _profile.id,
    );
    _alertLog.addFirst(event);
    while (_alertLog.length > 200) {
      _alertLog.removeLast();
    }
    onAlert?.call(event);
  }

  // Auto-responders -----------------------------------------------------------

  List<ResponderRule> get responders => _profile.responders;

  /// Replies sent per rule in this session.
  final Map<String, int> responderCounts = {};

  /// Replies we sent recently (topic + payload), so their echo from the
  /// broker doesn't trigger another reply.
  final Map<String, DateTime> _ownReplies = {};
  final Map<String, List<DateTime>> _responderBursts = {};
  final Set<Timer> _responderTimers = {};
  final _responderPlaceholders = PlaceholderState();

  /// More replies than this per second pauses a rule (likely a loop).
  static const responderBurstLimit = 20;

  void saveResponder(ResponderRule r) {
    final i = _profile.responders.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      _profile.responders[i] = r;
    } else {
      _profile.responders.add(r);
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeResponder(String id) {
    _profile.responders.removeWhere((r) => r.id == id);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void setResponderEnabled(String id, bool enabled) {
    for (final r in _profile.responders) {
      if (r.id == id) r.enabled = enabled;
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  static String _replyKey(String topic, List<int> payload) =>
      '$topic\u0000${Object.hashAll(payload)}';

  void _runResponders(MqttMessageRecord rec, MqttMessageRecord? previous) {
    if (rec.outgoing || rec.restored || !isConnected) return;
    final now = DateTime.now();
    _ownReplies.removeWhere(
      (_, t) => now.difference(t) > const Duration(seconds: 10),
    );
    if (_ownReplies.remove(_replyKey(rec.topic, rec.payload)) != null) return;
    for (final rule in _profile.responders) {
      if (!rule.enabled) continue;
      final trigger = rule.when;
      // The condition fields come from the rule; enabled/cooldown don't.
      trigger.enabled = true;
      final value = trigger.evaluate(rec, previous);
      if (value == null) continue;

      final burst = _responderBursts.putIfAbsent(rule.id, () => [])
        ..removeWhere((t) => now.difference(t) > const Duration(seconds: 1))
        ..add(now);
      if (burst.length > responderBurstLimit) {
        rule.enabled = false;
        onProfileChanged?.call(_profile);
        _log(
          EventLevel.warning,
          'Auto-responder "${rule.displayName}" paused: more than '
          '$responderBurstLimit replies a second (a reply loop?)',
        );
        continue;
      }

      final count = (responderCounts[rule.id] ?? 0) + 1;
      var topic = ReplyTemplate.render(
        rule.replyTopic,
        rec,
        value: value,
        counter: count,
      ).trim();
      if (topic.isEmpty) topic = rec.responseTopic ?? '';
      if (topic.isEmpty || TopicMatcher.validateTopic(topic) != null) {
        _log(
          EventLevel.warning,
          'Auto-responder "${rule.displayName}": no valid reply topic for '
          '${rec.topic}',
        );
        continue;
      }
      final payload = Uint8List.fromList(
        utf8.encode(
          ReplyTemplate.render(
            rule.replyPayload,
            rec,
            value: value,
            counter: count,
            state: _responderPlaceholders,
          ),
        ),
      );
      final request = PublishRequest(
        topic: topic,
        payload: payload,
        qos: rule.qos,
        retain: rule.retain,
        correlationData: rec.correlationData,
      );
      late final Timer timer;
      timer = Timer(Duration(milliseconds: rule.delayMs), () {
        _responderTimers.remove(timer);
        if (_disposed || !isConnected) return;
        _ownReplies[_replyKey(topic, payload)] = DateTime.now();
        try {
          publish(request);
          responderCounts[rule.id] = count;
        } catch (e) {
          _log(EventLevel.error, 'Auto-responder reply failed: $e');
        }
      });
      _responderTimers.add(timer);
    }
  }

  // Request / response (MQTT 5) --------------------------------------------

  final List<_PendingRequest> _requests = [];
  final Map<String, Completer<bool>> _subWaiters = {};

  /// Publishes [r] as an MQTT 5 request and waits for the reply on its
  /// response topic with the same correlation data.
  ///
  /// Subscribes to the response topic for the duration of the request when
  /// no existing subscription covers it. Throws a [TimeoutException] when no
  /// reply arrives within [timeout].
  Future<MqttMessageRecord> request(
    PublishRequest r, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final responseTopic = r.responseTopic;
    if (responseTopic == null || responseTopic.isEmpty) {
      throw ArgumentError('A response topic is required');
    }
    if (TopicMatcher.validateTopic(responseTopic) != null) {
      throw ArgumentError('The response topic must not contain wildcards');
    }
    // The user's own subscription to exactly this topic is never touched,
    // whatever its state; a matching wildcard counts once it is active.
    final covered = _profile.subscriptions.any(
      (s) =>
          s.enabled &&
          (s.filter == responseTopic ||
              (_subStatus[s.filter] == SubscriptionStatus.active &&
                  TopicMatcher.matches(s.filter, responseTopic))),
    );
    final pending = _PendingRequest(responseTopic, r.correlationData);
    _requests.add(pending);
    // Temporary subscriptions are shared by concurrent requests.
    final temporary = !covered;
    if (temporary) {
      _tempSubs[responseTopic] = (_tempSubs[responseTopic] ?? 0) + 1;
    }
    try {
      if (temporary) {
        final acked = _subWaiters.putIfAbsent(responseTopic, () {
          final c = Completer<bool>();
          _subscribe(SubscriptionSpec(filter: responseTopic, qos: 1));
          return c;
        });
        final ok = await acked.future.timeout(timeout, onTimeout: () => false);
        if (!ok) {
          throw StateError(
            'The broker refused a subscription to $responseTopic',
          );
        }
      }
      publish(r);
      return await pending.completer.future.timeout(timeout);
    } finally {
      _requests.remove(pending);
      if (temporary) {
        final left = (_tempSubs[responseTopic] ?? 1) - 1;
        if (left > 0) {
          _tempSubs[responseTopic] = left;
        } else {
          _tempSubs.remove(responseTopic);
          _subWaiters.remove(responseTopic);
          if (!_disposed) {
            _unsubscribe(responseTopic);
            _subStatus.remove(responseTopic);
          }
        }
      }
    }
  }

  final Map<String, int> _tempSubs = {};

  void _matchResponse(MqttMessageRecord rec) {
    for (final p in List.of(_requests)) {
      if (p.topic == rec.topic &&
          !p.completer.isCompleted &&
          (p.correlation == null ||
              listEquals(p.correlation, rec.correlationData))) {
        p.completer.complete(rec);
      }
    }
  }

  // Recording -----------------------------------------------------------------

  SessionRecorder? _recorder;
  bool _loadingRecording = false;

  bool get isRecording => _recorder?.isActive ?? false;

  /// The active recording, if any.
  RecordingInfo? get recording => isRecording ? _recorder!.info : null;

  bool _startingRecording = false;

  Future<void> startRecording(Directory dir, {String filter = '#'}) async {
    if (isRecording || _startingRecording) return;
    _startingRecording = true;
    try {
      final rec = await SessionRecorder.start(
        dir,
        connection: _profile.name,
        broker: _profile.uri,
        filter: filter,
      );
      if (_disposed) {
        await rec.stop();
        return;
      }
      _recorder = rec;
    } finally {
      _startingRecording = false;
    }
    _log(EventLevel.info, 'Recording to ${_recorder!.info.name}');
    notifyListeners();
  }

  Future<RecordingInfo?> stopRecording() async {
    final r = _recorder;
    if (r == null || !r.isActive) return null;
    final info = await r.stop();
    _log(
      EventLevel.info,
      'Recording stopped: ${info.messages} messages in ${info.name}',
    );
    notifyListeners();
    return info;
  }

  void _record(MqttMessageRecord rec) {
    final r = _recorder;
    if (r == null || !r.isActive) return;
    if (!r.write(rec)) {
      _log(EventLevel.warning, 'Recording reached its size limit and stopped');
      stopRecording();
    }
  }

  /// Loads a recording into this (replay) session. Returns the number of
  /// messages loaded.
  Future<int> loadRecording(File file) async {
    var n = 0;
    _loadingRecording = true;
    try {
      await for (final m in RecordingReader.messages(file)) {
        if (m.outgoing) {
          _stream.addLast(m);
          stats.recordOutgoing(m.size, m.timestamp);
        } else {
          ingest(m);
        }
        n++;
      }
    } finally {
      _loadingRecording = false;
    }
    _trimStream();
    _log(
      EventLevel.info,
      'Loaded $n messages from ${file.uri.pathSegments.last}',
    );
    notifyListeners();
    return n;
  }

  // Custom decoders -----------------------------------------------------------

  static const decoderPrefix = 'Decoder: ';

  List<CustomDecoder> get decoders => _profile.decoders;

  void _applyDecoders(MqttMessageRecord rec) {
    final list = _profile.decoders;
    final current = rec.decoded.decoder;
    if (current != null && current.startsWith(decoderPrefix)) {
      rec.clearDecoded();
    } else if (current == 'Sparkplug B') {
      return; // Sparkplug takes precedence; auto-detected formats
      // (gzip, CBOR, MessagePack) can still be overridden by the user.
    }
    if (list.isEmpty) return;
    for (final d in list) {
      if (!d.matches(rec.topic)) continue;
      final out = d.decode(rec);
      if (out == null) continue;
      final original = rec.decoded;
      // Keep the surrounding JSON (e.g. LoRaWAN metadata) when the bytes
      // came from a field inside it.
      final json =
          d.kind == DecoderKind.binary &&
              d.source.fromJson &&
              original.json is Map
          ? {...(original.json as Map).cast<String, Object?>(), 'decoded': out}
          : out;
      rec.decoded = DecodedPayload.structured(
        '$decoderPrefix${d.displayName}',
        json,
      );
      return;
    }
  }

  /// Re-applies decoders to everything in memory (after editing them).
  void redecodeAll() {
    for (final n in tree.allTopics) {
      for (final m in n.history) {
        _applyDecoders(m);
      }
    }
    for (final m in _stream) {
      _applyDecoders(m);
    }
    tree.invalidate(); // values changed: drop cached views and series
    notifyListeners();
  }

  void saveDecoder(CustomDecoder d) {
    final i = _profile.decoders.indexWhere((x) => x.id == d.id);
    if (i >= 0) {
      _profile.decoders[i] = d;
    } else {
      _profile.decoders.add(d);
    }
    onProfileChanged?.call(_profile);
    redecodeAll();
  }

  void removeDecoder(String id) {
    _profile.decoders.removeWhere((d) => d.id == id);
    onProfileChanged?.call(_profile);
    redecodeAll();
  }

  // Alerts --------------------------------------------------------------------

  /// Called for every fired alert (the app shows notifications).
  void Function(AlertEvent event)? onAlert;
  final ListQueue<AlertEvent> _alertLog = ListQueue();
  final Map<String, DateTime> _lastAlert = {};

  List<AlertRule> get alertRules => _profile.alerts;

  /// Fired alerts, newest first.
  Iterable<AlertEvent> get alertLog => _alertLog;
  int get unseenAlerts => _alertLog.where((e) => !e.seen).length;

  void markAlertsSeen() {
    for (final e in _alertLog) {
      e.seen = true;
    }
    notifyListeners();
  }

  void clearAlertLog() {
    _alertLog.clear();
    notifyListeners();
  }

  void saveAlertRule(AlertRule rule) {
    final i = _profile.alerts.indexWhere((r) => r.id == rule.id);
    if (i >= 0) {
      _profile.alerts[i] = rule;
    } else {
      _profile.alerts.add(rule);
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeAlertRule(String id) {
    _profile.alerts.removeWhere((r) => r.id == id);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void _checkAlerts(MqttMessageRecord rec) {
    final rules = _profile.alerts;
    if (rules.isEmpty) return;
    MqttMessageRecord? previous;
    var previousLoaded = false;
    for (final rule in rules) {
      if (!rule.enabled) continue;
      if (rule.condition == AlertCondition.changed && !previousLoaded) {
        previous = tree.find(rec.topic)?.last;
        previousLoaded = true;
      }
      final v = rule.evaluate(rec, previous);
      if (v == null) continue;
      final key = '${rule.id}|${rec.topic}';
      final last = _lastAlert[key];
      if (last != null &&
          rec.timestamp.difference(last).inSeconds < rule.cooldownSeconds) {
        continue;
      }
      _lastAlert[key] = rec.timestamp;
      final text = v is String ? v : jsonEncode(v);
      final event = AlertEvent(
        rule: rule,
        topic: rec.topic,
        topicLabel: label(rec.topic),
        value: text.length > 200 ? '${text.substring(0, 200)}…' : text,
        time: rec.timestamp,
        connection: _profile.name,
        profileId: _profile.id,
      );
      _alertLog.addFirst(event);
      while (_alertLog.length > 200) {
        _alertLog.removeLast();
      }
      _log(EventLevel.warning, 'Alert: ${rule.displayName} (${event.value})');
      onAlert?.call(event);
    }
  }

  final _sparkplugAliases = SparkplugAliasRegistry();

  /// Sparkplug B payloads are protobuf; decode them (resolving metric aliases
  /// learned from BIRTH messages) so every view can show them as JSON.
  void _decodeSparkplug(MqttMessageRecord rec) {
    final topic = SparkplugTopic.parse(rec.topic);
    if (topic == null || topic.isState || rec.payload.isEmpty) return;
    try {
      final p = _sparkplugAliases.decode(topic, rec.payload);
      rec.decoded = DecodedPayload.structured('Sparkplug B', p.toJson());
    } on Object {
      // Not valid Sparkplug; fall back to generic detection.
    }
  }

  void _trimStream() {
    while (_stream.length > _streamLimit) {
      _stream.removeFirst();
    }
  }

  /// Publishes a message. Throws on invalid topic or when not connected.
  void publish(PublishRequest r) {
    final t = _transport;
    if (t == null || !isConnected) throw StateError('Not connected');
    final err = TopicMatcher.validateTopic(r.topic);
    if (err != null) throw ArgumentError(err);
    t.publish(r);
    final now = DateTime.now();
    final rec = MqttMessageRecord(
      id: ++_seq,
      topic: r.topic,
      payload: r.payload,
      qos: r.qos,
      retain: r.retain,
      timestamp: now,
      outgoing: true,
      userProperties: r.userProperties,
      contentType: r.contentType,
      responseTopic: r.responseTopic,
      correlationData: r.correlationData,
      messageExpiryInterval: r.messageExpiryInterval,
    );
    stats.recordOutgoing(rec.size, now);
    _record(rec);
    _stream.addLast(rec);
    _trimStream();
    _published.addFirst(rec);
    while (_published.length > 100) {
      _published.removeLast();
    }
    _markDirty();
  }

  /// Asks a Sparkplug B edge node to resend its NBIRTH/DBIRTH messages
  /// (NCMD with `Node Control/Rebirth = true`). Returns the command topic.
  String requestSparkplugRebirth(String group, String edgeNode) {
    final topic = SparkplugTopic.ncmdTopic(group, edgeNode);
    publish(
      PublishRequest(topic: topic, payload: SparkplugCodec.rebirthCommand()),
    );
    return topic;
  }

  /// Clears the retained message on [topic] by publishing an empty retained
  /// message, then removes it from the local tree.
  void deleteRetained(String topic) {
    publish(PublishRequest(topic: topic, payload: Uint8List(0), retain: true));
    tree.remove(topic);
    _log(EventLevel.info, 'Cleared retained message on $topic');
    _markDirty();
  }

  /// Clears every retained message below (and including) [node]. Returns
  /// the number of topics cleared.
  int deleteRetainedSubtree(TopicNode node) {
    final topics = node
        .descendants()
        .where((n) => n.last?.retain ?? false)
        .map((n) => n.path)
        .toList();
    for (final t in topics) {
      publish(PublishRequest(topic: t, payload: Uint8List(0), retain: true));
      tree.remove(t);
    }
    if (topics.isNotEmpty) {
      _log(
        EventLevel.info,
        'Cleared ${topics.length} retained message(s) under ${node.path}',
      );
    }
    _markDirty();
    return topics.length;
  }

  /// Restores values saved by a previous app run. They populate the tree and
  /// watch list but don't count as traffic; topics that already received a
  /// live message are left alone.
  void restore(Iterable<MqttMessageRecord> records) {
    // Several records per topic (saved chart history) arrive oldest first.
    // Topics that already received live data are left alone.
    final live = <String>{};
    final restoredTopics = <String>{};
    for (final r in records) {
      if (live.contains(r.topic)) continue;
      if (!restoredTopics.contains(r.topic) &&
          (tree.find(r.topic)?.hasValue ?? false)) {
        live.add(r.topic);
        continue;
      }
      _decodeSparkplug(r);
      _applyDecoders(r);
      tree.add(r);
      restoredTopics.add(r.topic);
    }
    final n = restoredTopics.length;
    if (n > 0) {
      _log(EventLevel.info, 'Restored $n topic value(s) from the last session');
      notifyListeners();
    }
  }

  /// Saved history of dashboard topics (for snapshots), oldest first.
  Map<String, List<MqttMessageRecord>> get chartHistoryToSave {
    if (_chartHistory == Duration.zero) return const {};
    return {
      for (final t in dashboardTopics)
        if (tree.find(t) case final n? when n.history.length > 1)
          t: n.history.toList(),
    };
  }

  /// Latest message of every topic (used for snapshots).
  Iterable<MqttMessageRecord> get latestValues =>
      tree.allTopics.map((n) => n.last!);

  /// Changes whenever the stored data changes; used to skip redundant saves.
  int get dataVersion => tree.totalMessages * 31 + tree.structureVersion;

  /// Removes all received data (tree, stream, stats) but stays connected.
  void clearData() {
    tree.clear();
    _sparkplugAliases.clear();
    _stream.clear();
    stats.reset();
    notifyListeners();
  }

  void clearStream() {
    _stream.clear();
    notifyListeners();
  }

  void clearEvents() {
    _events.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Subscriptions
  // ---------------------------------------------------------------------------

  void _subscribe(SubscriptionSpec s) {
    final t = _transport;
    if (t == null) return;
    _subStatus[s.filter] = SubscriptionStatus.pending;
    try {
      t.subscribe(s);
      _log(EventLevel.info, 'Subscribing to ${s.filter} (QoS ${s.qos})');
    } catch (e) {
      _subStatus[s.filter] = SubscriptionStatus.failed;
      _log(
        EventLevel.error,
        'Subscribe to ${s.filter} failed: ${MqttTransport.describeError(e)}',
      );
    }
  }

  void _onSubscribeResult(String filter, bool ok) {
    final waiter = _subWaiters.remove(filter);
    if (waiter != null && !waiter.isCompleted) waiter.complete(ok);
    _subStatus[filter] = ok
        ? SubscriptionStatus.active
        : SubscriptionStatus.failed;
    _log(
      ok ? EventLevel.success : EventLevel.error,
      ok ? 'Subscribed to $filter' : 'Broker rejected subscription $filter',
    );
    _markDirty();
  }

  /// Adds (or replaces) a subscription and subscribes immediately when
  /// connected.
  void addSubscription(SubscriptionSpec spec) {
    final existing = _profile.subscriptions.indexWhere(
      (s) => s.filter == spec.filter,
    );
    if (existing >= 0) {
      _profile.subscriptions[existing] = spec;
    } else {
      _profile.subscriptions.add(spec);
    }
    onProfileChanged?.call(_profile);
    if (isConnected && spec.enabled) _subscribe(spec);
    notifyListeners();
  }

  void removeSubscription(String filter) {
    _profile.subscriptions.removeWhere((s) => s.filter == filter);
    onProfileChanged?.call(_profile);
    _unsubscribe(filter);
    _subStatus.remove(filter);
    notifyListeners();
  }

  void setSubscriptionEnabled(String filter, bool enabled) {
    final s = _profile.subscriptions.where((s) => s.filter == filter);
    if (s.isEmpty) return;
    s.first.enabled = enabled;
    onProfileChanged?.call(_profile);
    if (isConnected) {
      if (enabled) {
        _subscribe(s.first);
      } else {
        _unsubscribe(filter);
        _subStatus[filter] = SubscriptionStatus.inactive;
      }
    }
    notifyListeners();
  }

  void _unsubscribe(String filter) {
    if (!isConnected) return;
    try {
      _transport?.unsubscribe(filter);
      _log(EventLevel.info, 'Unsubscribed from $filter');
    } catch (e) {
      _log(
        EventLevel.warning,
        'Unsubscribe from $filter failed: ${MqttTransport.describeError(e)}',
      );
    }
  }

  // Publish sequences -------------------------------------------------------

  List<PublishSequence> get sequences => _profile.sequences;

  PublishSequence? _running;
  int _runStep = 0;
  int _runRound = 0;
  int _runCounter = 0;
  Timer? _runTimer;
  PlaceholderState _runPlaceholders = PlaceholderState();

  /// The sequence being played, if any.
  PublishSequence? get runningSequence => _running;

  /// Index of the step sent last (-1 before the first).
  int get sequenceStep => _runStep - 1;

  /// Completed rounds of the running sequence.
  int get sequenceRound => _runRound;

  /// Why the last run stopped early, if it did.
  String? sequenceError;

  void saveSequence(PublishSequence seq) {
    final i = _profile.sequences.indexWhere((s) => s.id == seq.id);
    if (i >= 0) {
      _profile.sequences[i] = seq;
    } else {
      _profile.sequences.add(seq);
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeSequence(String id) {
    if (_running?.id == id) stopSequence();
    _profile.sequences.removeWhere((s) => s.id == id);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  /// Plays [seq]: publishes each step, waits, and repeats as configured.
  void runSequence(PublishSequence seq) {
    stopSequence();
    if (seq.steps.isEmpty) return;
    _running = seq.copy();
    _runStep = 0;
    _runRound = 0;
    _runCounter = 0;
    _runPlaceholders = PlaceholderState();
    sequenceError = null;
    _log(EventLevel.info, 'Sequence "${seq.name}" started');
    _nextStep();
  }

  void stopSequence() {
    _runTimer?.cancel();
    _runTimer = null;
    if (_running != null) {
      _log(EventLevel.info, 'Sequence "${_running!.name}" stopped');
      _running = null;
      if (!_disposed) notifyListeners();
    }
  }

  void _nextStep() {
    final seq = _running;
    if (seq == null || _disposed) return;
    if (_runStep >= seq.steps.length) {
      _runRound++;
      _runStep = 0;
      if (seq.repeat > 0 && _runRound >= seq.repeat) {
        _running = null;
        _log(EventLevel.success, 'Sequence "${seq.name}" finished');
        notifyListeners();
        return;
      }
    }
    final step = seq.steps[_runStep];
    try {
      publish(
        PublishRequest(
          topic: step.topic,
          payload: Uint8List.fromList(
            utf8.encode(
              Placeholders.expand(
                step.payload,
                counter: _runCounter++,
                state: _runPlaceholders,
              ),
            ),
          ),
          qos: step.qos,
          retain: step.retain,
        ),
      );
    } catch (e) {
      sequenceError = e is StateError ? 'Not connected' : '$e';
      _log(EventLevel.error, 'Sequence "${seq.name}" stopped: $sequenceError');
      _running = null;
      notifyListeners();
      return;
    }
    _runStep++;
    notifyListeners();
    // Endless sequences without pauses would flood the broker.
    final lastOfRound = _runStep >= seq.steps.length;
    final wait = seq.repeat == 0 && lastOfRound && seq.duration == Duration.zero
        ? 100
        : step.waitMs.clamp(0, 24 * 3600 * 1000);
    _runTimer = Timer(Duration(milliseconds: wait), _nextStep);
  }

  // Friendly names ------------------------------------------------------------

  Map<String, String> get topicNames => _profile.topicNames;

  /// The friendly name given to exactly [topic], if any.
  String? nameOf(String topic) {
    final n = _profile.topicNames[topic];
    return n == null || n.isEmpty ? null : n;
  }

  /// [topic] with its nearest named ancestor (or itself) replaced by its
  /// friendly name, e.g. `Kitchen sensor/temperature`. Null when no part of
  /// the topic has a name.
  String? displayName(String topic) {
    final names = _profile.topicNames;
    if (names.isEmpty) return null;
    var prefix = topic;
    while (true) {
      final n = names[prefix];
      if (n != null && n.isNotEmpty) {
        return prefix.length == topic.length
            ? n
            : '$n${topic.substring(prefix.length)}';
      }
      final i = prefix.lastIndexOf('/');
      if (i < 0) return null;
      prefix = prefix.substring(0, i);
    }
  }

  /// Friendly name or the topic itself.
  String label(String topic) => displayName(topic) ?? topic;

  /// Sets (or with an empty [name], removes) the friendly name of [topic].
  void setTopicName(String topic, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      _profile.topicNames.remove(topic);
    } else {
      _profile.topicNames[topic] = trimmed;
    }
    onProfileChanged?.call(_profile);
    tree.invalidate();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Pins & templates
  // ---------------------------------------------------------------------------

  // Dashboard ---------------------------------------------------------------

  List<DashboardTile> get tiles => _profile.dashboard;

  /// A topic counts as pinned when the dashboard has a plain value tile for it.
  bool isPinned(String topic) => _profile.dashboard.any(
    (t) => t.type == TileType.value && t.topic == topic && t.field.isEmpty,
  );

  /// Adds or removes a value tile for [topic].
  void togglePin(String topic) {
    final i = _profile.dashboard.indexWhere(
      (t) => t.type == TileType.value && t.topic == topic && t.field.isEmpty,
    );
    if (i >= 0) {
      _profile.dashboard.removeAt(i);
    } else {
      _profile.dashboard.add(DashboardTile.value(topic));
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  /// Inserts or replaces (by id) a dashboard tile.
  /// Adds several tiles and friendly names at once (device auto-setup).
  /// Existing names are kept.
  void addTilesAndNames(List<DashboardTile> tiles, Map<String, String> names) {
    _profile.dashboard.addAll(tiles);
    _syncLongHistory();
    names.forEach((topic, name) {
      _profile.topicNames.putIfAbsent(topic, () => name);
    });
    onProfileChanged?.call(_profile);
    tree.invalidate();
    notifyListeners();
  }

  /// True when an equivalent tile is already on the dashboard.
  bool hasSimilarTile(DashboardTile t) => _profile.dashboard.any(
    (d) =>
        d.type == t.type &&
        d.topic == t.topic &&
        d.field == t.field &&
        d.effectiveCommandTopic == t.effectiveCommandTopic,
  );

  void saveTile(DashboardTile tile) {
    final i = _profile.dashboard.indexWhere((t) => t.id == tile.id);
    if (i >= 0) {
      _profile.dashboard[i] = tile;
    } else {
      _profile.dashboard.add(tile);
    }
    _syncLongHistory();
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeTile(String id) {
    _profile.dashboard.removeWhere((t) => t.id == id);
    _syncLongHistory();
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  /// Moves a tile by [delta] positions among the tiles of its page.
  void moveTile(String id, int delta) {
    final all = _profile.dashboard;
    final i = all.indexWhere((t) => t.id == id);
    if (i < 0) return;
    final page = pageOf(all[i]);
    final same = [
      for (var k = 0; k < all.length; k++)
        if (pageOf(all[k]) == page) k,
    ];
    final pos = same.indexOf(i);
    final target = (pos + delta).clamp(0, same.length - 1);
    if (target == pos) return;
    final j = same[target];
    final t = all[i];
    all[i] = all[j];
    all[j] = t;
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  // Dashboard pages ---------------------------------------------------------

  /// The dashboard's pages; a single default page when none were added.
  List<DashboardPage> get pages => _profile.dashboardPages.isEmpty
      ? [DashboardPage(id: '', name: 'Dashboard')]
      : _profile.dashboardPages;

  /// The page a tile is shown on (tiles of a deleted or unknown page go to
  /// the first one).
  String pageOf(DashboardTile t) {
    final p = pages;
    return p.any((x) => x.id == t.page && x.id.isNotEmpty)
        ? t.page
        : p.first.id;
  }

  List<DashboardTile> tilesOnPage(String pageId) => [
    for (final t in _profile.dashboard)
      if (pageOf(t) == pageId) t,
  ];

  /// Index into [pages] of the page being shown (UI state, not saved).
  int get currentPage => _currentPage.clamp(0, pages.length - 1);
  int _currentPage = 0;
  set currentPage(int i) {
    _currentPage = i;
    notifyListeners();
  }

  String get currentPageId => pages[currentPage].id;

  /// Turns the implicit single page into a real, named one so tiles keep
  /// their place once more pages exist.
  void _materializePages([String name = 'Dashboard']) {
    if (_profile.dashboardPages.isNotEmpty) return;
    final first = DashboardPage(name: name);
    for (final t in _profile.dashboard) {
      if (t.page.isEmpty) t.page = first.id;
    }
    _profile.dashboardPages.add(first);
  }

  DashboardPage addPage(String name) {
    _materializePages();
    final page = DashboardPage(
      name: name.trim().isEmpty ? 'Page' : name.trim(),
    );
    _profile.dashboardPages.add(page);
    _currentPage = _profile.dashboardPages.length - 1;
    onProfileChanged?.call(_profile);
    notifyListeners();
    return page;
  }

  void renamePage(String id, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    if (_profile.dashboardPages.isEmpty) {
      _materializePages(n);
    } else {
      for (final p in _profile.dashboardPages) {
        if (p.id == id) p.name = n;
      }
    }
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  /// Removes a page; its tiles move to the first remaining page.
  void removePage(String id) {
    final list = _profile.dashboardPages;
    if (list.length <= 1) return;
    final idx = list.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    list.removeAt(idx);
    for (final t in _profile.dashboard) {
      if (t.page == id) t.page = list.first.id;
    }
    _currentPage = 0;
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  /// Publishes a command from a control tile. [value] is the text to send
  /// (already rendered from the tile's template).
  void publishFromTile(DashboardTile tile, String value) {
    final topic = tile.effectiveCommandTopic;
    if (topic.isEmpty) throw ArgumentError('This tile has no command topic');
    publish(
      PublishRequest(
        topic: topic,
        payload: Uint8List.fromList(utf8.encode(value)),
        qos: tile.qos,
        retain: tile.retain,
      ),
    );
  }

  void saveTemplate(PublishTemplate t) {
    _profile.templates.removeWhere((e) => e.name == t.name);
    _profile.templates.insert(0, t);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void deleteTemplate(PublishTemplate t) {
    _profile.templates.remove(t);
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Misc
  // ---------------------------------------------------------------------------

  void _log(EventLevel level, String message) {
    _events.addLast(SessionEvent(level, message));
    while (_events.length > 500) {
      _events.removeFirst();
    }
  }

  /// Coalesces bursts of updates into at most ~8 UI rebuilds per second.
  void _markDirty() {
    if (_notifyTimer != null || _disposed) return;
    _notifyTimer = Timer(const Duration(milliseconds: 120), () {
      _notifyTimer = null;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    for (final t in _responderTimers) {
      t.cancel();
    }
    _runTimer?.cancel();
    _disposed = true;
    _recorder?.stop();
    _notifyTimer?.cancel();
    _cancelReconnect();
    _closeTransport();
    super.dispose();
  }
}

class _PendingRequest {
  _PendingRequest(this.topic, this.correlation);
  final String topic;
  final Uint8List? correlation;
  final completer = Completer<MqttMessageRecord>();
}
