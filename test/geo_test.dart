import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/geo.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/map_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _id = 0;
MqttMessageRecord rec(String topic, Object json) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(jsonEncode(json))),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  test('finds coordinates in common payload shapes', () {
    // OwnTracks
    expect(
      GeoExtract.find({
        '_type': 'location',
        'lat': 52.37,
        'lon': 4.89,
        'tst': 1,
      }),
      const GeoPoint(52.37, 4.89),
    );
    // Nested, other key names, strings
    expect(
      GeoExtract.find({
        'uplink': {
          'gps': {'Latitude': '48.85', 'Longitude': '2.35'},
        },
      }),
      const GeoPoint(48.85, 2.35),
    );
    expect(
      GeoExtract.find({
        'position': {'lat': 1.5, 'lng': 103.8},
      }),
      const GeoPoint(1.5, 103.8),
    );
    // GeoJSON is lon, lat
    expect(
      GeoExtract.find({
        'type': 'Point',
        'coordinates': [-122.4, 37.8],
      }),
      const GeoPoint(37.8, -122.4),
    );
    // Rejects out of range, 0/0 and missing halves
    expect(GeoExtract.find({'lat': 95, 'lon': 10}), isNull);
    expect(GeoExtract.find({'lat': 0, 'lon': 0}), isNull);
    expect(GeoExtract.find({'lat': 10}), isNull);
    expect(GeoExtract.find('text'), isNull);
  });

  testWidgets('map shows located topics and their track', (tester) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('owntracks/ann/phone', {'lat': 52.0, 'lon': 4.0}));
    s.ingest(rec('owntracks/ann/phone', {'lat': 52.1, 'lon': 4.1}));
    s.ingest(
      rec('fleet/van7', {
        'gps': {'lat': 51.0, 'lng': 3.0},
      }),
    );
    s.ingest(rec('sensors/temp', {'t': 21}));
    s.setTopicName('fleet/van7', 'Van 7');
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(home: MapScreen(session: s, showTiles: false)),
      ),
    );
    await tester.pump();
    expect(find.textContaining('2 with a position'), findsOneWidget);
    expect(find.text('Van 7'), findsOneWidget);
    expect(find.text('phone'), findsOneWidget);

    await tester.tap(find.text('phone'));
    await tester.pump();
    expect(find.textContaining('track of 2 points'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
