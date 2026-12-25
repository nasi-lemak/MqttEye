import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../l10n/l10n.dart';

/// Shared access signature tokens for Azure IoT Hub device authentication.
class AzureSas {
  AzureSas._();

  static const apiVersion = '2021-04-12';

  /// Username Azure IoT Hub expects over MQTT.
  static String username(String hubHost, String deviceId) =>
      '$hubHost/$deviceId/?api-version=$apiVersion';

  /// Builds `SharedAccessSignature sr=...&sig=...&se=...` for [deviceId]
  /// using the base64 device key, valid until [expiry].
  static String token({
    required String hubHost,
    required String deviceId,
    required String keyBase64,
    required DateTime expiry,
  }) {
    final resource = Uri.encodeComponent('$hubHost/devices/$deviceId');
    final se = expiry.millisecondsSinceEpoch ~/ 1000;
    final List<int> key;
    try {
      key = base64Decode(keyBase64.trim());
    } on FormatException {
      throw FormatException(l10n.theDeviceKeyIsNotValid);
    }
    final sig = base64Encode(
      Hmac(sha256, key).convert(utf8.encode('$resource\n$se')).bytes,
    );
    return 'SharedAccessSignature sr=$resource&sig=${Uri.encodeComponent(sig)}&se=$se';
  }
}
