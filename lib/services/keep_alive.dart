import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'alert_notifier.dart';
import 'app_settings.dart';
import 'broker_session.dart';
import 'session_manager.dart';
import '../l10n/l10n.dart';

/// The part of the system that lets the app go on in the background.
/// Replaced in tests.
class BackgroundService {
  const BackgroundService();

  /// Calls [onEnded] when the system ends the service, not when the app does.
  void listen(void Function() onEnded) {
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.addTaskDataCallback((data) {
      if (data == _endedBySystem) onEnded();
    });
  }

  /// Returns whether the system allowed it.
  Future<bool> start(String text) async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'mqtteye_connection',
        channelName: l10n.backgroundConnection,
        channelDescription: l10n.shownWhileMqtteyeKeepsBrokerConnections,
        onlyAlertOnce: true,
        // Names the connection.
        visibility: NotificationVisibility.VISIBILITY_PRIVATE,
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
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
    final result = await FlutterForegroundTask.startService(
      serviceId: 1883,
      notificationTitle: l10n.mqtteyeIsWatching,
      notificationText: text,
      callback: _startCallback,
    );
    if (result is ServiceRequestFailure) {
      debugPrint('Background connection not started: ${result.error}');
    }
    return result is ServiceRequestSuccess;
  }

  Future<void> update(String text) =>
      FlutterForegroundTask.updateService(notificationText: text);

  Future<void> stop() => FlutterForegroundTask.stopService();

  Future<bool> isRunning() => FlutterForegroundTask.isRunningService;
}

const _endedBySystem = 'ended by system';

/// Why the app does not go on in the background although it should.
enum BackgroundProblem { endedBySystem, notAllowed }

/// Keeps MQTT connections alive while the app is in the background.
///
/// On Android this runs a foreground service (with an ongoing notification)
/// whenever the setting is on and at least one broker is connected, so the
/// OS doesn't suspend the app and drop its sockets. iOS doesn't allow
/// long-lived background sockets, so this is a no-op there.
///
/// Android 15 and later end such a service after 6 hours a day. The user is
/// told, and it starts again when the app is next opened, which is also what
/// makes Android grant new time.
class BackgroundConnection with WidgetsBindingObserver {
  BackgroundConnection(
    this._sessions,
    this._settings, {
    this.service = const BackgroundService(),
    SystemNotifications? notifications,
    bool? supported,
  }) : _notifications = notifications ?? SystemNotifications(),
       _supported = supported ?? isSupported {
    if (!_supported) return;
    service.listen(_onEnded);
    WidgetsBinding.instance.addObserver(this);
    _sessions.addListener(_sync);
    _settings.addListener(_sync);
  }

  final SessionManager _sessions;
  final AppSettings _settings;
  final BackgroundService service;
  final SystemNotifications _notifications;
  final bool _supported;
  bool _running = false;
  bool _busy = false;

  /// A sync was requested while one was running; run again afterwards.
  bool _pending = false;
  String? _lastText;

  /// Set until the app is opened again.
  final problem = ValueNotifier<BackgroundProblem?>(null);

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResumed();
  }

  Future<void> _onResumed() async {
    // The system may have ended it without a word.
    if (_running && !await service.isRunning()) {
      _running = false;
      _lastText = null;
      _tell();
    } else if (problem.value == null) {
      return;
    } else if (problem.value == BackgroundProblem.endedBySystem) {
      _tell();
    }
    problem.value = null;
    await _sync();
  }

  /// In the app as well: notifications may be switched off.
  void _tell() {
    for (final s in _sessions.sessions) {
      if (s.state != SessionState.disconnected) {
        s.warn(l10n.backgroundEndedNote);
      }
    }
  }

  void _onEnded() {
    _running = false;
    _lastText = null;
    problem.value = BackgroundProblem.endedBySystem;
    _notifications.show(
      title: l10n.backgroundEndedTitle,
      body: l10n.backgroundEndedByAndroid,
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

  /// What the ongoing notification says. Never "connected" while it isn't.
  String _text(List<BrokerSession> active) {
    final connected = active.where((s) => s.isConnected).length;
    if (active.length > 1) {
      return connected == active.length
          ? l10n.connectedToBrokers(connected)
          : l10n.backgroundConnectedOf(connected, active.length);
    }
    final name = active.single.profile.name;
    return connected == 1
        ? l10n.connectedTo2(name)
        : l10n.backgroundReconnecting(name);
  }

  Future<void> _syncOnce() async {
    try {
      final active = _sessions.sessions
          .where((s) => s.state != SessionState.disconnected)
          .toList();
      if (_settings.backgroundConnection && active.isNotEmpty) {
        // Android refuses a new start from the background.
        if (problem.value != null) return;
        final text = _text(active);
        if (!_running) {
          _running = await service.start(text);
          if (!_running) problem.value = BackgroundProblem.notAllowed;
        } else if (text != _lastText) {
          await service.update(text);
        }
        _lastText = text;
      } else {
        problem.value = null;
        if (!_running) return;
        await service.stop();
        _running = false;
        _lastText = null;
      }
    } catch (e) {
      debugPrint('Background connection service error: $e');
    }
  }

  void dispose() {
    if (!_supported) return;
    WidgetsBinding.instance.removeObserver(this);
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
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    if (isTimeout) FlutterForegroundTask.sendDataToMain(_endedBySystem);
  }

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
