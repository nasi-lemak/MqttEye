// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get importConnections => 'Import connections';

  @override
  String get scanQrCode => 'Scan QR code';

  @override
  String get pasteJson => 'Paste JSON';

  @override
  String get importFile => 'Import file';

  @override
  String get importFileFormats => 'MqttEye, MQTT Explorer or MQTTX';

  @override
  String get importHint =>
      'Paste exported MqttEye JSON, MQTT Explorer settings.json or an MQTTX export';

  @override
  String get recordings => 'Recordings';

  @override
  String get settings => 'Settings';

  @override
  String get newConnection => 'New connection';

  @override
  String get addConnection => 'Add connection';

  @override
  String get cancel => 'Cancel';

  @override
  String get import => 'Import';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get checkConnection => 'Check connection';

  @override
  String get shareAsQr => 'Share as QR code';

  @override
  String get copyAsJson => 'Copy as JSON';

  @override
  String get disconnect => 'Disconnect';

  @override
  String deleteConnectionTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String importedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count connections',
      one: 'Imported 1 connection',
    );
    return '$_temp0';
  }

  @override
  String importedCountFrom(int count, String source) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count connections from $source',
      one: 'Imported 1 connection from $source',
    );
    return '$_temp0';
  }

  @override
  String get welcomeTitle => 'Explore your MQTT broker';

  @override
  String get welcomeMessage =>
      'Add a connection to browse topics as a live tree, inspect and chart payloads, diff changes and publish test messages.';

  @override
  String get tryPublicBroker => 'Try a public test broker';

  @override
  String get tabTopics => 'Topics';

  @override
  String get tabStream => 'Stream';

  @override
  String get tabPublish => 'Publish';

  @override
  String get tabDashboard => 'Dashboard';

  @override
  String get tabStats => 'Stats';

  @override
  String get exportJson => 'Export messages (JSON)';

  @override
  String get exportCsv => 'Export messages (CSV)';

  @override
  String get clearAllData => 'Clear all data';

  @override
  String get compareTopics => 'Compare topics';

  @override
  String get quietTopics => 'Quiet topics';

  @override
  String get payloadChecks => 'Payload checks';

  @override
  String get autoResponders => 'Auto-responders';

  @override
  String get mapView => 'Map';

  @override
  String get snapshots => 'Snapshots';

  @override
  String get tableView => 'Table view';

  @override
  String get setUpDevices => 'Set up devices';

  @override
  String get payloadDecoders => 'Payload decoders';

  @override
  String get editConnection => 'Edit connection';
}
