import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/placeholders.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/dashboard_tab.dart';

void main() {
  group('dashboard pages', () {
    BrokerSession session() => BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        dashboard: [
          DashboardTile(type: TileType.value, title: 'A', topic: 'a'),
          DashboardTile(type: TileType.value, title: 'B', topic: 'b'),
        ],
      ),
    );

    test('single implicit page until one is added', () {
      final s = session();
      expect(s.pages.single.name, 'Dashboard');
      expect(s.tilesOnPage(s.currentPageId).length, 2);

      final garage = s.addPage('Garage');
      expect(s.pages.map((p) => p.name), ['Dashboard', 'Garage']);
      expect(s.currentPageId, garage.id);
      expect(s.tilesOnPage(garage.id), isEmpty);
      expect(s.tilesOnPage(s.pages.first.id).length, 2);

      s.saveTile(
        DashboardTile(type: TileType.value, title: 'Door', page: garage.id),
      );
      expect(s.tilesOnPage(garage.id).single.title, 'Door');

      // Round trip through JSON.
      final back = ConnectionProfile.fromJson(s.profile.toJson());
      expect(back.dashboardPages.map((p) => p.name), ['Dashboard', 'Garage']);
      expect(back.dashboard.last.page, garage.id);
      s.dispose();
    });

    test('deleting a page moves its tiles; moving stays within a page', () {
      final s = session();
      final g = s.addPage('Garage');
      s.saveTile(
        DashboardTile(id: 'c', type: TileType.value, title: 'C', page: g.id),
      );
      s.saveTile(
        DashboardTile(id: 'd', type: TileType.value, title: 'D', page: g.id),
      );
      final first = s.pages.first.id;
      final a = s.tilesOnPage(first).first;
      s.moveTile(a.id, 1);
      expect(s.tilesOnPage(first).map((t) => t.title), ['B', 'A']);
      s.moveTile('c', 1);
      expect(s.tilesOnPage(g.id).map((t) => t.title), ['D', 'C']);

      s.removePage(g.id);
      expect(s.pages.length, 1);
      expect(s.tilesOnPage(s.pages.first.id).length, 4);
      s.renamePage(s.pages.first.id, 'Home');
      expect(s.pages.single.name, 'Home');
      s.dispose();
    });

    testWidgets('page chips switch the tiles shown', (tester) async {
      final s = session();
      final g = s.addPage('Garage');
      s.saveTile(
        DashboardTile(type: TileType.value, title: 'Door', page: g.id),
      );
      s.currentPage = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DashboardTab(session: s)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Door'), findsNothing);
      await tester.tap(find.text('Garage'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Door'), findsOneWidget);
      expect(find.text('A'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });
  });

  group('simulator placeholders', () {
    final t0 = DateTime.fromMillisecondsSinceEpoch(0);

    test('sine and ramp follow the clock', () {
      String at(String p, int s) =>
          Placeholders.expand(p, now: t0.add(Duration(seconds: s)));
      expect(at('{{sine:60:0:100}}', 0), '50');
      expect(at('{{sine:60:0:100}}', 15), '100');
      expect(at('{{sine:60:0:100}}', 45), '0');
      expect(at('{{ramp:10:0:100}}', 5), '50');
      expect(at('{{ramp:10:0:100}}', 10), '0');
    });

    test('random ranges, choice, bool and walk', () {
      final r = Random(1);
      for (var i = 0; i < 50; i++) {
        final v = double.parse(
          Placeholders.expand('{{random:10:20}}', random: r),
        );
        expect(v, inInclusiveRange(10, 20));
        final d = int.parse(
          Placeholders.expand('{{randomInt:1:6}}', random: r),
        );
        expect(d, inInclusiveRange(1, 6));
        expect([
          'on',
          'off',
        ], contains(Placeholders.expand('{{choice:on|off}}', random: r)));
        expect(Placeholders.expand('{{bool:0}}', random: r), 'false');
        expect(Placeholders.expand('{{bool:1}}', random: r), 'true');
      }
      final state = PlaceholderState();
      final first = Placeholders.expand(
        '{{walk:50:2:45:55}}',
        state: state,
        random: r,
      );
      expect(first, '50');
      var prev = 50.0;
      for (var i = 0; i < 100; i++) {
        final v = double.parse(
          Placeholders.expand('{{walk:50:2:45:55}}', state: state, random: r),
        );
        expect((v - prev).abs(), lessThanOrEqualTo(2.0001));
        expect(v, inInclusiveRange(45, 55));
        prev = v;
      }
      // Old forms still work.
      expect(
        Placeholders.expand('n={{counter}} {{nope}}', counter: 3),
        'n=3 {{nope}}',
      );
      expect(
        double.parse(Placeholders.expand('{{random}}', random: r)),
        inInclusiveRange(0, 1),
      );
    });
  });
}
