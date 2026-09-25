import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/kiosk_screen.dart';

void main() {
  testWidgets('kiosk shows tiles without editing and exits on hold', (
    tester,
  ) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        name: 'Wall',
        host: 'h',
        dashboard: [
          DashboardTile(type: TileType.value, title: 'Temp', topic: 't'),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => KioskScreen(session: s)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Temp'), findsOneWidget);
    expect(find.text('Wall'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Edit'), findsNothing);

    // Back is blocked, with a hint.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Temp'), findsOneWidget);
    expect(find.textContaining('Hold the clock'), findsOneWidget);

    await tester.longPress(find.byKey(const ValueKey('kiosk-exit')));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
