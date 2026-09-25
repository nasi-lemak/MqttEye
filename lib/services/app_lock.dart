import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

import 'app_settings.dart';

/// Checks the phone's fingerprint, face or screen lock; replaced in tests.
abstract class Authenticator {
  Future<bool> isAvailable();
  Future<bool> authenticate(String reason);
}

class DeviceAuthenticator implements Authenticator {
  const DeviceAuthenticator();

  @override
  Future<bool> isAvailable() async {
    try {
      return await LocalAuthentication().isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // Also allows the device PIN/pattern/passcode as a fallback.
      return await LocalAuthentication().authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      debugPrint('App lock: $e');
      return false;
    }
  }
}

/// Optional app lock: when enabled in settings, the app asks for the
/// phone's fingerprint, face or screen lock on launch and after it has
/// been in the background for longer than the grace period.
class AppLock extends ChangeNotifier with WidgetsBindingObserver {
  AppLock(
    this._settings, {
    this.authenticator = const DeviceAuthenticator(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _locked = _settings.appLock;
  }

  final AppSettings _settings;
  final Authenticator authenticator;
  final DateTime Function() _clock;

  bool _locked = false;
  bool _authenticating = false;
  DateTime? _backgroundSince;

  bool get locked => _locked && _settings.appLock;
  bool get authenticating => _authenticating;

  void attach() => WidgetsBinding.instance.addObserver(this);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system unlock dialog itself pauses the app; ignore that.
    if (_authenticating || !_settings.appLock) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundSince ??= _clock();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundSince;
      _backgroundSince = null;
      if (since != null &&
          _clock().difference(since) >=
              Duration(seconds: _settings.appLockGraceSeconds)) {
        _locked = true;
        notifyListeners();
      }
    }
  }

  /// Asks for the phone's unlock. Returns true when unlocked.
  Future<bool> unlock() async {
    if (!locked) return true;
    if (_authenticating) return false;
    _authenticating = true;
    notifyListeners();
    try {
      final ok = await authenticator.authenticate('Unlock MqttEye');
      if (ok) _locked = false;
      return ok;
    } finally {
      _authenticating = false;
      _backgroundSince = null;
      notifyListeners();
    }
  }

  /// Turns the lock on after confirming the phone can (and the user does)
  /// unlock it. Returns an error message, or null on success.
  Future<String?> enable() async {
    if (!await authenticator.isAvailable()) {
      return 'Set up a fingerprint, face unlock or screen lock on this '
          'phone first.';
    }
    _authenticating = true;
    try {
      if (!await authenticator.authenticate('Turn on app lock')) {
        return 'Not verified; app lock stays off.';
      }
    } finally {
      _authenticating = false;
    }
    _settings.appLock = true;
    _locked = false;
    notifyListeners();
    return null;
  }

  void disable() {
    _settings.appLock = false;
    _locked = false;
    notifyListeners();
  }
}
