import 'dart:typed_data';

import '../core/payload_codec.dart';

/// What is known about a message this app published.
enum DeliveryState {
  /// Handed to the connection. MQTT never confirms QoS 0.
  sent,

  /// QoS 1 or 2: the broker hasn't answered yet.
  waiting,

  /// The broker completed the QoS 1 or 2 handshake. Says nothing about
  /// whether a device received or acted on it.
  acknowledged,

  /// An MQTT 5 broker refused it.
  rejected,

  /// No answer in time. One may still arrive.
  timedOut,

  /// The connection ended before the broker answered: it may or may not have
  /// the message.
  unknown,
}

class Delivery {
  Delivery(this.state);

  DeliveryState state;

  /// The broker's reason for [DeliveryState.rejected].
  String? reason;

  /// MQTT 5: the broker had nobody to pass the message on to.
  bool noSubscribers = false;

  /// How long the broker took to answer.
  Duration? answeredAfter;

  bool get isFinal =>
      state != DeliveryState.waiting && state != DeliveryState.timedOut;
}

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

  /// Set for messages published live by this app.
  Delivery? delivery;

  int get size => payload.length;

  DecodedPayload? _decoded;

  /// Lazily decoded payload (text / JSON / binary detection).
  DecodedPayload get decoded => _decoded ??= PayloadCodec.decode(payload);

  /// Whether the payload starts like JSON but is none. Leaves nothing decoded
  /// behind: this is asked of every topic, also those nobody looks at.
  late final bool isBrokenJson = () {
    if (_decoded case final d?) return d.isBrokenJson;
    // Anything but { or [ needs no decoding to know.
    final first = payload.isEmpty ? 0 : payload.first;
    return (first == 0x7b || first == 0x5b || first == 0x20 || first == 0x0a) &&
        size <= 256 * 1024 &&
        PayloadCodec.decode(payload).isBrokenJson;
  }();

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

  /// `2026-12-26T18:20:31.123+08:00`: whoever gets the file may be elsewhere.
  static String _withZone(DateTime t) {
    final s = t.toIso8601String();
    if (t.isUtc) return s;
    final o = t.timeZoneOffset;
    String two(int n) => '${n.abs()}'.padLeft(2, '0');
    return '$s${o.isNegative ? '-' : '+'}${two(o.inHours)}:${two(o.inMinutes % 60)}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': topic,
    'timestamp': _withZone(timestamp),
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
