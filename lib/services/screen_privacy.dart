import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tells the platform to hide the app's content from the app switcher.
///
/// Android: FLAG_SECURE, which also blocks screenshots and screen sharing.
/// iOS: a plain cover while the app is inactive; screenshots stay possible,
/// iOS offers no way to prevent them.
class ScreenPrivacy {
  ScreenPrivacy._();

  static const _channel = MethodChannel('mqtteye/privacy');

  static Future<void> apply(bool hide) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('hideContent', hide);
    } on MissingPluginException {
      // Tests and desktop builds.
    }
  }
}
