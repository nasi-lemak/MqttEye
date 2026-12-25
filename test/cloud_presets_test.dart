import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/azure_sas.dart';
import 'package:mqtteye/models/broker_presets.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/ui/screens/profile_editor_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Azure SAS token matches the reference implementation', () {
    // Reference computed with Python's hmac/base64/urllib.
    final token = AzureSas.token(
      hubHost: 'myhub.azure-devices.net',
      deviceId: 'dev1',
      keyBase64: 'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=',
      expiry: DateTime.fromMillisecondsSinceEpoch(1800000000 * 1000),
    );
    expect(
      token,
      'SharedAccessSignature sr=myhub.azure-devices.net%2Fdevices%2Fdev1'
      '&sig=hiXiPSkLZLkhIu%2FNfaU613zVD61ZzWem6SfyhHPTpy0%3D&se=1800000000',
    );
    expect(
      () => AzureSas.token(
        hubHost: 'h',
        deviceId: 'd',
        keyBase64: 'not base64!',
        expiry: DateTime.now(),
      ),
      throwsFormatException,
    );
  });

  test('credentials per auth mode', () {
    final p = ConnectionProfile(host: 'h', username: 'u', password: 'p');
    expect(p.credentials(clientIdUsed: 'c'), ('u', 'p'));
    expect(ConnectionProfile(host: 'h').credentials(clientIdUsed: 'c'), (
      null,
      null,
    ));

    final az = ConnectionProfile(
      host: 'myhub.azure-devices.net',
      authMode: AuthMode.azureSas,
      sasKey: 'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=',
      sasTtlMinutes: 30,
    );
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    final (user, pass) = az.credentials(clientIdUsed: 'dev1', now: now);
    expect(
      user,
      'myhub.azure-devices.net/dev1/?api-version=${AzureSas.apiVersion}',
    );
    expect(pass, contains('se=${1700000000 + 30 * 60}'));
  });

  test('presets configure transport and auth', () {
    final aws = ConnectionProfile();
    BrokerPreset.all.firstWhere((p) => p.id == 'aws').apply(aws);
    expect(aws.protocol, MqttProtocol.tls);
    expect(aws.port, 443);
    expect(aws.alpnProtocols, ['x-amzn-mqtt-ca']);
    expect(aws.subscriptions.any((s) => s.filter == '#'), isFalse);

    final az = ConnectionProfile(clientId: 'pump-7');
    BrokerPreset.all.firstWhere((p) => p.id == 'azure').apply(az);
    expect(az.authMode, AuthMode.azureSas);
    expect(
      az.subscriptions.first.filter,
      'devices/pump-7/messages/devicebound/#',
    );

    final round = ConnectionProfile.fromJson(aws.toJson(includeSecrets: true));
    expect(round.alpn, 'x-amzn-mqtt-ca');
    final azRound = ConnectionProfile.fromJson(
      (az..sasKey = 'a2V5').toJson(includeSecrets: true),
    );
    expect(azRound.authMode, AuthMode.azureSas);
    expect(azRound.sasKey, 'a2V5');
    // The device key is a secret: not in the non-secret JSON.
    expect(az.toJson().containsKey('sasKey'), isFalse);
  });

  testWidgets('editor applies the Azure preset', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ProfileStore(
      await SharedPreferences.getInstance(),
      MemorySecretStore(),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: const MaterialApp(home: ProfileEditorScreen()),
      ),
    );
    await tester.tap(find.text('Any MQTT broker'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Azure IoT Hub'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Azure IoT Hub'));
    await tester.pumpAndSettle();
    expect(find.text('Device primary key'), findsOneWidget);
    expect(find.text('Username (optional)'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Protocol and session'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Protocol and session'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Device ID'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Device ID'), findsOneWidget);
    expect(find.textContaining('SAS token is created'), findsWidgets);
  });
}
