import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'l10n/l10n.dart';

import 'services/alert_notifier.dart';
import 'services/app_lock.dart';
import 'services/app_settings.dart';
import 'services/app_shortcuts.dart';
import 'services/broker_session.dart';
import 'services/profile_store.dart';
import 'services/session_manager.dart';
import 'ui/screens/alerts_screen.dart';
import 'ui/screens/connections_screen.dart';
import 'ui/screens/session_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/app_lock_gate.dart';

class MqttEyeApp extends StatefulWidget {
  const MqttEyeApp({super.key, this.enableShortcuts = true, this.appLock});

  /// Optional app lock; null in tests.
  final AppLock? appLock;

  /// Registers app icon shortcuts (off in tests: no platform plugin).
  final bool enableShortcuts;

  @override
  State<MqttEyeApp> createState() => _MqttEyeAppState();
}

class _MqttEyeAppState extends State<MqttEyeApp> with WidgetsBindingObserver {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final _navigator = GlobalKey<NavigatorState>();
  AlertNotifier? _alerts;
  AppShortcuts? _shortcuts;

  /// Puts [l10n] into the language of the settings or the system. Everything
  /// built is built again on a change: not every text depends on the context.
  Locale _applyLanguage(String choice) {
    final locale = resolveLanguage(
      choice,
      WidgetsBinding.instance.platformDispatcher.locales,
    );
    if (useLanguage(locale)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        void rebuild(Element e) {
          e.markNeedsBuild();
          e.visitChildren(rebuild);
        }

        if (mounted) (context as Element).visitChildren(rebuild);
      });
    }
    return locale;
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void initState() {
    super.initState();
    _applyLanguage(context.read<AppSettings>().language);
    WidgetsBinding.instance.addObserver(this);
    final sessions = context.read<SessionManager>();
    _alerts = AlertNotifier(
      sessions,
      messengerKey: _messenger,
      discreet: () {
        final settings = context.read<AppSettings>();
        return settings.appLock || settings.hideContent;
      },
      onOpen: (profileId) {
        final s = sessions.existing(profileId);
        if (s == null) return;
        _navigator.currentState?.push(
          MaterialPageRoute(
            builder: (_) => AlertsScreen(session: s, initialTab: 1),
          ),
        );
      },
    );
    if (widget.enableShortcuts) {
      _shortcuts = AppShortcuts(
        context.read<ProfileStore>(),
        onOpen: _openFromShortcut,
      )..start();
    }
  }

  /// Opens a connection from an app icon shortcut, on its dashboard when it
  /// has one.
  void _openFromShortcut(String profileId) {
    // Whoever holds the phone must unlock the app before it connects.
    if (widget.appLock case final lock? when lock.locked) {
      late final VoidCallback opened;
      opened = () {
        if (lock.locked) return;
        lock.removeListener(opened);
        if (mounted) _openFromShortcut(profileId);
      };
      lock.addListener(opened);
      return;
    }
    final profile = context.read<ProfileStore>().byId(profileId);
    if (profile == null) return;
    final session = context.read<SessionManager>().sessionFor(profile);
    if (session.state == SessionState.disconnected) session.connect();
    // On a cold start the navigator may not exist yet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = _navigator.currentState;
      if (nav == null) return;
      nav.popUntil((r) => r.isFirst);
      openWorkspace(
        nav.context,
        session,
        tab: profile.dashboard.isEmpty ? null : WorkspaceTab.dashboard,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shortcuts?.dispose();
    _alerts?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Mobile OSes often kill sockets in the background; retry right away
    // instead of waiting for the back-off timer when the user comes back.
    final sessions = context.read<SessionManager>();
    if (state == AppLifecycleState.resumed) {
      sessions.resumeAll();
    } else if (state == AppLifecycleState.paused) {
      // The OS may kill the app from here on; persist the latest values.
      sessions.saveAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppSettings, ThemeMode>((s) => s.themeMode);
    final contrast = context.select<AppSettings, bool>((s) => s.contrast);
    final locale = _applyLanguage(
      context.select<AppSettings, String>((s) => s.language),
    );
    return MaterialApp(
      title: 'MqttEye',
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      scaffoldMessengerKey: _messenger,
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(contrast: contrast),
      darkTheme: AppTheme.dark(contrast: contrast),
      highContrastTheme: AppTheme.light(contrast: true),
      highContrastDarkTheme: AppTheme.dark(contrast: true),
      themeMode: mode,
      home: const ConnectionsScreen(),
      builder: widget.appLock == null
          ? null
          : (context, child) =>
                AppLockGate(lock: widget.appLock!, child: child!),
    );
  }
}
