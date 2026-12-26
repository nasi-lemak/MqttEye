import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/diagnostics.dart';
import 'package:mqtteye/ui/screens/diagnostics_screen.dart';

void main() {
  final p = ConnectionProfile(host: 'broker.local', port: 1883);

  group('explain', () {
    String hint(Object e) => ConnectionDiagnostics.explain(e, p);

    test('DNS', () {
      expect(
        hint(const SocketException('Failed host lookup: broker.local')),
        contains('could not be resolved'),
      );
    });
    test('refused', () {
      expect(
        hint(const SocketException('Connection refused')),
        contains('port 1883'),
      );
    });
    test('no route to a local broker on iOS', () {
      final p = ConnectionProfile(host: '192.168.1.5');
      const error = 'SocketException: No route to host';
      expect(ConnectionDiagnostics.explain(error, p), contains('firewall'));
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        ConnectionDiagnostics.explain(error, p),
        contains('Local Network'),
      );
      debugDefaultTargetPlatformOverride = null;
    });
    test('timeout', () {
      expect(hint(TimeoutException('x')), contains('firewall'));
    });
    test('untrusted and expired certificates', () {
      expect(
        hint(
          const HandshakeException('CERTIFICATE_VERIFY_FAILED: self signed'),
        ),
        contains('not trusted'),
      );
      expect(
        hint(const HandshakeException('certificate has expired')),
        contains('expired'),
      );
    });
    test('hostname mismatch', () {
      expect(
        hint(const HandshakeException('Hostname mismatch')),
        contains('different host name'),
      );
    });
    test('TLS against plain port', () {
      expect(
        hint(const HandshakeException('WRONG_VERSION_NUMBER')),
        contains('not speaking TLS'),
      );
    });
    test('credentials and client id', () {
      expect(hint('Bad username or password'), contains('credentials'));
      expect(hint('identifier rejected'), contains('client ID'));
    });
    test('fallback', () {
      expect(hint('something odd'), 'See the error details above.');
    });
  });

  testWidgets('screen shows failed step with hint', (tester) async {
    final d = ConnectionDiagnostics(
      ConnectionProfile(host: '', subscriptions: []),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DiagnosticsScreen(profile: d.profile, diagnostics: d),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Connection failed'), findsOneWidget);
    expect(find.text('DNS lookup'), findsOneWidget);
    expect(find.textContaining('Enter the broker host'), findsOneWidget);
    expect(find.text('Run again'), findsOneWidget);
  });
}
