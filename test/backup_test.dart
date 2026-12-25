import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/backup.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  ConnectionProfile sample() => ConnectionProfile(
    id: 'p1',
    name: 'Plant',
    host: 'mqtt.example.com',
    username: 'alice',
    password: 's3cret',
    clientKeyPem: '-----BEGIN PRIVATE KEY-----x',
    dashboard: [DashboardTile(type: TileType.value, title: 'T', topic: 't')],
    topicNames: {'t': 'Temperature'},
  );

  test('round trip with encrypted secrets', () async {
    final text = await Backup.create(
      profiles: [
        sample(),
        ConnectionProfile(id: 'p2', name: 'Public', host: 'test'),
      ],
      settings: {'historyPerTopic': 500, 'showDates': false},
      passphrase: 'correct horse',
    );
    expect(text, isNot(contains('s3cret')));
    expect(text, isNot(contains('PRIVATE KEY')));

    final b = Backup.parse(text);
    expect(b.hasSecrets, isTrue);
    expect(b.profiles.length, 2);
    expect(b.settings['historyPerTopic'], 500);

    expect(() => b.decryptSecrets('wrong'), throwsFormatException);
    final secrets = await b.decryptSecrets('correct horse');
    final restored = b.connections(secrets);
    final plant = restored.firstWhere((p) => p.id == 'p1');
    expect(plant.password, 's3cret');
    expect(plant.clientKeyPem, '-----BEGIN PRIVATE KEY-----x');
    expect(plant.topicNames, {'t': 'Temperature'});
    expect(plant.dashboard.single.title, 'T');

    // Without the passphrase: everything but the secrets.
    final bare = b.connections().firstWhere((p) => p.id == 'p1');
    expect(bare.password, '');
    expect(bare.username, 'alice');
  });

  test('no passphrase means no secrets in the file', () async {
    final text = await Backup.create(profiles: [sample()], settings: const {});
    expect(text, isNot(contains('s3cret')));
    expect(Backup.parse(text).hasSecrets, isFalse);
  });

  test('rejects other files and newer versions', () {
    expect(() => Backup.parse('{"a": 1}'), throwsFormatException);
    expect(() => Backup.parse('not json'), throwsFormatException);
    expect(
      () => Backup.parse('{"format": "mqtteye.backup", "version": 9}'),
      throwsFormatException,
    );
  });

  test('settings export and restore skip app lock', () async {
    SharedPreferences.setMockInitialValues({
      'appLock': true,
      'historyPerTopic': 1000,
    });
    final a = AppSettings(await SharedPreferences.getInstance());
    final exported = a.toBackup();
    expect(exported['historyPerTopic'], 1000);
    expect(exported.containsKey('appLock'), isFalse);

    SharedPreferences.setMockInitialValues({});
    final b = AppSettings(await SharedPreferences.getInstance());
    await b.restoreBackup({...exported, 'appLock': true, 'showDates': false});
    expect(b.historyPerTopic, 1000);
    expect(b.showDates, isFalse);
    expect(b.appLock, isFalse);
  });
}
