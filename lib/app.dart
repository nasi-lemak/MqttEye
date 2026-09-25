import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/app_settings.dart';
import 'services/session_manager.dart';
import 'ui/screens/connections_screen.dart';
import 'ui/theme.dart';

class MqttEyeApp extends StatefulWidget {
  const MqttEyeApp({super.key});

  @override
  State<MqttEyeApp> createState() => _MqttEyeAppState();
}

class _MqttEyeAppState extends State<MqttEyeApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    return MaterialApp(
      title: 'MqttEye',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      home: const ConnectionsScreen(),
    );
  }
}
