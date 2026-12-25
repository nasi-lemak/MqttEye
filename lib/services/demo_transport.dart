import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../core/sparkplug.dart';
import '../core/topic_matcher.dart';
import '../models/connection_profile.dart';
import 'mqtt_transport.dart';
import '../l10n/l10n.dart';

/// A small simulated broker with a home, a factory line and a few devices
/// that answer commands. Runs entirely in memory: it never opens a socket.
///
/// It behaves like a real broker where the app can tell the difference:
/// subscriptions are matched, retained messages are kept and replayed, live
/// deliveries carry no retain flag, and QoS 1/2 publishes are acknowledged.
class DemoTransport extends MqttTransport {
  DemoTransport(super.profile, {int seed = 7}) : _random = Random(seed);

  final Random _random;
  final _retained = <String, Uint8List>{};
  final _subscriptions = <String, SubscriptionSpec>{};
  final _timers = <Timer>[];
  final _started = DateTime.now();
  int _packetId = 0;
  int _sparkplugSeq = 0;
  bool _open = false;

  bool _lampOn = true;
  int _brightness = 180;
  bool _pumpRunning = true;

  static const _node = 'spBv1.0/Demo Plant';

  @override
  Future<void> doConnect(String clientId) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _open = true;
    _seedRetained();
    _every(const Duration(seconds: 2), _climate);
    _every(const Duration(seconds: 1), _plant);
    _every(const Duration(seconds: 3), _sparkplug);
    _every(const Duration(seconds: 5), _zigbee);
    _every(const Duration(seconds: 10), _energy);
  }

  void _every(Duration d, void Function() f) {
    _timers.add(Timer.periodic(d, (_) => f()));
  }

  double get _t =>
      DateTime.now().difference(_started).inMilliseconds / 1000 + 100;

  double _wave(double period, double mid, double swing, [int digits = 2]) =>
      double.parse(
        (mid + swing * sin(_t / period) + _random.nextDouble() * swing / 10)
            .toStringAsFixed(digits),
      );

  void _seedRetained() {
    _put('home/hallway/thermostat/config', {
      'model': 'TH-200',
      'firmware': '3.4.1',
      'limits': {'min': 5, 'max': 30},
    }, retain: true);
    _put('zigbee2mqtt/bridge/state', {'state': 'online'}, retain: true);
    _put('home/garage/door', 'closed', retain: true);
    _put('plant/hall-2/pump-07/status', 'running', retain: true);
    _lampState();
  }

  void _climate() {
    _put('home/livingroom/climate', {
      'temperature': _wave(40, 21.4, 0.8),
      'humidity': _wave(65, 47, 4, 0).round(),
      'battery': 91,
    });
    _put('home/office/co2', '${_wave(90, 640, 120, 0).round()}');
    // This sensor stops after 40 seconds, so there is a silent device to
    // find.
    if (DateTime.now().difference(_started).inSeconds < 40) {
      _put('home/cellar/leak-sensor/level', '${_wave(20, 3, 1, 1)}');
    }
  }

  void _plant() {
    if (!_pumpRunning) return;
    _put('plant/hall-2/pump-07/pressure', '${_wave(12, 4.2, 0.35)}');
    _put(
      'plant/hall-2/assembly/line-3/robot-12/joint-4/temperature',
      '${_wave(30, 46, 6, 1)}',
    );
  }

  void _zigbee() {
    _put('zigbee2mqtt/kitchen_motion', {
      'occupancy': _random.nextInt(4) == 0,
      'illuminance': 120 + _random.nextInt(60),
      'linkquality': 90 + _random.nextInt(60),
      'battery': 76,
      'last_seen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _energy() {
    _put('tele/washer/SENSOR', {
      'Time': DateTime.now().toIso8601String().substring(0, 19),
      'ENERGY': {
        'Total': 418.2,
        'Power': _wave(25, 320, 180, 0).round(),
        'Voltage': 230,
        'Current': _wave(25, 1.4, 0.8),
      },
    });
  }

  void _birth() {
    _sparkplugSeq = 0;
    _publishRaw(
      '$_node/NBIRTH/Line3',
      SparkplugCodec.encode(
        timestamp: DateTime.now().millisecondsSinceEpoch,
        seq: 0,
        metrics: [
          SparkplugMetric(
            name: 'Node Control/Rebirth',
            alias: 0,
            datatype: 11,
            value: false,
          ),
          SparkplugMetric(
            name: 'Bearing/Temperature',
            alias: 1,
            datatype: 10,
            value: 61.2,
          ),
          SparkplugMetric(
            name: 'Motor/Speed',
            alias: 2,
            datatype: 3,
            value: 1480,
          ),
          SparkplugMetric(
            name: 'Motor/Running',
            alias: 3,
            datatype: 11,
            value: true,
          ),
        ],
      ),
    );
  }

  void _sparkplug() {
    _sparkplugSeq = (_sparkplugSeq + 1) % 256;
    _publishRaw(
      '$_node/NDATA/Line3',
      SparkplugCodec.encode(
        timestamp: DateTime.now().millisecondsSinceEpoch,
        seq: _sparkplugSeq,
        metrics: [
          SparkplugMetric(alias: 1, datatype: 10, value: _wave(18, 61, 3)),
          SparkplugMetric(
            alias: 2,
            datatype: 3,
            value: 1470 + _random.nextInt(25),
          ),
        ],
      ),
    );
  }

  void _lampState() => _put('home/livingroom/lamp/state', {
    'state': _lampOn ? 'ON' : 'OFF',
    'brightness': _brightness,
  }, retain: true);

  /// Devices that react to commands, a moment later like real ones.
  void _react(String topic, Uint8List payload) {
    void later(void Function() f) => _timers.add(
      Timer(const Duration(milliseconds: 250), () {
        if (_open) f();
      }),
    );
    final text = utf8.decode(payload, allowMalformed: true).trim();
    if (topic == 'home/livingroom/lamp/set') {
      Object? json;
      try {
        json = jsonDecode(text);
      } on FormatException {
        json = null;
      }
      final state = json is Map ? json['state'] : text;
      final brightness = json is Map ? json['brightness'] : null;
      if ('$state'.toUpperCase() == 'ON') _lampOn = true;
      if ('$state'.toUpperCase() == 'OFF') _lampOn = false;
      if ('$state'.toUpperCase() == 'TOGGLE') _lampOn = !_lampOn;
      if (brightness is num) _brightness = brightness.round().clamp(0, 254);
      later(_lampState);
    } else if (topic == 'plant/hall-2/pump-07/set') {
      _pumpRunning = text.toLowerCase() != 'stop';
      later(
        () => _put(
          'plant/hall-2/pump-07/status',
          _pumpRunning ? 'running' : 'stopped',
          retain: true,
        ),
      );
    } else if (topic == '$_node/NCMD/Line3') {
      later(_birth);
    }
  }

  void _put(String topic, Object value, {bool retain = false}) => _publishRaw(
    topic,
    Uint8List.fromList(
      utf8.encode(value is String ? value : jsonEncode(value)),
    ),
    retain: retain,
  );

  void _publishRaw(
    String topic,
    Uint8List payload, {
    bool retain = false,
    PublishRequest? from,
  }) {
    if (retain) {
      if (payload.isEmpty) {
        _retained.remove(topic);
      } else {
        _retained[topic] = payload;
      }
    }
    final matching = _subscriptions.values.where(
      (s) => TopicMatcher.matches(s.filter, topic),
    );
    if (matching.isEmpty) return;
    emit(
      IncomingMessage(
        topic: topic,
        payload: payload,
        qos: matching.map((s) => s.qos).reduce(max).clamp(0, from?.qos ?? 0),
        retain: false,
        userProperties: from?.userProperties ?? const {},
        contentType: from?.contentType,
        responseTopic: from?.responseTopic,
        correlationData: from?.correlationData,
      ),
    );
  }

  @override
  void subscribe(SubscriptionSpec spec) {
    final first = _subscriptions.isEmpty;
    _subscriptions[spec.filter] = spec;
    scheduleMicrotask(() {
      if (!_open) return;
      onSubscribeResult?.call(spec.filter, true);
      for (final e in _retained.entries.toList()) {
        if (!TopicMatcher.matches(spec.filter, e.key)) continue;
        emit(
          IncomingMessage(topic: e.key, payload: e.value, qos: 0, retain: true),
        );
      }
      if (first) {
        _birth();
        _climate();
        _plant();
        _zigbee();
        _energy();
      }
    });
  }

  @override
  void unsubscribe(String filter) => _subscriptions.remove(filter);

  @override
  int? doPublish(PublishRequest request) {
    if (!_open) throw StateError(l10n.notConnected);
    final id = request.qos > 0 ? _packetId = _packetId % 65535 + 1 : null;
    _timers.add(
      Timer(const Duration(milliseconds: 40), () {
        if (!_open) return;
        if (id != null) {
          onPublishResult?.call(id, const PublishAck(accepted: true));
        }
        _publishRaw(
          request.topic,
          request.payload,
          retain: request.retain,
          from: request,
        );
        _react(request.topic, request.payload);
      }),
    );
    _timers.removeWhere((t) => !t.isActive);
    return id;
  }

  @override
  void disconnectClient() {
    _open = false;
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }
}
