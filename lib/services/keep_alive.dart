import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app_settings.dart';
import 'broker_session.dart';
import 'session_manager.dart';
import '../l10n/l10n.dart';

/// Keeps MQTT connections alive while the app is in the background.
///
/// On Android this runs a foreground service (with an ongoing notification)
/// whenever the setting is on and at least one broker is connected, so the
/// OS doesn't suspend the app and drop its sockets. iOS doesn't allow
/// long-lived background sockets, so this is a no-op there.
class BackgroundConnection {
  BackgroundConnection(this._sessions, this._settings) {
    if (!isSupported) return;
    _sessions.addListener(_sync);
    _settings.addListener(_sync);
  }

  final SessionManager _sessions;
  final AppSettings _settings;
  bool _running = false;
  bool _busy = false;

  /// A sync was requested while one was running; run again afterwards.
  bool _pending = false;
  String? _lastText;

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static bool _initialized = false;

  static void _init() {
    if (_initialized) return;
    _initialized = true;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'mqtteye_connection',
        channelName: l10n.backgroundConnection,
        channelDescription: l10n.shownWhileMqtteyeKeepsBrokerConnections,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> _sync() async {
    if (_busy) {
      _pending = true;
      return;
    }
    _busy = true;
    try {
      do {
        _pending = false;
        await _syncOnce();
      } while (_pending);
    } finally {
      _busy = false;
    }
  }

  Future<void> _syncOnce() async {
    try {
      final connected = _sessions.sessions
          .where((s) => s.state != SessionState.disconnected)
          .toList();
      final want = _settings.backgroundConnection && connected.isNotEmpty;
      if (want) {
        final text = connected.length == 1
            ? l10n.connectedTo2(connected.first.profile.name)
            : l10n.connectedToBrokers(connected.length);
        if (!_running) {
          _init();
          final perm =
              await FlutterForegroundTask.checkNotificationPermission();
          if (perm != NotificationPermission.granted) {
            await FlutterForegroundTask.requestNotificationPermission();
          }
          await FlutterForegroundTask.startService(
            serviceId: 1883,
            notificationTitle: l10n.mqtteyeIsWatching,
            notificationText: text,
            callback: _startCallback,
          );
          _running = true;
        } else if (text != _lastText) {
          await FlutterForegroundTask.updateService(notificationText: text);
        }
        _lastText = text;
      } else if (_running) {
        await FlutterForegroundTask.stopService();
        _running = false;
        _lastText = null;
      }
    } catch (e) {
      debugPrint('Background connection service error: $e');
    }
  }

  void dispose() {
    if (!isSupported) return;
    _sessions.removeListener(_sync);
    _settings.removeListener(_sync);
  }
}

@pragma('vm:entry-point')
void _startCallback() {
  FlutterForegroundTask.setTaskHandler(_IdleTaskHandler());
}

/// The service only needs to exist to keep the process alive; all MQTT work
/// continues in the main isolate.
class _IdleTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationPressed() => FlutterForegroundTask.launchApp();
}

/// Keeps the display on while [child] is visible, if enabled in settings.
class KeepScreenOn extends StatefulWidget {
  const KeepScreenOn({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState extends State<KeepScreenOn> {
  /// Several screens can want the screen on at once (a session and a
  /// kiosk on top of it); only the last one to leave turns it off.
  static int _holders = 0;

  static void _hold(bool on) {
    final before = _holders;
    _holders = (_holders + (on ? 1 : -1)).clamp(0, 1 << 20);
    if (before == 0 && _holders > 0) _apply(true);
    if (before > 0 && _holders == 0) _apply(false);
  }

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _hold(true);
  }

  @override
  void didUpdateWidget(KeepScreenOn old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _hold(widget.enabled);
  }

  @override
  void dispose() {
    if (widget.enabled) _hold(false);
    super.dispose();
  }

  static Future<void> _apply(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Not available (tests, unsupported platform).
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
