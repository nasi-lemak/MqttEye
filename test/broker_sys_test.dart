import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/broker_sys.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/mqtt_message.dart';

var _id = 0;
void put(TopicTree t, String topic, String p) => t.add(
  MqttMessageRecord(
    id: ++_id,
    topic: topic,
    payload: Uint8List.fromList(utf8.encode(p)),
    qos: 0,
    retain: true,
    timestamp: DateTime.now(),
  ),
);

void main() {
  test('reads Mosquitto statistics with formatting and history', () {
    final t = TopicTree();
    put(t, r'$SYS/broker/version', 'mosquitto version 2.0.18');
    put(t, r'$SYS/broker/uptime', '3725 seconds');
    put(t, r'$SYS/broker/clients/connected', '4');
    put(t, r'$SYS/broker/clients/connected', '7');
    put(t, r'$SYS/broker/load/messages/received/1min', '12.5');
    put(t, r'$SYS/broker/load/bytes/received/1min', '2048');
    final v = {for (final x in BrokerSys.read(t)) x.metric.label: x};
    expect(v.keys.first, 'Version');
    expect(v['Version']!.formatted, 'mosquitto version 2.0.18');
    expect(v['Uptime']!.formatted, '1h 02m 05s');
    expect(v['Clients connected']!.formatted, '7');
    expect(v['Clients connected']!.history, [4, 7]);
    expect(v['Messages in']!.formatted, '12.5/min');
    expect(v['Data in']!.formatted, '2.0 KB/min');
  });

  test('EMQX node layout and nothing without \$SYS', () {
    final t = TopicTree();
    expect(BrokerSys.read(t), isEmpty);
    put(t, r'$SYS/brokers/emqx@127.0.0.1/version', '5.8.0');
    put(t, r'$SYS/brokers/emqx@127.0.0.1/uptime', 'not a number');
    final v = {for (final x in BrokerSys.read(t)) x.metric.label: x};
    expect(v['Version']!.formatted, '5.8.0');
    expect(v['Uptime']!.formatted, 'not a number');
    expect(v['Version']!.topic, r'$SYS/brokers/emqx@127.0.0.1/version');
  });
}
