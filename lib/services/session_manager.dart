import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/alert_rule.dart';
import '../models/connection_profile.dart';
import 'app_settings.dart';
import 'broker_session.dart';
import 'profile_store.dart';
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
    if (snapshots != null) {
      _autosave = Timer.periodic(const Duration(minutes: 1), (_) => saveAll());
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

  final _alerts = StreamController<AlertEvent>.broadcast();

  /// Alerts fired by any session.
  Stream<AlertEvent> get alerts => _alerts.stream;

  int get connectedCount => _sessions.values.where((s) => s.isConnected).length;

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
      final snap = snapshots;
      if (snap != null && _settings.rememberValues) {
        snap.load(profile.id).then((records) {
          if (_sessions[profile.id] == s) s.restore(records);
        });
      }
      // May be called during build; notify afterwards.
      Future.microtask(notifyListeners);
      return s;
    });
  }

  void _onSessionChanged() {
    // Only bubble up connection state changes, not message traffic.
    final summary = _sessions.values.map((s) => s.state.index).join();
    if (summary != _stateSummary) {
      _stateSummary = summary;
      notifyListeners();
    }
  }

  String _stateSummary = '';

  /// Saves the latest topic values of every session that changed.
  Future<void> saveAll() async {
    final snap = snapshots;
    if (snap == null || !_settings.rememberValues) return;
    for (final e in _sessions.entries.toList()) {
      final version = e.value.dataVersion;
      if (_savedVersion[e.key] == version) continue;
      _savedVersion[e.key] = version;
      await snap.save(
        e.key,
        e.value.latestValues.toList(),
        history: e.value.chartHistoryToSave,
      );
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

  /// Closes the session and deletes its saved values (profile deleted).
  Future<void> forget(String profileId) async {
    await close(profileId);
    _savedVersion.remove(profileId);
    await snapshots?.delete(profileId);
  }

  /// Retries any session waiting to reconnect (e.g. when the app returns to
  /// the foreground and the network is likely back).
  void resumeAll() {
    for (final s in _sessions.values) {
      if (s.state == SessionState.reconnecting) s.reconnectNow();
    }
  }

  void _syncProfiles() {
    for (final id in _sessions.keys.toList()) {
      final p = _store.byId(id);
      if (p == null) {
        forget(id);
      } else if (!identical(p, _sessions[id]!.profile)) {
        _sessions[id]!.profile = p;
      }
    }
  }

  void _syncSettings() {
    if (!_settings.rememberValues) {
      for (final id in _sessions.keys) {
        snapshots?.delete(id);
      }
      _savedVersion.clear();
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
