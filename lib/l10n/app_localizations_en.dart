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
  String get pasteJson => 'Import from clipboard';

  @override
  String get importFile => 'Import from file';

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
      'See every topic as a live tree, inspect and chart what devices send, and publish messages to test them.';

  @override
  String get tabTopics => 'Topics';

  @override
  String get tabStream => 'Stream';

  @override
  String get tabPublish => 'Publish';

  @override
  String get tabDashboard => 'Dashboard';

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

  @override
  String get tabTools => 'Tools';

  @override
  String get connect => 'Connect';

  @override
  String get pauseView => 'Pause view';

  @override
  String get resumeView => 'Resume view';

  @override
  String get switchBroker => 'Switch broker';

  @override
  String get allConnections => 'All connections';

  @override
  String get subscriptions => 'Subscriptions';

  @override
  String get startRecording => 'Record messages';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get alerts => 'Alerts';

  @override
  String get statistics => 'Statistics';

  @override
  String get sequences => 'Sequences';

  @override
  String get exportMessages => 'Export messages';

  @override
  String get toolsInvestigate => 'Investigate';

  @override
  String get toolsRecord => 'Record and replay';

  @override
  String get toolsWatch => 'Watch';

  @override
  String get toolsSimulate => 'Simulate';

  @override
  String get toolsConfigure => 'Set up';

  @override
  String get statisticsHint =>
      'Traffic, busiest topics, broker load, connection log';

  @override
  String get quietTopicsHint => 'Which devices stopped sending';

  @override
  String get compareTopicsHint => 'Several values on one chart';

  @override
  String get tableViewHint => 'One row per device';

  @override
  String get snapshotsHint => 'What changed since a saved moment';

  @override
  String get mapViewHint => 'Topics that contain a position';

  @override
  String get recordingHint => 'Save everything received to a file';

  @override
  String get recordingsHint => 'Open, share or replay saved traffic';

  @override
  String get alertsHint => 'Notify me when a value crosses a limit';

  @override
  String get payloadChecksHint => 'Find malformed or out-of-range payloads';

  @override
  String get sequencesHint => 'Publish several messages in order';

  @override
  String get autoRespondersHint => 'Answer messages like a device would';

  @override
  String get subscriptionsHint => 'Which topics are received';

  @override
  String get payloadDecodersHint => 'Turn binary payloads into values';

  @override
  String get setUpDevicesHint =>
      'Dashboard tiles for Home Assistant, Zigbee2MQTT and Tasmota';

  @override
  String get exportMessagesHint => 'JSON or CSV of the stream';

  @override
  String get checkConnectionHint => 'Test each step from DNS to publish';

  @override
  String get demoTitle => 'Try the demo';

  @override
  String get demoHint =>
      'Simulated devices inside the app. No network, nothing to set up.';

  @override
  String get publicBrokers => 'Public test brokers';

  @override
  String get publicBrokersHint => 'Shared with everyone. Not for private data.';

  @override
  String get more => 'More';
}
