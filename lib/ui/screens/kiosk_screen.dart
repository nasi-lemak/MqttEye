import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../services/broker_session.dart';
import '../../services/keep_alive.dart';
import '../theme.dart';
import '../widgets/publish_safety.dart';
import 'dashboard_tab.dart';
import '../../l10n/l10n.dart';

/// Full-screen dashboard for a wall-mounted tablet or a workbench: no
/// system bars, screen kept on, controls still work. Hold the clock to
/// leave.
class KioskScreen extends StatefulWidget {
  const KioskScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  State<KioskScreen> createState() => _KioskScreenState();
}

class _KioskScreenState extends State<KioskScreen> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _hint() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.holdTheClockToLeaveKiosk),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _hint();
      },
      child: KeepScreenOn(
        enabled: true,
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.session.profile.name,
                              style: theme.textTheme.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                            ConnectionFlags(session: widget.session),
                          ],
                        ),
                      ),
                      ListenableBuilder(
                        listenable: widget.session,
                        builder: (context, _) =>
                            _StatusDot(state: widget.session.state),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        key: const ValueKey('kiosk-exit'),
                        onTap: _hint,
                        onLongPress: () => Navigator.of(context).pop(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 56,
                            minHeight: 48,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            Fmt.time(
                              DateTime.now(),
                              millis: false,
                            ).substring(0, 5),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: DashboardTab(session: widget.session, kiosk: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.state});
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (state) {
      SessionState.connected => (context.colors.success, l10n.connected),
      SessionState.connecting ||
      SessionState.reconnecting => (context.colors.warning, l10n.reconnecting),
      _ => (context.colors.danger, l10n.offline),
    };
    return Tooltip(
      message: label,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
