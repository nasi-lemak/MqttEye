import 'package:flutter/foundation.dart';

import '../models/connection_profile.dart';
import 'app_settings.dart';
import 'broker_session.dart';
import 'profile_store.dart';

/// Owns one [BrokerSession] per profile so several brokers can be connected
/// at the same time.
class SessionManager extends ChangeNotifier {
  SessionManager(this._store, this._settings, {this.transportFactory}) {
    _store.addListener(_syncProfiles);
    _settings.addListener(_syncSettings);
  }

  final ProfileStore _store;
  final AppSettings _settings;
  final TransportFactory? transportFactory;
  final Map<String, BrokerSession> _sessions = {};

  Iterable<BrokerSession> get sessions => _sessions.values;

  int get connectedCount => _sessions.values.where((s) => s.isConnected).length;

  BrokerSession? existing(String profileId) => _sessions[profileId];

  /// Returns the session for [profile], creating it if needed.
  BrokerSession sessionFor(ConnectionProfile profile) {
    return _sessions.putIfAbsent(profile.id, () {
      final s = BrokerSession(
        profile: profile,
        historyPerTopic: _settings.historyPerTopic,
        streamLimit: _settings.streamLimit,
        onProfileChanged: _store.touch,
        transportFactory: transportFactory,
      );
      s.addListener(_onSessionChanged);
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

  Future<void> close(String profileId) async {
    final s = _sessions.remove(profileId);
    if (s == null) return;
    s.removeListener(_onSessionChanged);
    await s.disconnect();
    s.dispose();
    notifyListeners();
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
        close(id);
      } else if (!identical(p, _sessions[id]!.profile)) {
        _sessions[id]!.profile = p;
      }
    }
  }

  void _syncSettings() {
    for (final s in _sessions.values) {
      s.tree.applyHistoryLimit(_settings.historyPerTopic);
      s.streamLimit = _settings.streamLimit;
    }
  }

  @override
  void dispose() {
    _store.removeListener(_syncProfiles);
    _settings.removeListener(_syncSettings);
    for (final s in _sessions.values) {
      s.dispose();
    }
    _sessions.clear();
    super.dispose();
  }
}
