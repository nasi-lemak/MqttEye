import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/core/tree_export.dart';
import 'package:mqtteye/models/mqtt_message.dart';

var _id = 0;
MqttMessageRecord rec(String topic, List<int> p) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(p),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  test('branch becomes nested JSON', () {
    final t = TopicTree();
    t.add(rec('home/kitchen/temperature', utf8.encode('21.5')));
    t.add(rec('home/kitchen/lamp', utf8.encode('{"state": "ON"}')));
    t.add(rec('home/kitchen', utf8.encode('online')));
    t.add(rec('home/hall/name', utf8.encode('Hall way')));
    t.add(rec('home/hall/raw', [0, 255, 1]));

    final j = TreeExport.toJson(t.find('home')!);
    expect(j, {
      'hall': {'name': 'Hall way', 'raw': 'base64:AP8B'},
      'kitchen': {
        '_value': 'online',
        'lamp': {'state': 'ON'},
        'temperature': 21.5,
      },
    });
    expect(jsonDecode(TreeExport.toText(t.find('home')!)), j);
    expect(TreeExport.toJson(t.find('home/kitchen/temperature')!), 21.5);
  });
}
