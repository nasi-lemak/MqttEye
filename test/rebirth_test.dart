import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/broker_session.dart';

import 'fake_transport.dart';

void main() {
  test('edge node of topics and branches', () {
    expect(SparkplugTopic.edgeNodeOf('spBv1.0/Plant1/NDATA/Line3'), (
      'Plant1',
      'Line3',
    ));
    expect(SparkplugTopic.edgeNodeOf('spBv1.0/Plant1/DDATA/Line3/Motor'), (
      'Plant1',
      'Line3',
    ));
    expect(SparkplugTopic.edgeNodeOf('spBv1.0/Plant1/NBIRTH'), isNull);
    expect(SparkplugTopic.edgeNodeOf('spBv1.0/STATE/host'), isNull);
    expect(SparkplugTopic.edgeNodeOf('other/a/b/c'), isNull);
    expect(SparkplugTopic.ncmdTopic('G', 'E'), 'spBv1.0/G/NCMD/E');
  });

  test('rebirth command payload', () {
    final p = SparkplugCodec.decode(
      SparkplugCodec.rebirthCommand(timestamp: 5),
    );
    expect(p.timestamp, 5);
    final m = p.metrics.single;
    expect(m.name, 'Node Control/Rebirth');
    expect(m.datatype, 11);
    expect(m.value, true);
  });

  test('session publishes NCMD to the edge node', () async {
    FakeTransport.created.clear();
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    await s.connect();
    expect(
      s.requestSparkplugRebirth('Plant1', 'Line3'),
      'spBv1.0/Plant1/NCMD/Line3',
    );
    final req = FakeTransport.created.single.publishedRequests.single;
    expect(req.topic, 'spBv1.0/Plant1/NCMD/Line3');
    expect(req.retain, isFalse);
    expect(
      SparkplugCodec.decode(req.payload).metrics.single.name,
      'Node Control/Rebirth',
    );
    s.dispose();
  });
}
