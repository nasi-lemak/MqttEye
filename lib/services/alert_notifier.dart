import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alert_rule.dart';
import 'session_manager.dart';

/// Shows fired alerts: a snackbar while the app is in front and a system
/// notification otherwise (for rules with notifications enabled).
class AlertNotifier {
  AlertNotifier(
    this._sessions, {
    required this.messengerKey,
    this.onOpen,
    SystemNotifications? system,
  }) : _system = system ?? SystemNotifications() {
    _sub = _sessions.alerts.listen(_onAlert);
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
    final text = '${e.rule.displayName}\n${e.topicLabel} = ${e.value}';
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
            duration: const Duration(seconds: 5),
            action: onOpen == null
                ? null
                : SnackBarAction(
                    label: 'View',
                    onPressed: () => onOpen!(e.profileId),
                  ),
          ),
        );
    } else if (e.rule.notify) {
      _system.show(
        title: '${e.connection}: ${e.rule.displayName}',
        body: '${e.topicLabel} = ${e.value}',
      );
    }
  }

  void dispose() => _sub?.cancel();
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

  Future<void> show({required String title, required String body}) async {
    if (!isSupported) return;
    try {
      await _init();
      await _plugin.show(
        id: _id++ % 1000,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'mqtteye_alerts',
            'Alerts',
            channelDescription: 'Alerts from your MQTT rules',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}
