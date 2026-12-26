import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/alerts_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

int _id = 0;
MqttMessageRecord rec(
  String topic,
  String payload, {
  bool retain = false,
  DateTime? at,
}) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(payload)),
  qos: 0,
  retain: retain,
  timestamp: at ?? DateTime.now(),
);

void main() {
  group('AlertRule.evaluate', () {
    test('numeric thresholds on plain and JSON payloads', () {
      final above = AlertRule(
        topicFilter: 'sensors/+/temp',
        condition: AlertCondition.above,
        value: '30',
      );
      expect(above.evaluate(rec('sensors/a/temp', '31.5'), null), '31.5');
      expect(above.evaluate(rec('sensors/a/temp', '29'), null), isNull);
      expect(above.evaluate(rec('other/a/temp', '99'), null), isNull);
      expect(above.evaluate(rec('sensors/a/temp', 'n/a'), null), isNull);

      final below = AlertRule(
        topicFilter: 'dev',
        field: 'battery',
        condition: AlertCondition.below,
        value: '20',
      );
      expect(below.evaluate(rec('dev', '{"battery": 15}'), null), 15);
      expect(below.evaluate(rec('dev', '{"battery": 80}'), null), isNull);
    });

    test('equals, contains, changed and any', () {
      final eq = AlertRule(
        topicFilter: 'x/status',
        condition: AlertCondition.equals,
        value: 'offline',
      );
      expect(eq.evaluate(rec('x/status', 'OFFLINE'), null), 'OFFLINE');
      expect(eq.evaluate(rec('x/status', 'online'), null), isNull);

      final ne = AlertRule(
        topicFilter: 'x',
        condition: AlertCondition.notEquals,
        value: '1',
      );
      expect(ne.evaluate(rec('x', '1.0'), null), isNull);
      expect(ne.evaluate(rec('x', '2'), null), '2');

      final contains = AlertRule(
        topicFilter: 'log/#',
        condition: AlertCondition.contains,
        value: 'error',
      );
      expect(
        contains.evaluate(rec('log/app', 'Fatal ERROR here'), null),
        isNotNull,
      );

      final changed = AlertRule(
        topicFilter: 'door',
        condition: AlertCondition.changed,
      );
      expect(
        changed.evaluate(rec('door', 'open'), rec('door', 'closed')),
        'open',
      );
      expect(
        changed.evaluate(rec('door', 'open'), rec('door', 'open')),
        isNull,
      );
      expect(changed.evaluate(rec('door', 'open'), null), isNull);

      final any = AlertRule(topicFilter: '#', condition: AlertCondition.any);
      expect(any.evaluate(rec('a/b', ''), null), isNotNull);
    });

    test('retained, restored and disabled messages are skipped', () {
      final r = AlertRule(topicFilter: '#', condition: AlertCondition.any);
      expect(r.evaluate(rec('a', 'x', retain: true), null), isNull);
      r.ignoreRetained = false;
      expect(r.evaluate(rec('a', 'x', retain: true), null), isNotNull);
      r.enabled = false;
      expect(r.evaluate(rec('a', 'x'), null), isNull);
    });
  });

  test('session fires alerts with cooldown per topic', () {
    final s = BrokerSession(
      profile: ConnectionProfile(
        name: 'Plant',
        host: 'h',
        alerts: [
          AlertRule(
            name: 'Hot',
            topicFilter: 'temp/+',
            condition: AlertCondition.above,
            value: '80',
            cooldownSeconds: 60,
          ),
        ],
      ),
      transportFactory: FakeTransport.factory,
    );
    final fired = <AlertEvent>[];
    s.onAlert = fired.add;
    final t0 = DateTime(2026, 1, 1, 12);
    s.ingest(rec('temp/a', '85', at: t0));
    s.ingest(rec('temp/a', '90', at: t0.add(const Duration(seconds: 10))));
    s.ingest(rec('temp/b', '95', at: t0.add(const Duration(seconds: 10))));
    s.ingest(rec('temp/a', '70', at: t0.add(const Duration(seconds: 70))));
    s.ingest(rec('temp/a', '99', at: t0.add(const Duration(seconds: 80))));
    expect(fired.map((e) => '${e.topic}=${e.value}'), [
      'temp/a=85',
      'temp/b=95',
      'temp/a=99',
    ]);
    expect(fired.first.connection, 'Plant');
    expect(s.unseenAlerts, 3);
    s.markAlertsSeen();
    expect(s.unseenAlerts, 0);
    expect(s.alertLog.first.value, '99');
    s.dispose();
  });

  test('rules persist through profile JSON', () {
    final p = ConnectionProfile(
      host: 'h',
      alerts: [
        AlertRule(
          topicFilter: 'a/#',
          condition: AlertCondition.changed,
          notify: false,
        ),
      ],
    );
    final c = ConnectionProfile.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(c.alerts.single.topicFilter, 'a/#');
    expect(c.alerts.single.condition, AlertCondition.changed);
    expect(c.alerts.single.notify, isFalse);
  });

  testWidgets('alerts screen lists rules and history', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        alerts: [
          AlertRule(
            name: 'Door open',
            topicFilter: 'door',
            condition: AlertCondition.equals,
            value: 'open',
          ),
        ],
      ),
      transportFactory: FakeTransport.factory,
    );
    s.ingest(rec('door', 'open'));
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(home: AlertsScreen(session: s)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Door open'), findsOneWidget);
    await tester.tap(find.textContaining('History'));
    await tester.pumpAndSettle();
    expect(find.text('door = open'), findsOneWidget);
    s.dispose();
  });
}
