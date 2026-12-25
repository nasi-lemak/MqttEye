import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alert_rule.dart';
import 'session_manager.dart';
import '../l10n/l10n.dart';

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
      _system.show(
        title: '${e.connection}: ${e.rule.displayName}',
        body: e.describe(),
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
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}
