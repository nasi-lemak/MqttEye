import 'package:flutter/material.dart';

import '../../services/app_lock.dart';
import '../../l10n/l10n.dart';

/// Covers the whole app while [lock] is locked and asks to unlock.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.lock, required this.child});
  final AppLock lock;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  bool _prompted = false;

  void _maybePrompt() {
    final lock = widget.lock;
    if (!lock.locked) {
      _prompted = false;
      return;
    }
    if (_prompted || lock.authenticating) return;
    _prompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => lock.unlock());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.lock,
      builder: (context, _) {
        _maybePrompt();
        final locked = widget.lock.locked;
        return Stack(
          children: [
            // Keep the app alive (connections, state) underneath.
            Offstage(offstage: locked, child: widget.child),
            if (locked) _LockedView(lock: widget.lock),
          ],
        );
      },
    );
  }
}

class _LockedView extends StatelessWidget {
  const _LockedView({required this.lock});
  final AppLock lock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(l10n.mqtteyeIsLocked, style: theme.textTheme.titleLarge),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: lock.authenticating ? null : lock.unlock,
                icon: const Icon(Icons.fingerprint),
                label: Text(l10n.unlock),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
