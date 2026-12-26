import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/slices.dart';
import '../core/formatters.dart';
import '../core/payload_codec.dart';
import '../core/placeholders.dart';
import '../core/reply_template.dart';
import '../core/session_stats.dart';
import '../core/sparkplug.dart';
import '../core/topic_matcher.dart';
import '../core/topic_tree.dart';
import '../core/trouble.dart';
import '../core/quiet_topics.dart';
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
import 'session_view.dart';
import '../l10n/l10n.dart';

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

/// Something that keeps publishing without further taps.
enum AutomationKind { repeat, sequence, replay, responders }

class Automation {
  const Automation({
    required this.kind,
    required this.label,
    required this.stop,
  });
  final AutomationKind kind;
  final String label;
  final void Function() stop;
}

/// A message being published at a fixed interval.
class RepeatJob {
  RepeatJob._(this.topic, this.every);
  final String topic;
  final Duration every;
  int sent = 0;
}

/// Thrown for a production connection when nobody confirmed the publish.
class PublishNeedsConfirmation extends PublishBlocked {
  PublishNeedsConfirmation()
    : super(l10n.productionConnectionConfirmFirstNothingWas);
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

  /// Replaces the profile (after it was edited). Protection and subscriptions
  /// apply at once, connection parameters on the next connect.
  set profile(ConnectionProfile p) {
    final old = _profile;
    final wasProduction = production;
    final moved = _addressOf(old) != _addressOf(p);
    _profile = p;
    if (_live case final l? when l.address == _addressOf(p)) {
      _live = (
        address: l.address,
        production: p.production,
        readOnly: p.readOnly,
      );
    }
    _transport?.readOnly = readOnly;
    // What was agreed to for one broker says nothing about another one.
    if (readOnly || moved || production && !wasProduction) {
      if (_repeat != null || _running != null || _replays.isNotEmpty) {
        _stopSending();
        showNotice(l10n.automationStoppedBySettings);
      }
      if (production) respondersPaused = true;
      lockProduction();
    }
    if (isConnected && !moved) _syncSubscriptions(old, p);
    _syncLongHistory();
    _syncSilenceTimer();
    // An error of the old settings says nothing about the new ones, and
    // whoever corrects them wants to be connected.
    if (_connectionKey(old) != _connectionKey(p) && !isReplay) {
      if (_state == SessionState.reconnecting) {
        scheduleMicrotask(reconnectNow);
      } else if (_state == SessionState.connecting) {
        // The attempt under way uses the old settings.
        scheduleMicrotask(() {
          if (_state == SessionState.connecting && !_disposed) {
            _open(isReconnect: false);
          }
        });
      } else if (_state == SessionState.disconnected && error != null) {
        scheduleMicrotask(() {
          if (_state == SessionState.disconnected && !_disposed) connect();
        });
      }
    }
    notifyListeners();
  }

  /// Where the open connection leads, and how that broker is protected.
  ({String address, bool production, bool readOnly})? _live;

  static String _addressOf(ConnectionProfile p) =>
      '${p.protocol.name}|${p.host.trim()}|${p.port}|${p.wsPath}';

  /// The address was edited, but the connection still leads to the old broker.
  bool get _movedAway =>
      isConnected && _live != null && _live!.address != _addressOf(_profile);

  /// Publishing asks first. Until a changed address applies, the protection of
  /// the broker still connected counts too.
  bool get production => _profile.production || _movedAway && _live!.production;

  /// Nothing is published; see [production].
  bool get readOnly => _profile.readOnly || _movedAway && _live!.readOnly;

  /// Applies edited subscriptions to the open connection.
  void _syncSubscriptions(ConnectionProfile old, ConnectionProfile p) {
    final before = {
      for (final s in old.subscriptions)
        if (s.enabled) s.filter: jsonEncode(s.toJson()),
    };
    final after = {
      for (final s in p.subscriptions)
        if (s.enabled) s.filter: s,
    };
    for (final filter in before.keys) {
      if (after.containsKey(filter)) continue;
      _unsubscribe(filter);
      _subStatus.remove(filter);
    }
    for (final s in after.values) {
      if (before[s.filter] != jsonEncode(s.toJson())) _subscribe(s);
    }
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

  /// What the workspace shows (tab, filters, draft), kept while the user is
  /// elsewhere in the app.
  final SessionView view = SessionView();

  SessionState get state => _state;
  bool get isConnected => _state == SessionState.connected;

  /// More arrives than this device can process, so what is on screen lags
  /// behind.
  bool get isBehind => (_transport?.backlog ?? 0) > 256 * 1024;

  bool get isBusy =>
      _state == SessionState.connecting || _state == SessionState.reconnecting;
  String? get error => _error;
  String? get connectedClientId => _connectedClientId;
  DateTime? get nextReconnectAt => _nextReconnectAt;

  /// Changes with every connection, so that something started on one doesn't
  /// go on with the next.
  int get connection => _connectGeneration;

  /// Connected, and allowed to publish at all.
  bool get canPublish => isConnected && !isReplay && !readOnly;

  /// Live message stream, oldest first.
  Iterable<MqttMessageRecord> get stream => _stream;
  int get streamLength => _stream.length;

  /// Messages no longer in [stream] because it reached [streamLimit].
  int get streamDropped => _streamDropped;
  int _streamDropped = 0;

  /// Connection log, oldest first.
  Iterable<SessionEvent> get events => _events;

  /// Recently published messages, newest first.
  Iterable<MqttMessageRecord> get published => _published;

  /// Filters the broker refused to subscribe us to.
  List<String> get refusedSubscriptions => [
    for (final e in _subStatus.entries)
      if (e.value == SubscriptionStatus.failed) e.key,
  ];

  SubscriptionStatus subscriptionStatus(String filter) =>
      _subStatus[filter] ?? SubscriptionStatus.inactive;

  /// When the connection ended, while there is none.
  DateTime? get offlineSince => _offlineSince;
  DateTime? _offlineSince;

  /// Whether an active subscription delivers [topic].
  bool receives(String topic) => _profile.subscriptions.any(
    (s) =>
        s.enabled &&
        _subStatus[s.filter] == SubscriptionStatus.active &&
        TopicMatcher.matches(s.filter, topic),
  );

  /// How long [topic] has been silent while this app was listening. Time
  /// without a connection doesn't count: nothing could arrive.
  Duration observedSilence(String topic, DateTime? last, {DateTime? at}) {
    final since = stats.connectedAt;
    if (!isConnected || since == null || !receives(topic)) {
      return Duration.zero;
    }
    // A filter added later has not listened for as long as the connection.
    DateTime? added;
    for (final e in _subStatus.entries) {
      if (e.value != SubscriptionStatus.active ||
          !TopicMatcher.matches(e.key, topic)) {
        continue;
      }
      final at = _listeningSince[e.key];
      if (at == null) {
        added = null; // From the start.
        break;
      }
      if (added == null || at.isBefore(added)) added = at;
    }
    Duration listened(DateTime from, DateTime to) {
      if (added != null && added.isAfter(from)) from = added;
      if (last != null && last.isAfter(from)) from = last;
      return to.isAfter(from) ? to.difference(from) : Duration.zero;
    }

    var d = listened(since, at ?? DateTime.now());
    for (final (from, to) in _listened) {
      d += listened(from, to);
    }
    return d;
  }

  /// When filters were added that the first connection did not have.
  final Map<String, DateTime> _listeningSince = {};
  Set<String> _filters = {};

  /// Earlier connections, as long as only [_shortBreak]s lie between them.
  /// A connection that drops often must not hide a silent device, but after a
  /// longer break its message may simply have been missed.
  final List<(DateTime, DateTime)> _listened = [];
  static const _shortBreak = Duration(seconds: 30);

  void _stopListening() {
    final since = stats.connectedAt;
    final now = DateTime.now();
    if (since != null) _listened.add((since, now));
    if (_listened.length > 200) _listened.removeAt(0);
    _offlineSince = now;
    stats.connectedAt = null;
  }

  /// The settings the current connection was made with differ from the saved
  /// ones, so they only apply after reconnecting.
  bool get connectionOutdated =>
      isConnected && !isReplay && _connectedWith != _connectionKey(_profile);
  String? _connectedWith;

  /// The MQTT version in use, which the settings may no longer say.
  MqttVersion get version =>
      isConnected ? _connectedVersion ?? _profile.version : _profile.version;
  MqttVersion? _connectedVersion;

  static String _connectionKey(ConnectionProfile p) => jsonEncode([
    p.host,
    p.port,
    p.protocol.name,
    p.wsPath,
    p.version.name,
    p.clientId,
    p.appendRandomSuffix,
    p.username,
    p.password,
    p.authMode.name,
    p.sasKey,
    p.keepAlive,
    p.cleanSession,
    p.sessionExpiry,
    p.allowUntrusted,
    p.alpn,
    p.caCertPem,
    p.clientCertPem,
    p.clientKeyPem,
    p.clientKeyPassword,
    p.clientP12,
    if (p.effectiveWill.enabled) p.effectiveWill.toJson(),
  ]);

  Future<void> reconnectWithNewSettings() async {
    await disconnect();
    await connect();
  }

  // ---------------------------------------------------------------------------
  // Connection lifecycle
  // ---------------------------------------------------------------------------

  Future<void> connect() async {
    if (_state == SessionState.connecting || _state == SessionState.connected) {
      return;
    }
    _cancelReconnect();
    _shortConnections = 0;
    await _open(isReconnect: false);
  }

  /// Finds out soon, instead of at the next keep-alive, whether the broker can
  /// still be reached.
  void checkAlive() {
    if (isConnected) _transport?.checkAlive();
  }

  /// The app is on the screen.
  bool attended = true;

  /// The device got, lost or changed its network.
  void networkChanged({required bool online}) {
    if (_state == SessionState.reconnecting && online) {
      _reconnectAttempt = 0;
      // Also when an attempt is running: it waits for the old network.
      reconnectNow();
    } else {
      checkAlive();
    }
  }

  /// Asks the broker when nothing came from it for [quiet].
  void checkQuiet(Duration quiet) {
    if (isConnected) _transport?.checkQuiet(quiet);
  }

  /// Skips the reconnect back-off and tries immediately.
  Future<void> reconnectNow() async {
    if (_state != SessionState.reconnecting) return;
    _cancelReconnect();
    await _open(isReconnect: true);
  }

  /// Tells the user now and keeps it in the connection log.
  void warn(String text) {
    _log(EventLevel.warning, text);
    showNotice(text);
  }

  Future<void> _open({required bool isReconnect}) async {
    final generation = ++_connectGeneration;
    _state = isReconnect ? SessionState.reconnecting : SessionState.connecting;
    _error = null;
    _failure = null;
    _nextReconnectAt = null;
    _closeTransport();
    notifyListeners();

    final p = _profile;
    final clientId = p.effectiveClientId();
    _log(
      EventLevel.info,
      l10n.reconnectingConnectingToAsMqtt(
        p.uri,
        clientId,
        p.version.label,
        isReconnect ? 'yes' : 'no',
      ),
    );

    final t = _transportFactory(p);
    _transport = t;
    t.onConnectionLost = (reason) => _onLost(t, reason);
    t.readOnly = p.readOnly;
    t.onSubscribeResult = _onSubscribeResult;
    t.onPublishResult = _onPublishResult;
    var unreadable = 0;
    t.onUnreadablePacket = (error) {
      // The first few are enough to investigate.
      if (++unreadable <= 5) {
        _log(EventLevel.warning, l10n.skippedAPacketThatIsNot(error));
      }
    };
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
      _failure = e is MqttConnectError ? e.kind : ConnectFailure.other;
      _log(EventLevel.error, msg);
      // Retrying wrong credentials can lock the account on some brokers. A
      // connection that worked before is worth waiting for (no signal yet);
      // a new one more likely has a mistake in it.
      final retry = isReconnect
          ? _failure != ConnectFailure.authentication
          : _failure == ConnectFailure.other && p.lastConnected != null;
      if (p.autoReconnect && retry) {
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
    _connectedWith = _connectionKey(p);
    _connectedVersion = p.version;
    final moved = _addressOf(p) != _addressOf(_profile);
    _live = (
      address: _addressOf(p),
      // Edited while connecting: the new address may be protected less than
      // the one this leads to.
      production: moved ? p.production : _profile.production,
      readOnly: moved ? p.readOnly : _profile.readOnly,
    );
    t.readOnly = readOnly;
    final now = DateTime.now();
    if (_offlineSince case final o? when now.difference(o) > _shortBreak) {
      _listened.clear();
    }
    _offlineSince = null;
    stats.connectedAt = now;
    if (isReconnect) stats.reconnects++;
    _log(EventLevel.success, l10n.connected);
    p.lastConnected = DateTime.now();
    onProfileChanged?.call(p);

    _subStatus.clear();
    final filters = {
      for (final s in _profile.subscriptions)
        if (s.enabled) s.filter,
    };
    _listeningSince.removeWhere((f, _) => !filters.contains(f));
    if (_listened.isEmpty) {
      _listeningSince.clear();
    } else {
      for (final f in filters.difference(_filters)) {
        _listeningSince[f] = now;
      }
    }
    _filters = filters;
    // As they are now: they may have been edited while connecting.
    for (final s in _profile.subscriptions.where((s) => s.enabled)) {
      _subscribe(s);
    }
    _syncSilenceTimer();
    notifyListeners();
  }

  void _onLost(MqttTransport t, String reason) {
    if (!identical(t, _transport) || _disposed) return;
    _log(EventLevel.warning, reason);
    final up = stats.uptime(DateTime.now()) ?? Duration.zero;
    if (up < _stableAfter) {
      _shortConnections++;
    } else {
      // Only a connection that lasted proves the broker is healthy again.
      _shortConnections = 0;
      _reconnectAttempt = 0;
    }
    _clientIdTaken = t.sessionTakenOver;
    _stopListening();
    if (_repeat case final r?) {
      showNotice(
        l10n.repeatingStoppedAfterMessageMessagesThe(r.job.topic, r.job.sent),
      );
    }
    if (_running case final r?) {
      sequenceError = l10n.notConnected;
      showNotice(l10n.sequenceStopped2(r.name, sequenceError!));
    }
    _closeTransport();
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

  static const _stableAfter = Duration(seconds: 10);
  int _shortConnections = 0;
  bool _clientIdTaken = false;
  ConnectFailure? _failure;

  /// Why the last connection attempt failed.
  ConnectFailure? get failure => _failure;

  /// The broker said another client is using this client ID (MQTT 5 only).
  bool get clientIdTaken => _clientIdTaken;

  /// The broker accepts the connection but closes it again within seconds.
  /// Usually, but not certainly, another client has the same client ID.
  bool get keepsDropping => _clientIdTaken || _shortConnections >= 2;

  /// Gives this connection a client ID of its own and reconnects.
  Future<void> useNewClientId() async {
    _profile.clientId = ConnectionProfile.generateClientId();
    onProfileChanged?.call(_profile);
    await disconnect();
    await connect();
  }

  void _scheduleReconnect() {
    _state = SessionState.reconnecting;
    // While someone waits in front of it: 1, 2, 4, 8, then every 10 s. In the
    // background less often, to spare the battery. Opening the app and a new
    // network try at once.
    final delay = switch (_reconnectAttempt) {
      < 4 => 1 << _reconnectAttempt,
      _ when attended => 10,
      < 30 => 30,
      < 60 => 60,
      _ => 120,
    };
    _reconnectAttempt++;
    _nextReconnectAt = DateTime.now().add(Duration(seconds: delay));
    _log(EventLevel.info, l10n.reconnectingInS(delay));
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
    _shortConnections = 0;
    _clientIdTaken = false;
    // On purpose, which needs no notice.
    if (production) _respondersPaused = true;
    final wasActive = _state != SessionState.disconnected;
    if (isConnected) _stopListening();
    _closeTransport();
    _state = SessionState.disconnected;
    _error = null;
    stats.latencyMs = null;
    _markSubscriptionsInactive();
    if (wasActive) _log(EventLevel.info, l10n.disconnected);
    notifyListeners();
  }

  void _closeTransport() {
    _loseWaiting();
    _stopSending();
    // Agreed to for the connection that ends here.
    if (production) {
      if (_transport != null &&
          !_respondersPaused &&
          _profile.responders.any((r) => r.enabled)) {
        warn(l10n.repliesPausedAfterBreak);
      }
      _respondersPaused = true;
      _lockTimer?.cancel();
      _productionUnlockedUntil = null;
    }
    _messageSub?.cancel();
    _messageSub = null;
    final t = _transport;
    _transport = null;
    if (t != null) {
      t.onConnectionLost = null;
      t.dispose();
    }
  }

  /// Ends everything that would go on publishing. It was started for this
  /// connection; the next one may lead to another broker.
  void _stopSending() {
    stopRepeat();
    stopSequence();
    for (final r in List.of(_replays)) {
      r.stop();
    }
    _cancelReplies();
  }

  void _cancelReplies() {
    for (final t in _responderTimers) {
      t.cancel();
    }
    _responderTimers.clear();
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
    if (_cleared.isNotEmpty) {
      _cleared.removeWhere(
        (_, t) => now.difference(t) > const Duration(seconds: 10),
      );
      if (m.payload.isEmpty && _cleared.remove(m.topic) != null) return;
    }
    final rec = MqttMessageRecord(
      id: ++_seq,
      // One copy of the name for all messages of a topic.
      topic: tree.find(m.topic)?.path ?? m.topic,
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
    if (rec.retain && rec.payload.isEmpty) _deleted.add(rec.topic);
    // Cleared by someone else: the saved history still has the old value.
    if (rec.payload.isEmpty && dashboardTopics.contains(rec.topic)) removals++;
    _record(rec);
    stats.recordIncoming(rec.size, rec.timestamp);
    tree.add(rec);
    _addToStream(rec);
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
        name: l10n.checkFailed(f.check.displayName),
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
    if (rec.outgoing || rec.restored || !isConnected || _respondersPaused) {
      return;
    }
    if (readOnly) return;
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
          l10n.autoResponderPausedMoreThanReplies(
            rule.displayName,
            responderBurstLimit,
          ),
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
          l10n.autoResponderNoValidReplyTopic(rule.displayName, rec.topic),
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
        if (_disposed || !isConnected || _respondersPaused) return;
        _ownReplies[_replyKey(topic, payload)] = DateTime.now();
        try {
          publish(request, confirmed: true);
          responderCounts[rule.id] = count;
        } catch (e) {
          _log(EventLevel.error, l10n.autoResponderReplyFailed(e));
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
    bool confirmed = false,
  }) async {
    _checkMayPublish(confirmed);
    final responseTopic = r.responseTopic;
    if (responseTopic == null || responseTopic.isEmpty) {
      throw ArgumentError(l10n.aResponseTopicIsRequired);
    }
    if (TopicMatcher.validateTopic(responseTopic) != null) {
      throw ArgumentError(l10n.theResponseTopicMustNotContain);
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
    final startedOn = connection;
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
          throw StateError(l10n.theBrokerRefusedASubscriptionTo(responseTopic));
        }
        if (connection != startedOn) throw StateError(l10n.notConnected);
        _checkMayPublish(confirmed);
      }
      publish(r, confirmed: true);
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
        profileId: _profile.id,
        filter: filter,
      );
      if (_disposed) {
        await rec.stop();
        return;
      }
      _recorder = rec;
      notice = null;
      rec.onFailure = () => showNotice(
        l10n.recordingStoppedTheDeviceCouldNot(
          rec.failure?.osError?.message ?? l10n.writeError,
          rec.info.messages,
        ),
      );
    } finally {
      _startingRecording = false;
    }
    _log(EventLevel.info, l10n.recordingTo(_recorder!.info.name));
    notifyListeners();
  }

  Future<RecordingInfo?> stopRecording() async {
    final r = _recorder;
    if (r == null || !r.isActive) return null;
    final info = await r.stop();
    _log(
      EventLevel.info,
      l10n.recordingStoppedMessageMessagesIn(info.messages, info.name),
    );
    notifyListeners();
    return info;
  }

  /// Something this session was doing ended without the user stopping it.
  /// Stays on screen until dismissed.
  String? notice;

  void dismissNotice() {
    notice = null;
    notifyListeners();
  }

  /// Shows [text] in the workspace, and logs it.
  void showNotice(String text) {
    if (_disposed) return;
    notice = text;
    _log(EventLevel.warning, text);
    notifyListeners();
  }

  void _record(MqttMessageRecord rec) {
    final r = _recorder;
    if (r == null || !r.isActive) return;
    if (!r.write(rec)) {
      showNotice(l10n.recordingStoppedAtItsSizeLimit(r.info.messages));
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
          _addToStream(m);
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
      l10n.loadedMessageMessagesFrom(n, file.uri.pathSegments.last),
    );
    notifyListeners();
    return n;
  }

  // Custom decoders -----------------------------------------------------------

  /// Marks values made by a user's decoder; not shown, see [decoderLabel].
  static const decoderPrefix = 'Decoder: ';

  /// How a payload was decoded, for display.
  static String? decoderLabel(DecodedPayload d) {
    final name = d.decoder;
    return name != null && name.startsWith(decoderPrefix)
        ? l10n.decoderNamed(name.substring(decoderPrefix.length))
        : name;
  }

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
    _silent.removeWhere((k) => k.startsWith('${rule.id}|'));
    _syncSilenceTimer();
    onProfileChanged?.call(_profile);
    notifyListeners();
  }

  void removeAlertRule(String id) {
    _profile.alerts.removeWhere((r) => r.id == id);
    _syncSilenceTimer();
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
      final key = '${rule.id}|${rec.topic}';
      if (v == null) {
        _holding.remove(key);
        continue;
      }
      final last = _lastAlert[key];
      if (last != null &&
          rec.timestamp.difference(last).inSeconds < rule.cooldownSeconds) {
        continue;
      }
      _lastAlert[key] = rec.timestamp;
      final again = rule.condition.lasts && !_holding.add(key);
      final text = v is String ? v : jsonEncode(v);
      _fire(
        rule,
        rec.topic,
        text.length > 200 ? '${text.substring(0, 200)}…' : text,
        rec.timestamp,
        again: again,
      );
    }
  }

  /// Rule and topic pairs whose condition was true for the last message.
  final Set<String> _holding = {};

  void _fire(
    AlertRule rule,
    String topic,
    String value,
    DateTime at, {
    bool again = false,
  }) {
    final event = AlertEvent(
      rule: rule,
      topic: topic,
      topicLabel: label(topic),
      value: value,
      time: at,
      again: again,
      connection: _profile.name,
      profileId: _profile.id,
    );
    _alertLog.addFirst(event);
    while (_alertLog.length > 200) {
      _alertLog.removeLast();
    }
    _log(EventLevel.warning, l10n.alert(rule.displayName, event.value));
    onAlert?.call(event);
  }

  Timer? _silenceTimer;

  /// Rule and topic pairs already reported as silent.
  final Set<String> _silent = {};

  void _syncSilenceTimer() {
    final needed =
        isConnected &&
        !_disposed &&
        _profile.alerts.any((r) => r.enabled && r.silence != null);
    if (!needed) {
      _silenceTimer?.cancel();
      _silenceTimer = null;
      return;
    }
    _silenceTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkSilence(),
    );
  }

  final _troubleScan = TroubleScan();

  /// Looks for topics that need attention; called about once a second while
  /// the workspace is on the screen.
  void lookForTrouble() {
    // Without a connection nothing can be learned.
    if (isReplay || !isConnected) return;
    if (_troubleScan.step(tree, _troubleOf)) notifyListeners();
  }

  Trouble? _troubleOf(TopicNode n) {
    final last = n.last;
    if (last == null || last.outgoing || n.path.startsWith(r'$')) return null;
    final before = n.trouble;
    // Silent until it speaks again, also across a lost connection.
    if (before?.kind == TroubleKind.silent && before!.since == last.timestamp) {
      return before;
    }
    if (!last.restored && !last.retain) {
      if (QuietTopics.rhythm(n) case final r?
          when observedSilence(n.path, last.timestamp) > r.limit) {
        return Trouble(TroubleKind.silent, last.timestamp, usual: r.usual);
      }
    }
    // A device often sends good and bad messages in turn: the latest few
    // count, so that the mark doesn't blink.
    DateTime since(TroubleKind k, MqttMessageRecord m) =>
        before?.kind == k ? before!.since : m.timestamp;
    final all = n.history.length;
    for (var i = all - 1; i >= 0 && i >= all - 10; i--) {
      final m = n.history.elementAt(i);
      if (m.outgoing) continue;
      for (final c in checks) {
        if (!c.appliesTo(m)) continue;
        final problems = c.problems(m);
        if (problems.isEmpty) continue;
        return Trouble(
          TroubleKind.check,
          since(TroubleKind.check, m),
          detail: '${c.displayName}: ${problems.join(' · ')}',
        );
      }
      if (m.isBrokenJson) {
        return Trouble(
          TroubleKind.brokenJson,
          since(TroubleKind.brokenJson, m),
        );
      }
    }
    return null;
  }

  void _checkSilence() {
    if (!isConnected) {
      _syncSilenceTimer();
      return;
    }
    final now = DateTime.now();
    var fired = false;
    for (final rule in _profile.alerts) {
      final limit = rule.silence;
      if (!rule.enabled || limit == null) continue;
      // Without wildcards also a topic that was never heard at all.
      final topics = TopicMatcher.isWildcard(rule.topicFilter)
          ? tree.allTopicNames.where(
              (t) => TopicMatcher.matches(rule.topicFilter, t),
            )
          : [rule.topicFilter];
      for (final topic in topics) {
        final key = '${rule.id}|$topic';
        final last = tree.find(topic)?.last?.timestamp;
        if (observedSilence(topic, last, at: now) < limit) {
          _silent.remove(key);
        } else if (_silent.add(key)) {
          _fire(
            rule,
            topic,
            last == null
                ? l10n.nothingReceivedSinceConnecting
                : l10n.silentSince(Fmt.time(last, millis: false)),
            now,
          );
          fired = true;
        }
      }
    }
    if (fired) notifyListeners();
  }

  /// Decodes a message that did not come over the connection, such as a value
  /// of a snapshot, the way a received one is.
  void decodeLikeReceived(MqttMessageRecord rec) {
    // An old birth message must not rename what is live now.
    _decodeSparkplug(rec, learn: false);
    _applyDecoders(rec);
  }

  final _sparkplugAliases = SparkplugAliasRegistry();

  /// Sparkplug B payloads are protobuf; decode them (resolving metric aliases
  /// learned from BIRTH messages) so every view can show them as JSON.
  void _decodeSparkplug(MqttMessageRecord rec, {bool learn = true}) {
    final topic = SparkplugTopic.parse(rec.topic);
    if (topic == null || topic.isState || rec.payload.isEmpty) return;
    try {
      final p = _sparkplugAliases.decode(topic, rec.payload, learn: learn);
      rec.decoded = DecodedPayload.structured('Sparkplug B', p.toJson());
    } on Object {
      // Not valid Sparkplug; fall back to generic detection.
    }
  }

  /// Limit for the stream in bytes, on top of the number of messages.
  static const maxStreamCost = 64 * 1024 * 1024;
  int _streamCost = 0;

  void _addToStream(MqttMessageRecord m) {
    _stream.addLast(m);
    _streamCost += TopicTree.messageCost(m);
  }

  void _trimStream() {
    while (_stream.length > _streamLimit ||
        _streamCost > maxStreamCost && _stream.length > 1) {
      _streamCost -= TopicTree.messageCost(_stream.removeFirst());
      _streamDropped++;
    }
  }

  // Publishing ----------------------------------------------------------------

  DateTime? _productionUnlockedUntil;
  Timer? _lockTimer;

  /// Until when single messages go to this production broker without asking,
  /// or null while it asks.
  DateTime? get productionUnlockedUntil =>
      production && !needsConfirmation ? _productionUnlockedUntil : null;

  /// Whether publishing to a production broker still needs a confirmation.
  bool get needsConfirmation {
    if (!production) return false;
    final until = _productionUnlockedUntil;
    return until == null || DateTime.now().isAfter(until);
  }

  /// Lets the user publish single messages to a production broker without
  /// being asked again
  /// for [d].
  void unlockProduction(Duration d) {
    _productionUnlockedUntil = DateTime.now().add(d);
    _lockTimer?.cancel();
    _lockTimer = Timer(d, lockProduction);
    notifyListeners();
  }

  void lockProduction() {
    _lockTimer?.cancel();
    _lockTimer = null;
    _productionUnlockedUntil = null;
    notifyListeners();
  }

  /// Every way of publishing passes through here: read-only connections never
  /// publish, production ones only after somebody [confirmed].
  void _checkMayPublish(bool confirmed, {bool retain = false}) {
    if (readOnly) throw PublishBlocked.readOnly;
    if (!confirmed && (needsConfirmation || production && retain)) {
      throw PublishNeedsConfirmation();
    }
  }

  /// Publishes a message and returns its record, whose [Delivery] is updated
  /// as the broker answers.
  ///
  /// Throws a [PublishBlocked] when the connection doesn't allow it, an
  /// [ArgumentError] for an invalid topic and a [StateError] when not
  /// connected. In each case nothing was sent.
  MqttMessageRecord publish(PublishRequest r, {bool confirmed = false}) =>
      _publish(r, confirmed: confirmed);

  MqttMessageRecord _publish(
    PublishRequest r, {
    required bool confirmed,
    void Function(Delivery d)? onAnswer,
  }) {
    _checkMayPublish(confirmed, retain: r.retain);
    final t = _transport;
    if (t == null || !isConnected) throw StateError(l10n.notConnected);
    final err = TopicMatcher.validateTopic(r.topic);
    if (err != null) throw ArgumentError(err);
    final packetId = t.publish(r);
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
    rec.delivery = Delivery(
      packetId == null ? DeliveryState.sent : DeliveryState.waiting,
    );
    if (packetId != null) {
      _giveUpOn(packetId); // reused id: the old one never got an answer
      _waiting[packetId] = _Waiting(rec, onAnswer);
      if (_waiting.length > _maxWaiting) _giveUpOn(_waiting.keys.first);
      _ackTimer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => _expireWaiting(),
      );
    }
    stats.recordOutgoing(rec.size, now);
    _record(rec);
    _addToStream(rec);
    _trimStream();
    _published.addFirst(rec);
    while (_published.length > 100) {
      _published.removeLast();
    }
    _markDirty();
    return rec;
  }

  /// How long to wait before calling a missing acknowledgement a timeout.
  static const ackTimeout = Duration(seconds: 15);

  /// Replaced in tests that run on fake time.
  @visibleForTesting
  static Stopwatch Function() newStopwatch = Stopwatch.new;
  static const _maxWaiting = 5000;
  final Map<int, _Waiting> _waiting = {};
  Timer? _ackTimer;

  /// Published messages the broker hasn't answered yet.
  int get waitingForAck => _waiting.values
      .where((w) => w.record.delivery!.state == DeliveryState.waiting)
      .length;

  /// Stops tracking a message; what happened to it stays open.
  void _giveUpOn(int packetId) {
    final w = _waiting.remove(packetId);
    if (w?.record.delivery case final d?
        when d.state == DeliveryState.waiting) {
      d.state = DeliveryState.unknown;
    }
  }

  void _onPublishResult(int packetId, PublishAck ack) {
    final w = _waiting.remove(packetId);
    if (w == null) return;
    final d = w.record.delivery!
      ..state = ack.accepted
          ? DeliveryState.acknowledged
          : DeliveryState.rejected
      ..reason = ack.reason
      ..noSubscribers = ack.noSubscribers
      ..answeredAfter = w.watch.elapsed;
    if (!ack.accepted) {
      _log(
        EventLevel.error,
        l10n.brokerRefusedTheMessageTo(w.record.topic, '${ack.reason}'),
      );
      if (_repeat?.job.topic == w.record.topic) {
        showNotice(l10n.repeatingStoppedTheBrokerRefusedThe(w.record.topic));
        stopRepeat();
      }
    }
    w.onAnswer?.call(d);
    if (_waiting.isEmpty) _stopAckTimer();
    _markDirty();
  }

  void _expireWaiting() {
    var changed = false;
    for (final w in _waiting.values) {
      final d = w.record.delivery!;
      if (d.state == DeliveryState.waiting && w.watch.elapsed >= ackTimeout) {
        d.state = DeliveryState.timedOut;
        changed = true;
      }
    }
    if (changed) _markDirty();
  }

  /// The connection ended: whatever wasn't answered stays undecided.
  void _loseWaiting() {
    if (_waiting.isEmpty) return;
    for (final w in _waiting.values) {
      w.record.delivery!.state = DeliveryState.unknown;
    }
    _log(
      EventLevel.warning,
      l10n.publishedMessagePublishedMessagesHadNo(_waiting.length),
    );
    _waiting.clear();
    _stopAckTimer();
  }

  void _stopAckTimer() {
    _ackTimer?.cancel();
    _ackTimer = null;
  }

  // Automation ----------------------------------------------------------------

  ({RepeatJob job, Timer timer})? _repeat;

  /// The message being repeated, if any.
  RepeatJob? get repeating => _repeat?.job;

  /// Publishes [build] every [every] until stopped or disconnected. [build]
  /// gets the number of messages sent before and must not depend on anything
  /// the user can still edit.
  void startRepeat(
    PublishRequest Function(int n) build,
    Duration every, {
    bool confirmed = false,
  }) {
    stopRepeat();
    final first = build(0);
    publish(first, confirmed: confirmed);
    final job = RepeatJob._(first.topic, every)..sent = 1;
    final timer = Timer.periodic(every, (_) {
      try {
        publish(build(job.sent), confirmed: true);
        job.sent++;
      } catch (e) {
        showNotice(l10n.repeatingStopped(job.topic, e));
        stopRepeat();
      }
    });
    _repeat = (job: job, timer: timer);
    _log(
      EventLevel.info,
      l10n.repeatingEveryMs(job.topic, every.inMilliseconds),
    );
    notifyListeners();
  }

  void stopRepeat() {
    final r = _repeat;
    if (r == null) return;
    r.timer.cancel();
    _repeat = null;
    _log(
      EventLevel.info,
      l10n.repeatingStoppedAfterMessageMessages(r.job.sent),
    );
    if (!_disposed) notifyListeners();
  }

  final List<Automation> _replays = [];

  /// Registers a running replay so it shows up with (and stops like) other
  /// automated publishing.
  void addReplay(Automation a) {
    _replays.add(a);
    notifyListeners();
  }

  void removeReplay(Automation a) {
    if (_replays.remove(a) && !_disposed) notifyListeners();
  }

  /// Auto-responders send nothing while paused. On a production broker they
  /// start out paused.
  bool get respondersPaused => _respondersPaused;
  late bool _respondersPaused = _profile.production;
  set respondersPaused(bool v) {
    _respondersPaused = v;
    if (v) _cancelReplies();
    notifyListeners();
  }

  /// Everything currently publishing (or ready to) without further taps.
  List<Automation> get automations => [
    if (_repeat case final r?)
      Automation(
        kind: AutomationKind.repeat,
        label: l10n.repeatingSent(r.job.topic, r.job.sent),
        stop: stopRepeat,
      ),
    if (_running case final r?)
      Automation(
        kind: AutomationKind.sequence,
        label: l10n.sequence(r.name),
        stop: stopSequence,
      ),
    ..._replays,
    if (isConnected &&
        !_respondersPaused &&
        !readOnly &&
        _profile.responders.any((r) => r.enabled))
      Automation(
        kind: AutomationKind.responders,
        label: l10n.autoRespondersOnSent(
          responderCounts.values.fold<int>(0, (a, b) => a + b),
        ),
        stop: () => respondersPaused = true,
      ),
  ];

  /// Stops all automated publishing at once. Messages already handed to the
  /// connection can't be called back.
  void stopAutomation() {
    for (final a in automations) {
      a.stop();
    }
  }

  /// Asks a Sparkplug B edge node to resend its NBIRTH/DBIRTH messages
  /// (NCMD with `Node Control/Rebirth = true`). Returns the command topic.
  String requestSparkplugRebirth(
    String group,
    String edgeNode, {
    bool confirmed = false,
  }) {
    final topic = SparkplugTopic.ncmdTopic(group, edgeNode);
    publish(
      PublishRequest(topic: topic, payload: SparkplugCodec.rebirthCommand()),
      confirmed: confirmed,
    );
    return topic;
  }

  /// Topics whose retained message we cleared, so the empty message the
  /// broker sends back isn't shown as a new value.
  final Map<String, DateTime> _cleared = {};

  /// Clears the retained message on [topic] by publishing an empty retained
  /// message. The topic leaves the tree once the broker acknowledged it.
  MqttMessageRecord deleteRetained(String topic, {bool confirmed = false}) {
    return _publish(
      PublishRequest(topic: topic, payload: Uint8List(0), retain: true, qos: 1),
      confirmed: confirmed,
      onAnswer: (d) {
        if (d.state != DeliveryState.acknowledged) return;
        _cleared[topic] = DateTime.now();
        _deleted.add(topic);
        removals++;
        tree.remove(topic);
        _log(EventLevel.info, l10n.clearedRetainedMessageOn(topic));
      },
    );
  }

  final Set<String> _deleted = {};

  /// Whether [topic] left the tree because its retained message was deleted,
  /// here or by someone else. Otherwise it was only cleared from view.
  bool wasDeleted(String topic) => _deleted.contains(topic);

  /// Clears every retained message below (and including) [node]. Returns the
  /// number of requests sent.
  int deleteRetainedSubtree(TopicNode node, {bool confirmed = false}) {
    final topics = node
        .descendants()
        .where((n) => n.knownRetained)
        .map((n) => n.path)
        .toList();
    for (final t in topics) {
      deleteRetained(t, confirmed: confirmed);
    }
    return topics.length;
  }

  /// Restores values saved by a previous app run. They populate the tree and
  /// watch list but don't count as traffic; topics that already received a
  /// live message are left alone.
  void restore(Iterable<MqttMessageRecord> records) {
    final restored = <String>{};
    for (final r in records) {
      _restoreOne(r, restored);
    }
    _restored(restored);
  }

  /// [restore] a slice at a time: a long history would stop the screen for
  /// over a second.
  Future<void> restoreInSlices(List<MqttMessageRecord> records) async {
    final restored = <String>{};
    final slices = Slices();
    final clears = _clears;
    for (final r in records) {
      // What was cleared meanwhile must not come back.
      if (_disposed || clears != _clears) return;
      _restoreOne(r, restored);
      if (slices.due) {
        _markDirty();
        await slices.pause();
      }
    }
    if (!_disposed) _restored(restored);
  }

  void _restoreOne(MqttMessageRecord r, Set<String> restored) {
    // Several records per topic (saved chart history) arrive oldest first.
    // Topics that already received live data are left alone.
    final last = tree.find(r.topic)?.last;
    if (last != null && (!last.restored || !restored.contains(r.topic))) return;
    if (_deleted.contains(r.topic)) return;
    _decodeSparkplug(r);
    _applyDecoders(r);
    tree.add(r);
    restored.add(r.topic);
  }

  void _restored(Set<String> topics) {
    if (topics.isEmpty) return;
    _log(
      EventLevel.info,
      l10n.restoredTopicValueTopicValuesFrom(topics.length),
    );
    notifyListeners();
  }

  /// Saved history of dashboard topics (for snapshots), oldest first.
  Map<String, List<MqttMessageRecord>> get chartHistoryToSave {
    if (_chartHistory == Duration.zero) return const {};
    return {
      for (final t in dashboardTopics)
        if (tree.find(t) case final n?
            when n.history.length > 1 && n.last!.payload.isNotEmpty)
          t: n.history.toList(),
    };
  }

  /// Latest message of every topic (used for snapshots).
  Iterable<MqttMessageRecord> get latestValues =>
      tree.allTopics.map((n) => n.last!);

  int _clears = 0;

  /// How often received data was deleted.
  int removals = 0;

  /// Changes whenever the stored data changes; used to skip redundant saves.
  int get dataVersion => tree.totalMessages * 31 + tree.structureVersion;

  /// Removes all received data (tree, stream, stats) but stays connected.
  /// Sparkplug metric names stay: devices only send them when they (re)start.
  void clearData() {
    removals++;
    _clears++;
    tree.clear();
    _deleted.clear();
    _stream.clear();
    _streamCost = 0;
    _streamDropped = 0;
    stats.reset();
    notifyListeners();
  }

  void clearStream() {
    _stream.clear();
    _streamCost = 0;
    _streamDropped = 0;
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
    if (_filters.add(s.filter)) _listeningSince[s.filter] = DateTime.now();
    _subStatus[s.filter] = SubscriptionStatus.pending;
    try {
      t.subscribe(s);
      _log(EventLevel.info, l10n.subscribingToQos(s.filter, s.qos));
    } catch (e) {
      _subStatus[s.filter] = SubscriptionStatus.failed;
      _log(
        EventLevel.error,
        l10n.subscribeToFailed(s.filter, MqttTransport.describeError(e)),
      );
    }
  }

  void _onSubscribeResult(String filter, bool ok) {
    final waiter = _subWaiters.remove(filter);
    if (waiter != null && !waiter.isCompleted) waiter.complete(ok);
    // Switched off or removed before the broker answered.
    if (waiter == null &&
        !_profile.subscriptions.any((s) => s.enabled && s.filter == filter)) {
      return;
    }
    _subStatus[filter] = ok
        ? SubscriptionStatus.active
        : SubscriptionStatus.failed;
    _log(
      ok ? EventLevel.success : EventLevel.error,
      ok ? l10n.subscribedTo(filter) : l10n.brokerRejectedSubscription(filter),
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
    _listeningSince.remove(filter);
    _filters.remove(filter);
    if (!isConnected) return;
    try {
      _transport?.unsubscribe(filter);
      _log(EventLevel.info, l10n.unsubscribedFrom(filter));
    } catch (e) {
      _log(
        EventLevel.warning,
        l10n.unsubscribeFromFailed(filter, MqttTransport.describeError(e)),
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
  void runSequence(PublishSequence seq, {bool confirmed = false}) {
    _checkMayPublish(confirmed);
    stopSequence();
    if (seq.steps.isEmpty) return;
    _running = seq.copy();
    _runStep = 0;
    _runRound = 0;
    _runCounter = 0;
    _runPlaceholders = PlaceholderState();
    sequenceError = null;
    _log(EventLevel.info, l10n.sequenceStarted(seq.name));
    _nextStep();
  }

  void stopSequence() {
    _runTimer?.cancel();
    _runTimer = null;
    if (_running != null) {
      _log(EventLevel.info, l10n.sequenceStopped(_running!.name));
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
        _log(EventLevel.success, l10n.sequenceFinished(seq.name));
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
        confirmed: true,
      );
    } catch (e) {
      sequenceError = e is StateError ? l10n.notConnected : '$e';
      showNotice(l10n.sequenceStopped2(seq.name, sequenceError!));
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
      ? [DashboardPage(id: '', name: l10n.dashboard2)]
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
  void _materializePages([String? name]) {
    if (_profile.dashboardPages.isNotEmpty) return;
    final first = DashboardPage(name: name ?? l10n.dashboard2);
    for (final t in _profile.dashboard) {
      if (t.page.isEmpty) t.page = first.id;
    }
    _profile.dashboardPages.add(first);
  }

  DashboardPage addPage(String name) {
    _materializePages();
    final page = DashboardPage(
      name: name.trim().isEmpty ? l10n.page : name.trim(),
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
  MqttMessageRecord publishFromTile(
    DashboardTile tile,
    String value, {
    bool confirmed = false,
  }) {
    final topic = tile.effectiveCommandTopic;
    if (topic.isEmpty) throw ArgumentError(l10n.thisTileHasNoCommandTopic);
    return publish(
      PublishRequest(
        topic: topic,
        payload: Uint8List.fromList(utf8.encode(value)),
        qos: tile.qos,
        retain: tile.retain,
      ),
      confirmed: confirmed,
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
    _lockTimer?.cancel();
    _silenceTimer?.cancel();
    _disposed = true;
    _recorder?.stop();
    _notifyTimer?.cancel();
    _cancelReconnect();
    _closeTransport();
    super.dispose();
  }
}

class _Waiting {
  _Waiting(this.record, this.onAnswer);
  final MqttMessageRecord record;
  final void Function(Delivery d)? onAnswer;
  final watch = BrokerSession.newStopwatch()..start();
}

class _PendingRequest {
  _PendingRequest(this.topic, this.correlation);
  final String topic;
  final Uint8List? correlation;
  final completer = Completer<MqttMessageRecord>();
}
