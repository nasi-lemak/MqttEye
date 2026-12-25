import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alert_rule.dart';
import 'broker_session.dart';
import 'session_manager.dart';
import '../l10n/l10n.dart';

/// Shows fired alerts: a snackbar while the app is in front and a system
/// notification otherwise (for rules with notifications enabled).
class AlertNotifier {
  AlertNotifier(
    this._sessions, {
    required this.messengerKey,
    this.onOpen,
    this.discreet,
    SystemNotifications? system,
  }) : _system = system ?? SystemNotifications() {
    _sub = _sessions.alerts.listen(_onAlert);
    _sessions.addListener(_watchConnections);
  }

  /// Whether the user wants the app's content hidden from others. System
  /// notifications then don't say what happened.
  final bool Function()? discreet;

  final Map<String, Timer> _lost = {};
  final Set<String> _wasConnected = {};
  static const _lostAfter = Duration(minutes: 2);

  /// Someone who relies on alerts must learn that none can come any more.
  void _watchConnections() {
    final present = <String>{};
    for (final s in _sessions.sessions) {
      final id = s.profile.id;
      present.add(id);
      if (s.isConnected) {
        _wasConnected.add(id);
        _lost.remove(id)?.cancel();
        continue;
      }
      if (!_wasConnected.contains(id)) continue;
      if (s.state == SessionState.disconnected) {
        _wasConnected.remove(id);
        _lost.remove(id)?.cancel();
        // Given up, for example because the login is refused now.
        if (s.error != null) _tellLost(s);
      } else {
        _lost[id] ??= Timer(_lostAfter, () {
          _lost.remove(id);
          _wasConnected.remove(id); // once
          _tellLost(s);
        });
      }
    }
    _wasConnected.removeWhere((id) => !present.contains(id));
    _lost.removeWhere((id, t) {
      if (present.contains(id)) return false;
      t.cancel();
      return true;
    });
  }

  void _tellLost(BrokerSession s) {
    // In front, the app shows it itself.
    if (_inForeground || !s.alertRules.any((r) => r.enabled && r.notify)) {
      return;
    }
    _system.show(
      title: l10n.connectionLostNoAlerts,
      body: l10n.connectionLostNoAlertsDetail(s.profile.name),
    );
  }

  final SessionManager _sessions;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final SystemNotifications _system;

  /// Opens the alert list for a connection (from the snackbar action).
  final void Function(String profileId)? onOpen;
  StreamSubscription<AlertEvent>? _sub;

  bool get _inForeground {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  void _onAlert(AlertEvent e) {
    final text = '${e.rule.displayName}\n${e.describe()}';
    if (_inForeground) {
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.amber),
                const SizedBox(width: 10),
                Expanded(child: Text(text, maxLines: 3)),
              ],
            ),
            persist: false,
            duration: const Duration(seconds: 5),
            action: onOpen == null
                ? null
                : SnackBarAction(
                    label: l10n.view,
                    onPressed: () => onOpen!(e.profileId),
                  ),
          ),
        );
    } else if (e.rule.notify) {
      final hide = discreet?.call() ?? false;
      _system.show(
        title: hide ? 'MqttEye' : '${e.connection}: ${e.rule.displayName}',
        body: hide ? l10n.alertHiddenContent : e.describe(),
      );
    }
  }

  void dispose() {
    _sub?.cancel();
    _sessions.removeListener(_watchConnections);
    for (final t in _lost.values) {
      t.cancel();
    }
  }
}

/// Thin wrapper around flutter_local_notifications.
class SystemNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _id = 0;

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _init() async {
    if (_ready || !isSupported) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Asks for permission to post notifications (Android 13+, iOS).
  Future<void> requestPermission() async {
    if (!isSupported) return;
    try {
      await _init();
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true, badge: true);
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  /// Whether the system shows notifications of this app; null if unknown.
  Future<bool?> allowed() async {
    if (!isSupported) return null;
    try {
      await _init();
      if (Platform.isAndroid) {
        return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.areNotificationsEnabled();
      }
      final p = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return p?.isEnabled;
    } catch (e) {
      debugPrint('Notification permission unknown: $e');
      return null;
    }
  }

  Future<void> show({required String title, required String body}) async {
    if (!isSupported) return;
    try {
      await _init();
      await _plugin.show(
        id: _id++ % 1000,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'mqtteye_alerts',
            l10n.alerts,
            channelDescription: l10n.alertsFromYourMqttRules,
            importance: Importance.high,
            priority: Priority.high,
            // On the lock screen as the phone's settings say.
            visibility: NotificationVisibility.private,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}
