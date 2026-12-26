import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/alert_rule.dart';
import '../models/connection_profile.dart';
import 'app_settings.dart';
import 'broker_session.dart';
import 'profile_store.dart';
import 'recorder.dart';
import 'baseline_store.dart';
import 'snapshot_store.dart';

/// Owns one [BrokerSession] per profile so several brokers can be connected
/// at the same time.
class SessionManager extends ChangeNotifier {
  SessionManager(
    this._store,
    this._settings, {
    this.transportFactory,
    this.snapshots,
    this.recordingsDir,
    this.baselines,
  }) {
    _store.addListener(_syncProfiles);
    _settings.addListener(_syncSettings);
    _known = {for (final p in _store.profiles) p.id};
    if (snapshots != null) {
      _autosave = Timer.periodic(
        const Duration(minutes: 1),
        (_) => saveAll(all: false),
      );
    }
  }

  /// Where the latest topic values are persisted between app runs.
  final SnapshotStore? snapshots;

  /// Where session recordings are written.
  final Directory? recordingsDir;

  /// Saved broker snapshots ("what changed since").
  final BaselineStore? baselines;
  Timer? _autosave;
  final Map<String, int> _savedVersion = {};

  final ProfileStore _store;
  final AppSettings _settings;
  final TransportFactory? transportFactory;
  final Map<String, BrokerSession> _sessions = {};

  Iterable<BrokerSession> get sessions => _sessions.values;

  /// The app is on the screen: connections are retried and checked more often.
  bool get attended => _attended;
  bool _attended = true;
  set attended(bool v) {
    _attended = v;
    for (final s in _sessions.values) {
      s.attended = v;
    }
  }

  void networkChanged({required bool online}) {
    for (final s in _sessions.values) {
      s.networkChanged(online: online);
    }
  }

  void checkQuiet(Duration quiet) {
    for (final s in _sessions.values) {
      s.checkQuiet(quiet);
    }
  }

  final _alerts = StreamController<AlertEvent>.broadcast();

  /// Alerts fired by any session.
  Stream<AlertEvent> get alerts => _alerts.stream;

  int get connectedCount => _sessions.values.where((s) => s.isConnected).length;

  /// Whether a connection of this app holds, or is trying to get, [clientId]
  /// at any broker: one broker can have several names.
  bool usesClientId(String clientId) => _sessions.values.any(
    (s) =>
        s.state != SessionState.disconnected &&
        (s.connectedClientId == clientId || s.profile.clientId == clientId),
  );

  BrokerSession? existing(String profileId) => _sessions[profileId];

  /// Returns the session for [profile], creating it if needed.
  BrokerSession sessionFor(ConnectionProfile profile) {
    return _sessions.putIfAbsent(profile.id, () {
      final s = BrokerSession(
        profile: profile,
        historyPerTopic: _settings.historyPerTopic,
        chartHistory: _settings.chartHistory,
        streamLimit: _settings.streamLimit,
        onProfileChanged: _store.touch,
        transportFactory: transportFactory,
      );
      s.addListener(_onSessionChanged);
      s.onAlert = _alerts.add;
      s.attended = _attended;
      final snap = snapshots;
      if (snap != null && _settings.rememberValues) {
        _restoring[profile.id] = () async {
          try {
            final records = await snap.load(profile.id);
            if (_sessions[profile.id] == s) await s.restoreInSlices(records);
          } finally {
            _restoring.remove(profile.id);
          }
        }();
      }
      // May be called during build; notify afterwards.
      Future.microtask(notifyListeners);
      return s;
    });
  }

  /// Saved values still on their way into a session. Until they are all there,
  /// saving would replace the complete file with a part of it.
  final Map<String, Future<void>> _restoring = {};

  void _onSessionChanged() {
    // Only bubble up connection state changes, not message traffic.
    final summary = _sessions.values.map((s) => s.state.index).join();
    if (summary != _stateSummary) {
      _stateSummary = summary;
      notifyListeners();
    }
  }

  String _stateSummary = '';

  /// Chart history is written at most this often, and when the app is left.
  static const _historyEvery = Duration(minutes: 10);
  final Map<String, ({DateTime at, int version, int removals})> _historySaved =
      {};

  /// Saves the latest topic values of every session that changed. [all]
  /// includes the chart history whatever its age.
  Future<void> saveAll({bool all = true}) async {
    final snap = snapshots;
    if (snap == null || !_settings.rememberValues) return;
    for (final e in _sessions.entries.toList()) {
      await _restoring[e.key];
      if (_sessions[e.key] != e.value) continue;
      final version = e.value.dataVersion;
      final removals = e.value.removals;
      final now = DateTime.now();
      final saved = _historySaved[e.key];
      final history =
          saved?.version != version &&
          (all ||
              saved == null ||
              // What was deleted must not come back from the old file.
              saved.removals != e.value.removals ||
              now.difference(saved.at) >= _historyEvery);
      if (!history && _savedVersion[e.key] == version) continue;
      final ok = await snap.save(
        e.key,
        e.value.latestValues.toList(),
        history: history ? e.value.chartHistoryToSave : null,
      );
      if (!_settings.rememberValues) {
        // Switched off while this was being written.
        await snap.deleteExcept(const {});
        return;
      }
      if (!ok) continue;
      _savedVersion[e.key] = version;
      if (history) {
        _historySaved[e.key] = (at: now, version: version, removals: removals);
      }
    }
  }

  Future<void> close(String profileId) async {
    final s = _sessions[profileId];
    if (s == null) return;
    await saveAll();
    _sessions.remove(profileId);
    s.removeListener(_onSessionChanged);
    await s.disconnect();
    s.dispose();
    notifyListeners();
  }

  /// Closes the session and deletes everything the app saved for it: last
  /// values, chart history and snapshots. Recordings are separate files the
  /// user made on purpose; see [recordingsOf].
  Future<void> forget(String profileId) async {
    _known.remove(profileId);
    await close(profileId);
    _savedVersion.remove(profileId);
    _historySaved.remove(profileId);
    await snapshots?.delete(profileId);
    await baselines?.deleteAll(profileId);
  }

  /// Connections whose data may be on disk.
  late Set<String> _known;

  /// Removes data left behind by connections that no longer exist (earlier
  /// versions kept it).
  Future<void> purgeOrphans() async {
    // Never judge by an incomplete list.
    if (!_store.loadedCompletely) return;
    final ids = {for (final p in _store.profiles) p.id};
    await snapshots?.deleteExcept(_settings.rememberValues ? ids : const {});
    await baselines?.deleteExcept(ids);
  }

  /// What is stored on this device, in bytes.
  Future<({int values, int snapshots, int recordings})> storageUse() async => (
    values: await _size(snapshots?.dir),
    snapshots: await _size(baselines?.dir),
    recordings: await _size(recordingsDir),
  );

  static Future<int> _size(Directory? dir) async {
    if (dir == null || !await dir.exists()) return 0;
    var n = 0;
    await for (final e in dir.list(recursive: true)) {
      if (e is! File) continue;
      try {
        n += await e.length();
      } on FileSystemException {
        // Deleted or replaced while counting.
      }
    }
    return n;
  }

  Future<void> deleteSavedValues() async {
    _savedVersion.clear();
    _historySaved.clear();
    await snapshots?.deleteExcept(const {});
  }

  Future<void> deleteAllSnapshots() async => baselines?.deleteExcept(const {});

  /// Deletes all recordings except those still being written.
  Future<void> deleteAllRecordings() async {
    final dir = recordingsDir;
    if (dir == null || !await dir.exists()) return;
    final open = {
      for (final s in _sessions.values)
        if (s.recording case final r?) r.file.path,
    };
    await for (final e in dir.list()) {
      if (e is File && !open.contains(e.path)) await e.delete();
    }
  }

  /// Recordings made on [profile].
  Future<List<RecordingInfo>> recordingsOf(ConnectionProfile profile) async {
    final dir = recordingsDir;
    if (dir == null) return const [];
    return [
      for (final r in await RecordingReader.list(dir))
        if (r.profileId == profile.id ||
            // Recorded by an earlier version.
            r.profileId == null &&
                r.broker == profile.uri &&
                r.connection == profile.name)
          r,
    ];
  }

  /// When the app returns to the foreground: retries sessions waiting to
  /// reconnect, and checks that the others are still connected.
  void resumeAll() {
    for (final s in _sessions.values) {
      if (s.state == SessionState.reconnecting) s.reconnectNow();
      s.checkAlive();
    }
  }

  void _syncProfiles() {
    final ids = {for (final p in _store.profiles) p.id};
    for (final id in _known.difference(ids).toList()) {
      forget(id);
    }
    _known.addAll(ids);
    for (final id in _sessions.keys.toList()) {
      final p = _store.byId(id);
      if (p != null && !identical(p, _sessions[id]!.profile)) {
        _sessions[id]!.profile = p;
      }
    }
  }

  void _syncSettings() {
    if (!_settings.rememberValues) {
      // Of every connection, open or not.
      snapshots?.deleteExcept(const {});
      _savedVersion.clear();
      _historySaved.clear();
    }
    for (final s in _sessions.values) {
      s.tree.applyHistoryLimit(_settings.historyPerTopic);
      s.chartHistory = _settings.chartHistory;
      s.streamLimit = _settings.streamLimit;
    }
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _alerts.close();
    _store.removeListener(_syncProfiles);
    _settings.removeListener(_syncSettings);
    for (final s in _sessions.values) {
      s.dispose();
    }
    _sessions.clear();
    super.dispose();
  }
}
