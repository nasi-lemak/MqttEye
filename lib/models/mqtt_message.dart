import 'dart:typed_data';

import '../core/payload_codec.dart';

/// A single MQTT message that was either received or published by the app.
class MqttMessageRecord {
  MqttMessageRecord({
    required this.id,
    required this.topic,
    required this.payload,
    required this.qos,
    required this.retain,
    required this.timestamp,
    this.outgoing = false,
    this.duplicate = false,
    this.userProperties = const {},
    this.contentType,
    this.responseTopic,
    this.correlationData,
    this.messageExpiryInterval,
    this.payloadFormatUtf8,
    this.restored = false,
  });

  /// Monotonic sequence number within a session.
  final int id;
  final String topic;
  final Uint8List payload;
  final int qos;
  final bool retain;
  final DateTime timestamp;

  /// True for messages published from this app.
  final bool outgoing;
  final bool duplicate;

  // MQTT 5 properties (empty / null for MQTT 3.1.1).
  final Map<String, String> userProperties;
  final String? contentType;
  final String? responseTopic;
  final Uint8List? correlationData;
  final int? messageExpiryInterval;
  final bool? payloadFormatUtf8;

  /// True for values restored from a previous app session (not live).
  final bool restored;

  int get size => payload.length;

  DecodedPayload? _decoded;

  /// Lazily decoded payload (text / JSON / binary detection).
  DecodedPayload get decoded => _decoded ??= PayloadCodec.decode(payload);

  /// Overrides payload detection, e.g. with a Sparkplug B decoding that
  /// needs session context (metric aliases).
  set decoded(DecodedPayload value) => _decoded = value;

  /// Forgets any override so the payload is detected again.
  void clearDecoded() => _decoded = null;

  bool get hasProperties =>
      userProperties.isNotEmpty ||
      contentType != null ||
      responseTopic != null ||
      correlationData != null ||
      messageExpiryInterval != null ||
      payloadFormatUtf8 != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': topic,
    'timestamp': timestamp.toIso8601String(),
    'qos': qos,
    'retain': retain,
    'direction': outgoing ? 'out' : 'in',
    'size': size,
    'payload': decoded.isBinary || decoded.isStructured
        ? PayloadCodec.toBase64(payload)
        : decoded.text,
    'encoding': decoded.isBinary || decoded.isStructured ? 'base64' : 'utf8',
    if (decoded.isStructured) 'decoded': decoded.json,
    if (userProperties.isNotEmpty) 'userProperties': userProperties,
    if (contentType != null) 'contentType': contentType,
    if (responseTopic != null) 'responseTopic': responseTopic,
  };
}
