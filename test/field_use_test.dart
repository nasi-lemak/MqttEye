// What matters when the app is used on site: things stay in place, and the
// important ones are within reach.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/ui/widgets/common.dart';
import 'package:mqtteye/ui/widgets/payload_line.dart';

import 'fake_transport.dart';
import 'workspace_test.dart' show pumpApp, settle, tab;

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  Future<void> leave(WidgetTester tester, void Function() dispose) async {
    await tester.pumpWidget(const SizedBox());
    dispose();
  }

  ConnectionProfile plant() =>
      ConnectionProfile(id: 'plant', name: 'Plant', host: 'plant.example.com');

  testWidgets('losing the connection does not move the topics', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    FakeTransport.created.last.deliver('hall/pump', jsonEncode({'p': 4.2}));
    await settle(tester);
    final row = tester.getTopLeft(find.byType(PayloadLine));
    final field = tester.getTopLeft(find.byType(FilterField).first);

    FakeTransport.created.last.drop();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(StatusStrip), findsOneWidget);
    expect(tester.getTopLeft(find.byType(PayloadLine)), row);
    expect(tester.getTopLeft(find.byType(FilterField).first), field);
    // Under the content, above the navigation bar.
    expect(
      tester.getBottomLeft(find.byType(StatusStrip)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
    await leave(tester, sessions.dispose);
  });

  testWidgets('the publish button stays in place however long the payload is', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    final button = find.widgetWithText(FilledButton, 'Publish');
    final before = tester.getRect(button);
    await tester.enterText(
      find.widgetWithText(TextField, 'Payload'),
      List.filled(40, 'a line of text').join('\n'),
    );
    await settle(tester);
    expect(tester.getRect(button), before);

    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'hall/set');
    await tester.tap(button);
    await settle(tester);
    expect(
      FakeTransport.created.last.publishedRequests.single.topic,
      'hall/set',
    );
    // The result stands next to the button; QoS 0 is never "confirmed".
    expect(find.text('Sent'), findsOneWidget);
    expect(tester.getRect(button).right, before.right);
    // Choosing another QoS explains it again.
    await tester.tap(find.text('1'));
    await settle(tester);
    expect(find.textContaining('may arrive twice'), findsOneWidget);
    await leave(tester, sessions.dispose);
  });

  testWidgets('after publishing: the button stays, the answer is a tap away', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [ConnectionProfile(name: 'Plant', host: 'plant')],
    );
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Topic').hitTestable(),
      'hall/pump/set',
    );
    await settle(tester);
    final button = find.widgetWithText(FilledButton, 'Publish').hitTestable();
    final before = tester.getRect(button);
    await tester.tap(button);
    await settle(tester);
    expect(tester.getRect(button), before);
    final t = FakeTransport.created.last;
    t.deliver('hall/pump/state', 'on');
    t.deliver('hall/fan/state', 'on');
    await tester.pump();
    // The connection breaking doesn't move it either.
    t.drop();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getRect(button), before);
    await tester.tap(find.text('See what comes back'));
    await settle(tester);
    expect(find.textContaining('hall/pump/state'), findsWidgets);
    expect(find.textContaining('hall/fan/state').hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('repeating is asked for in a dialog and stopped in one place', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'hall/set');
    await tester.tap(find.text('Repeat…'));
    await settle(tester);
    expect(find.text('Repeat this message'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(FakeTransport.created.last.publishedRequests, isEmpty);

    await tester.tap(find.text('Repeat…'));
    await settle(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    expect(FakeTransport.created.last.publishedRequests.length, greaterThan(1));
    await tester.tap(find.text('Stop'));
    await tester.pump();
    final sent = FakeTransport.created.last.publishedRequests.length;
    await tester.pump(const Duration(seconds: 3));
    expect(FakeTransport.created.last.publishedRequests.length, sent);
    await leave(tester, sessions.dispose);
  });

  testWidgets('what is wrong comes into view when publishing', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'a/#');
    await tester.enterText(
      find.widgetWithText(TextField, 'Payload'),
      List.filled(40, 'a line of text').join('\n'),
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tester.drag(find.text('Repeat…'), const Offset(0, -600));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
    await settle(tester);
    expect(FakeTransport.created.last.publishedRequests, isEmpty);
    expect(
      tester.getTopLeft(find.widgetWithText(TextField, 'Topic')).dy,
      greaterThanOrEqualTo(56),
    );
    await leave(tester, sessions.dispose);
  });

  testWidgets('a second repeat says that it ends the first', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'hall/set');
    await tester.tap(find.text('Repeat…'));
    await settle(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Repeat…'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('running now, on hall/set'), findsOneWidget);
    sessions.sessions.single.stopRepeat();
    await leave(tester, sessions.dispose);
  });

  testWidgets('tools are buttons to a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Tools'));
    await settle(tester);
    expect(
      tester.getSemantics(find.text('Statistics')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await leave(tester, sessions.dispose);
  });

  testWidgets('compact rows show name and value on one line', (tester) async {
    final (_, sessions, settings) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    FakeTransport.created.last.deliver('pump', jsonEncode({'p': 4.2}));
    await settle(tester);
    double gap() =>
        tester.getCenter(find.byType(PayloadLine)).dy -
        tester.getCenter(find.text('pump')).dy;
    expect(gap(), greaterThan(10));
    settings.compact = true;
    await settle(tester);
    expect(gap().abs(), lessThan(3));
    expect(settings.toBackup()['compact'], true);
    await leave(tester, sessions.dispose);
  });

  testWidgets('the words of MQTT are explained where they are met', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('MQTT in eleven words'));
    await settle(tester);
    expect(find.text('Broker'), findsOneWidget);
    expect(find.textContaining('may arrive twice'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(r'$SYS'), 300);
  });
}
