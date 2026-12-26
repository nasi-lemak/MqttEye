import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

import 'broker_session.dart';
import 'session_manager.dart';

/// Notices a lost or new network, and connections that died without a word,
/// long before the keep-alive does.
///
/// Dart can't tell about network changes, so the device's own addresses are
/// compared every few seconds. That sends nothing and needs no permission.
class NetworkWatch with WidgetsBindingObserver {
  NetworkWatch(this._sessions, {Future<Set<String>> Function()? addresses})
    : _addresses = addresses ?? _ownAddresses {
    WidgetsBinding.instance.addObserver(this);
    _sessions.addListener(_schedule);
    _schedule();
  }

  final SessionManager _sessions;
  final Future<Set<String>> Function() _addresses;

  static const inFront = Duration(seconds: 3);
  static const behind = Duration(seconds: 20);

  /// How long a connection may be silent, while someone is looking at it,
  /// before the broker is asked whether it is still there.
  static const quiet = Duration(seconds: 15);

  Timer? _timer;
  Duration? _every;
  Set<String>? _last;
  bool _looking = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sessions.attended = true;
    } else if (state == AppLifecycleState.paused) {
      _sessions.attended = false;
    }
    _schedule();
  }

  /// Runs only while a connection is wanted.
  void _schedule() {
    final wanted = _sessions.sessions.any(
      (s) => !s.isReplay && s.state != SessionState.disconnected,
    );
    final every = !wanted
        ? null
        : _sessions.attended
        ? inFront
        : behind;
    if (every == _every) return;
    _every = every;
    _timer?.cancel();
    if (every == null) {
      _last = null;
      return;
    }
    _timer = Timer.periodic(every, (_) => look());
    if (_last == null) look();
  }

  @visibleForTesting
  Future<void> look() async {
    if (_looking) return;
    _looking = true;
    try {
      final now = await _addresses();
      final before = _last;
      _last = now;
      if (before != null &&
          (before.length != now.length || !before.containsAll(now))) {
        _sessions.networkChanged(online: now.isNotEmpty);
      }
    } on Exception {
      // Some devices don't allow it. The keep-alive remains.
    } finally {
      _looking = false;
    }
    if (_sessions.attended) _sessions.checkQuiet(quiet);
  }

  static Future<Set<String>> _ownAddresses() async => {
    for (final i in await NetworkInterface.list())
      for (final a in i.addresses)
        // Temporary IPv6 addresses change by themselves: their network counts.
        a.type == InternetAddressType.IPv6
            ? '${i.name} ${a.rawAddress.take(8).join('.')}'
            : '${i.name} ${a.address}',
  };

  void dispose() {
    _timer?.cancel();
    _sessions.removeListener(_schedule);
    WidgetsBinding.instance.removeObserver(this);
  }
}
