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

  @override
  String get nowShort => 'now';

  @override
  String unitSeconds(Object n) {
    return '${n}s';
  }

  @override
  String unitMinutes(Object n) {
    return '${n}m';
  }

  @override
  String unitHours(Object n) {
    return '${n}h';
  }

  @override
  String unitDays(Object n) {
    return '${n}d';
  }

  @override
  String topicCount(num count, Object shown) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$shown topics',
      one: '1 topic',
    );
    return '$_temp0';
  }

  @override
  String messageCount(num count, Object shown) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$shown messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String sequenceRound(Object round) {
    return ', round $round';
  }

  @override
  String sequenceRoundOf(Object round, Object rounds) {
    return ', round $round of $rounds';
  }

  @override
  String get emptyPlaceholder => '(empty)';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String activeRules(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active rules',
      one: '1 active rule',
    );
    return '$_temp0';
  }

  @override
  String checkCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks',
      one: '1 check',
    );
    return '$_temp0';
  }

  @override
  String sequenceCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sequences',
      one: '1 sequence',
    );
    return '$_temp0';
  }

  @override
  String activeCount(Object count) {
    return '$count active';
  }

  @override
  String decoderCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count decoders',
      one: '1 decoder',
    );
    return '$_temp0';
  }

  @override
  String decoderNamed(Object name) {
    return 'Decoder: $name';
  }

  @override
  String get kindText => 'text';

  @override
  String get kindBinary => 'binary';

  @override
  String get wholeValue => '(value)';

  @override
  String get statLast => 'last';

  @override
  String get statMin => 'min';

  @override
  String get statMax => 'max';

  @override
  String get offShort => 'off';

  @override
  String get recordingState => 'Recording';

  @override
  String get repeatOnce => 'once';

  @override
  String get pageNameHint => 'e.g. Garage';

  @override
  String get bytesLabel => 'Bytes';

  @override
  String get fileLabel => 'File';

  @override
  String get reconnecting => 'Reconnecting';

  @override
  String inTime(Object time) {
    return 'in $time';
  }

  @override
  String get backgroundEndedTitle => 'Background connection ended';

  @override
  String get backgroundEndedByAndroid =>
      'Android ended it: from version 15 it allows 6 hours a day. Nothing is received and no alert fires until you open MqttEye.';

  @override
  String get backgroundNotStarted =>
      'Android did not allow the background connection. MqttEye only receives while it is open.';

  @override
  String backgroundReconnecting(Object name) {
    return 'Reconnecting to $name';
  }

  @override
  String backgroundConnectedOf(Object n, Object count) {
    return 'Connected to $n of $count brokers';
  }

  @override
  String get alertsOnlyWhileOpenIos =>
      'Alerts only fire while MqttEye is open: iOS pauses apps in the background.';

  @override
  String get alertsOnlyWhileOpen => 'Alerts only fire while MqttEye is open.';

  @override
  String get stayConnectedAction => 'Stay connected';

  @override
  String get alertsNotificationsOff =>
      'Notifications are off for MqttEye, so alerts only show inside the app. Allow them in the system settings.';

  @override
  String get automationStoppedBySettings =>
      'Automated publishing was stopped because the connection\'s settings changed.';

  @override
  String get brokerDoesNotAnswer => 'The broker no longer answers';

  @override
  String get checkUsedOwnClientId =>
      'Checked with a client ID of its own, so that your connection and its stored messages are left alone.';

  @override
  String get checkUsedOwnClientIdRefused =>
      'The check used a client ID of its own to leave your connection alone, and the broker refused it. Some brokers only accept registered client IDs. This says nothing about your own connection. To check with its client ID, disconnect first.';

  @override
  String get checkInconclusive => 'Login not checked';

  @override
  String get checkInconclusiveDetail =>
      'The broker can be reached. The login was not checked, to leave your open connection alone.';

  @override
  String get passwordsAndKeysAreKept =>
      'The backup has no passwords or keys; those on this device stay as they are.';

  @override
  String get passphraseTooShort =>
      'Use at least 10 characters, for example several words.';

  @override
  String get importedRepliesAreOff =>
      'The connection has auto-responders, which publish by themselves. They are switched off; check them before switching them on.';

  @override
  String connectionsUnreadable(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved connections',
      one: '1 saved connection',
    );
    return '$_temp0 could not be read. Nothing was deleted: the data is kept in case a newer version can read it. If you have a backup, restore it in Settings.';
  }

  @override
  String copyOf(Object name) {
    return '$name (copy)';
  }

  @override
  String get qrContents =>
      'Scan with MqttEye (More, then Scan QR code). It contains the address, the user name and saved messages. Passwords and private keys are left out, also where they were found in saved messages.';

  @override
  String get exportContents =>
      'Copies JSON to the clipboard: addresses, user names, dashboards and saved messages. Passwords and keys are left out, also those recognised in saved messages. Check notes and texts yourself.';

  @override
  String get backupContents =>
      'Passwords and keys are included only encrypted with a passphrase. You need it to restore them; it can\'t be recovered. Everything else, such as addresses, user names and saved messages, is readable in the file either way.';

  @override
  String get discard => 'Discard';

  @override
  String get discardUnreadable => 'Discard the unreadable connections?';

  @override
  String get discardUnreadableDetail =>
      'They are deleted from this device for good.';

  @override
  String get connectionLostNoAlerts => 'Connection lost';

  @override
  String connectionLostNoAlertsDetail(Object name) {
    return 'No alerts from $name until it is connected again.';
  }

  @override
  String get alertHiddenContent => 'An alert fired. Open MqttEye to see it.';

  @override
  String get checkingPassphrase => 'Checking the passphrase…';

  @override
  String pausedAtStillReceiving(Object time) {
    return 'Paused at $time. Messages are still being received.';
  }

  @override
  String get retainedDeleteRequested =>
      'Yes, and empty: the broker was asked to delete the stored message';

  @override
  String get yourTextWasReplaced => 'What you had typed was replaced.';

  @override
  String get connectingWorksPublishingNotTried =>
      'Connecting works. Publishing was not tried. Warnings (if any) are listed below.';

  @override
  String get hostNameNotFound =>
      'The host name was not found. Check the spelling and your network.';

  @override
  String get nothingAnswersOnThisPort =>
      'Connection refused: nothing answers on this port.';

  @override
  String get brokerClosedTheConnection => 'The broker closed the connection.';

  @override
  String get brokerCannotBeReached =>
      'The broker can\'t be reached from this network.';

  @override
  String get portMayExpectTls =>
      'This port may expect an encrypted connection: try MQTT with TLS.';

  @override
  String get receivedAt => 'Received';

  @override
  String get repliesPausedAfterBreak =>
      'Replies are paused: the connection to this production broker was interrupted. Allow them again in Auto-responders.';

  @override
  String get backgroundEndedNote =>
      'Android ended the background connection while the app was closed. Messages and alerts since then may be missing.';

  @override
  String importedPlaceholders(Object mark) {
    return 'Some messages contain $mark where a password or code was left out. Fill it in before sending them.';
  }

  @override
  String passwordsNotStored(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connections',
      one: 'one connection',
    );
    return 'The password or keys of $_temp0 could not be stored. They last until the app is closed.';
  }

  @override
  String get resetSecureStorage => 'Reset secure storage';

  @override
  String get resetSecureStorageDetail =>
      'The device can no longer read or write the storage that holds passwords and keys, for example after its screen lock changed. Resetting deletes what is in it. What the app still knows is saved again; enter the rest in each connection.';

  @override
  String get reset => 'Reset';

  @override
  String get secureStorageStillFails =>
      'The secure storage still does not work.';

  @override
  String get brokerDoesNotAnswerLogin =>
      'The broker accepted the connection but did not answer the login. It may be overloaded, or not be an MQTT broker.';

  @override
  String get sendPlaceholderTitle => 'Send without the password?';

  @override
  String sendPlaceholderDetail(Object mark) {
    return 'The message contains $mark, which stands for a password or code left out when it was shared. It would be sent like this.';
  }

  @override
  String get publishAnyway => 'Send anyway';

  @override
  String get sameValuesOtherFormat => 'Same values, written differently.';

  @override
  String get deleteRetainedLocalToo =>
      'The history of the topic on this device is deleted as well.';

  @override
  String get messageTooLarge => 'MQTT can\'t carry a message this large.';

  @override
  String get compactRows => 'Compact rows';

  @override
  String get compactRowsHint =>
      'One line per topic and message, so more fits on the screen';

  @override
  String get formatShort => 'Format';

  @override
  String get placeholderShort => 'Placeholder';

  @override
  String get repeatMenu => 'Repeat…';

  @override
  String get repeatTitle => 'Repeat this message';

  @override
  String get repeatExplained =>
      'Sends it again and again until you stop it. Changes you make later are not picked up.';

  @override
  String get savedMessagesEmpty =>
      'Save a message to send it again later with one tap.';

  @override
  String get toolsFindProblem => 'Find a problem';

  @override
  String get toolsLookAtData => 'Look at data';

  @override
  String get toolsWatchRecord => 'Watch and record';

  @override
  String get toolsAutomate => 'Send automatically';

  @override
  String get payloadEncoding => 'Payload format';

  @override
  String get terms => 'MQTT in eleven words';

  @override
  String get termsHint => 'New to MQTT? What the words in this app mean.';

  @override
  String get termsLink => 'What do these words mean?';

  @override
  String get termBroker =>
      'The server in the middle. Devices send their messages to it, and it passes them on to everyone who subscribed.';

  @override
  String get termTopic =>
      'The address of a message. Levels are separated by /, as in hall/pump/pressure. Nobody creates topics beforehand: publishing is enough.';

  @override
  String get termSubscriptionTitle => 'Subscription and wildcards';

  @override
  String get termSubscription =>
      'Tells the broker which topics you want. + stands for one level, # for everything below: hall/+/pressure, hall/#';

  @override
  String get termPayload =>
      'The content of a message, often a number, a word or JSON. MQTT itself doesn\'t look inside.';

  @override
  String get termQos =>
      'How carefully a message is handed over between one client and the broker. 0: sent once, never confirmed. 1: confirmed, may arrive twice. 2: confirmed, arrives once. None of them says that a device received the message or acted on it.';

  @override
  String get termRetainedTitle => 'Retained message';

  @override
  String get termRetained =>
      'The broker keeps the last retained message of a topic and gives it to everyone who subscribes later, so it can be old. An empty retained message deletes it.';

  @override
  String get termClientId =>
      'The name of a connection at the broker. When two connections use the same one, the broker closes the older.';

  @override
  String get termSessionTitle => 'Session and clean start';

  @override
  String get termSession =>
      'With clean start (clean session) off, the broker can remember your subscriptions and keep QoS 1 and 2 messages for you while you are away.';

  @override
  String get termKeepAlive =>
      'How often a quiet connection shows that it is still there. If the broker hears nothing for one and a half times as long, it ends the connection.';

  @override
  String get termWill =>
      'A message left with the broker in advance. It is published when the connection breaks without a goodbye; many devices report \"offline\" this way.';

  @override
  String get termSys =>
      'Topics where some brokers publish figures about themselves. Not every broker has them, and many hide them.';

  @override
  String repeatReplaces(Object name) {
    return 'This stops the repeat that is running now, on $name.';
  }

  @override
  String get moreContrast => 'More contrast';

  @override
  String get moreContrastHint => 'Draws a line around input fields';

  @override
  String troubleTopics(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n topics need attention',
      one: '1 topic needs attention',
    );
    return '$_temp0';
  }

  @override
  String troubleSilent(Object time, Object name) {
    return 'Silent for $time, usually every $name';
  }

  @override
  String troubleBrokenJson(Object time) {
    return 'Broken JSON since $time';
  }

  @override
  String troubleCheck(Object name, Object time) {
    return '$name, since $time';
  }

  @override
  String get brokenJson => 'Broken JSON';

  @override
  String quietWatching(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n topics are later than usual, still watching',
      one: '1 topic is later than usual, still watching',
    );
    return '$_temp0';
  }

  @override
  String get historyAll => 'All messages';

  @override
  String get historyChanges => 'Only changes';

  @override
  String historyChangesOf(Object name) {
    return 'Changes of $name';
  }

  @override
  String historyShown(Object shown, Object count) {
    return '$shown of $count';
  }

  @override
  String get historyNoChange => 'No change in the messages in memory';

  @override
  String get chartOlderGone =>
      'Older values are no longer in memory. Settings says how many are kept.';

  @override
  String compareShorter(Object time) {
    return 'The messages in memory begin at $time.';
  }

  @override
  String get seeWhatComesBack => 'See what comes back';

  @override
  String get topicsOnly => 'topics only';

  @override
  String similarMessages(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n more like this',
      one: '1 more like this',
    );
    return '$_temp0';
  }

  @override
  String get show => 'Show';

  @override
  String get theDeviceKeyIsNotValid => 'The device key is not valid Base64';

  @override
  String get version => 'Version';

  @override
  String get uptime => 'Uptime';

  @override
  String get clientsConnected => 'Clients connected';

  @override
  String get clientsTotal => 'Clients total';

  @override
  String get retainedMessages => 'Retained messages';

  @override
  String get messagesIn => 'Messages in';

  @override
  String get messagesOut => 'Messages out';

  @override
  String get dataIn => 'Data in';

  @override
  String get dataOut => 'Data out';

  @override
  String get messagesReceived => 'Messages received';

  @override
  String get messagesSent => 'Messages sent';

  @override
  String get heap => 'Heap';

  @override
  String get thisIsNotPemTextIt =>
      'This is not PEM text. It should start with -----BEGIN.';

  @override
  String get thisIsAPrivateKeyNot =>
      'This is a private key, not a certificate.';

  @override
  String get thisIsACertificateNotA =>
      'This is a certificate, not a private key.';

  @override
  String get theEndIsMissing => 'The end is missing.';

  @override
  String get thisKeyDoesNotBelongTo =>
      'This key does not belong to the client certificate.';

  @override
  String get theKeyIsEncryptedEnterIts =>
      'The key is encrypted; enter its password below.';

  @override
  String get theKeyCouldNotBeRead =>
      'The key could not be read. Is it complete, and does it need a password?';

  @override
  String get theCertificateCouldNotBeRead =>
      'The certificate could not be read. Is it complete?';

  @override
  String get noCertificateOrPrivateKeyFound =>
      'No certificate or private key found in the file';

  @override
  String get unrecognisedCertificateFormat => 'Unrecognised certificate format';

  @override
  String get zigbeeDevice => 'Zigbee device';

  @override
  String ago(Object s) {
    return '$s ago';
  }

  @override
  String couldNotReadLoadItAgain(Object name, Object what) {
    return '$name: could not read $what, load it again in the editor.';
  }

  @override
  String get aCertificate => 'a certificate';

  @override
  String mqttIsNotSupportedUsing(Object name) {
    return '$name: MQTT 3.1 is not supported, using 3.1.1.';
  }

  @override
  String get caCertificate => 'CA certificate';

  @override
  String get clientCertificate => 'client certificate';

  @override
  String get clientKey => 'client key';

  @override
  String theIsAFileOnAnother(Object name, Object label, Object v) {
    return '$name: the $label is a file on another computer ($v); load it again in the editor.';
  }

  @override
  String sAgo(Object inSeconds) {
    return '${inSeconds}s ago';
  }

  @override
  String mAgo(Object inMinutes) {
    return '${inMinutes}m ago';
  }

  @override
  String hAgo(Object inHours) {
    return '${inHours}h ago';
  }

  @override
  String dAgo(Object inDays) {
    return '${inDays}d ago';
  }

  @override
  String get auto => 'Auto';

  @override
  String get text => 'Text';

  @override
  String moreBytes(Object count) {
    return '… $count more bytes';
  }

  @override
  String get notAValidProtobufMessage => '(not a valid protobuf message)';

  @override
  String get notValidCbor => '(not valid CBOR)';

  @override
  String get notValidMessagepack => '(not valid MessagePack)';

  @override
  String image(Object f, Object count) {
    return '[$f image · $count]';
  }

  @override
  String invalidJson(Object e) {
    return 'Invalid JSON: $e';
  }

  @override
  String get invalidHexString => 'Invalid hex string';

  @override
  String get invalidBase64String => 'Invalid Base64 string';

  @override
  String expected(Object r) {
    return 'Expected $r';
  }

  @override
  String metricMustBeANumberBool(Object name) {
    return 'Metric \"$name\" must be a number, bool or string';
  }

  @override
  String get seqMustBeANumber => '\"seq\" must be a number';

  @override
  String placeholders(Object value) {
    return 'Placeholders: $value';
  }

  @override
  String get boolean => 'Boolean';

  @override
  String invalidSparkplugPayload(Object e) {
    return 'Invalid Sparkplug payload: $e';
  }

  @override
  String get topicFilterCannotBeEmpty => 'Topic filter cannot be empty';

  @override
  String get topicFilterCannotContainNul => 'Topic filter cannot contain NUL';

  @override
  String get mustOccupyAnEntireLevel => '\'#\' must occupy an entire level';

  @override
  String get mustBeTheLastLevel => '\'#\' must be the last level';

  @override
  String get mustOccupyAnEntireLevel2 => '\'+\' must occupy an entire level';

  @override
  String get topicCannotBeEmpty => 'Topic cannot be empty';

  @override
  String get wildcardsAreNotAllowedWhenPublishing =>
      'Wildcards are not allowed when publishing';

  @override
  String get topicCannotContainNul => 'Topic cannot contain NUL';

  @override
  String get name => 'Name';

  @override
  String get recentlyUpdated => 'Recently updated';

  @override
  String get mostMessages => 'Most messages';

  @override
  String get anyMessage => 'Any message';

  @override
  String get valueChanged => 'Value changed';

  @override
  String get equals => 'Equals';

  @override
  String get doesNotEqual => 'Does not equal';

  @override
  String get contains => 'Contains';

  @override
  String get greaterThan => 'Greater than';

  @override
  String get lessThan => 'Less than';

  @override
  String get noMessageFor => 'No message for';

  @override
  String anyMessageOn(Object subject) {
    return 'Any message on $subject';
  }

  @override
  String changed(Object subject) {
    return '$subject changed';
  }

  @override
  String contains2(Object subject, Object value) {
    return '$subject contains \"$value\"';
  }

  @override
  String noMessageForMin(Object topicFilter, Object value) {
    return '$topicFilter: no message for $value min';
  }

  @override
  String get genericMqtt => 'Generic MQTT';

  @override
  String get anyBrokerOverTcpTlsOr => 'Any broker over TCP, TLS or WebSockets';

  @override
  String get mutualTlsWithADeviceCertificate =>
      'Mutual TLS with a device certificate';

  @override
  String get hostYourAccountEndpointEG =>
      'Host: your account endpoint, e.g. abc123-ats.iot.eu-west-1.amazonaws.com (AWS IoT console → Settings).\nLoad the device certificate and private key downloaded when you created the thing. Amazon Root CA 1 is trusted by default.\nPort 8883 is standard; port 443 works through firewalls using ALPN \"x-amzn-mqtt-ca\" (already set).\nThe client ID must be allowed by the thing\'s IoT policy, usually the thing name. AWS does not accept subscriptions to \"#\".';

  @override
  String get deviceIdSasTokenGeneratedFrom =>
      'Device ID + SAS token generated from the device key';

  @override
  String get hostYourHubAzureDevicesNet =>
      'Host: <your-hub>.azure-devices.net. Client ID: the device ID.\nPaste the device\'s primary key (IoT Hub → Devices → your device). A fresh SAS token is generated on every connect.\nPublish device-to-cloud messages to devices/<device-id>/messages/events/. Cloud-to-device messages, twin responses and direct methods arrive on the pre-filled subscriptions. IoT Hub does not allow \"#\".';

  @override
  String get tlsWithUsernamePassword => 'TLS with username & password';

  @override
  String get hostTheClusterUrlFromThe =>
      'Host: the cluster URL from the HiveMQ Cloud console, e.g. abc123.s1.eu.hivemq.cloud. Create credentials under Access Management.';

  @override
  String get hostTheDeploymentAddressFromThe =>
      'Host: the deployment address from the EMQX Cloud console. Add authentication credentials under Access Control. Serverless deployments only accept TLS (8883) or secure WebSockets (8084).';

  @override
  String get mosquittoAddOnOnYourLocal =>
      'Mosquitto add-on on your local network';

  @override
  String get hostYourHomeAssistantAddressE =>
      'Host: your Home Assistant address, e.g. homeassistant.local or its IP. Use a Home Assistant user (or the add-on\'s logins) as username and password.';

  @override
  String get localMosquitto => 'Local Mosquitto';

  @override
  String get plainTcpOnYourLan => 'Plain TCP on your LAN';

  @override
  String get mosquittoOnlyAllowsAnonymousClientsWhen =>
      'Mosquitto 2 only allows anonymous clients when configured with \"allow_anonymous true\"; otherwise set a username and password.';

  @override
  String get secureWebsocket => 'Secure WebSocket';

  @override
  String get usernamePassword => 'Username & password';

  @override
  String get azureIotHubSasToken => 'Azure IoT Hub SAS token';

  @override
  String get sendRetainedOnSubscribe => 'Send retained on subscribe';

  @override
  String get sendRetainedOnlyIfNewSubscription =>
      'Send retained only if new subscription';

  @override
  String get neverSendRetained => 'Never send retained';

  @override
  String get simulatedOnThisDevice => 'Simulated on this device';

  @override
  String get connection => 'Connection';

  @override
  String get demoWorkspace => 'Demo workspace';

  @override
  String get livingRoom => 'Living room';

  @override
  String get lamp => 'Lamp';

  @override
  String get pumpPressure => 'Pump pressure';

  @override
  String get hivemqPublicBroker => 'HiveMQ public broker';

  @override
  String get eclipseMosquittoTest => 'Eclipse Mosquitto test';

  @override
  String get emqxPublicBroker => 'EMQX public broker';

  @override
  String get binaryStruct => 'Binary struct';

  @override
  String get fixedLayoutOfIntegersFloatsSensors =>
      'Fixed layout of integers/floats (sensors, LoRaWAN)';

  @override
  String get delimitedText => 'Delimited text';

  @override
  String get eG2345OkSplit => 'e.g. 23.5,45,OK split into named fields';

  @override
  String get regularExpression => 'Regular expression';

  @override
  String get namedGroupsBecomeFields => 'Named groups become fields';

  @override
  String get keyValue => 'Key = value';

  @override
  String get eGTemp21Hum40 => 'e.g. temp=21.5;hum=40';

  @override
  String get rawPayloadBytes => 'Raw payload bytes';

  @override
  String get payloadIsHexText => 'Payload is hex text';

  @override
  String get payloadIsBase64Text => 'Payload is Base64 text';

  @override
  String get base64InAJsonField => 'Base64 in a JSON field';

  @override
  String get hexInAJsonField => 'Hex in a JSON field';

  @override
  String onLabel(Object label, Object topicFilter) {
    return '$label on $topicFilter';
  }

  @override
  String get invalidHex => 'Invalid hex';

  @override
  String get value => 'Value';

  @override
  String get latestValueWithTrend => 'Latest value with trend';

  @override
  String get gauge => 'Gauge';

  @override
  String get dialBetweenMinAndMax => 'Dial between min and max';

  @override
  String get switchLabel => 'Switch';

  @override
  String get onOffStateWithASwitch => 'On/off state with a switch';

  @override
  String get button => 'Button';

  @override
  String get publishesAFixedPayload => 'Publishes a fixed payload';

  @override
  String get slider => 'Slider';

  @override
  String get publishesANumber => 'Publishes a number';

  @override
  String get textInput => 'Text input';

  @override
  String get typeAndSendAPayload => 'Type and send a payload';

  @override
  String get chart => 'Chart';

  @override
  String get historyOfANumericValue => 'History of a numeric value';

  @override
  String get image2 => 'Image';

  @override
  String get latestPictureEGACamera => 'Latest picture, e.g. a camera snapshot';

  @override
  String get any => 'Any';

  @override
  String get number => 'Number';

  @override
  String get object => 'Object';

  @override
  String get list => 'List';

  @override
  String sizeIsOver(Object size, Object maxBytes) {
    return 'Size $size is over $maxBytes';
  }

  @override
  String get notValidJson => 'Not valid JSON';

  @override
  String missing(Object path) {
    return '$path: missing';
  }

  @override
  String expectedGot(Object path, Object toLowerCase, Object toLowerCase2) {
    return '$path: expected $toLowerCase, got $toLowerCase2';
  }

  @override
  String isBelow(Object path, Object v, Object min) {
    return '$path: $v is below $min';
  }

  @override
  String isAbove(Object path, Object v, Object max) {
    return '$path: $v is above $max';
  }

  @override
  String isNotOneOf(Object path, Object v, Object join) {
    return '$path: \"$v\" is not one of $join';
  }

  @override
  String get newSequence => 'New sequence';

  @override
  String get responseTopic => 'response topic';

  @override
  String get view => 'View';

  @override
  String get alertsFromYourMqttRules => 'Alerts from your MQTT rules';

  @override
  String get unlockMqtteye => 'Unlock MqttEye';

  @override
  String get setUpAFingerprintFaceUnlock =>
      'Set up a fingerprint, face unlock or screen lock on this phone first.';

  @override
  String get turnOnAppLock => 'Turn on app lock';

  @override
  String get notVerifiedAppLockStaysOff => 'Not verified; app lock stays off.';

  @override
  String dashboard(Object host) {
    return 'Dashboard · $host';
  }

  @override
  String get notAnMqtteyeBackup => 'Not an MqttEye backup';

  @override
  String get backupFromANewerVersionOf =>
      'Backup from a newer version of MqttEye';

  @override
  String get wrongPassphrase => 'Wrong passphrase';

  @override
  String get theEncryptedPartOfTheBackup =>
      'The encrypted part of the backup is damaged';

  @override
  String get productionConnectionConfirmFirstNothingWas =>
      'Production connection: confirm first. Nothing was sent.';

  @override
  String reconnectingConnectingToAsMqtt(
    Object uri,
    Object clientId,
    Object label,
    String isReconnect,
  ) {
    String _temp0 = intl.Intl.selectLogic(isReconnect, {
      'yes': 'Reconnecting',
      'other': 'Connecting',
    });
    return '$_temp0 to $uri as \"$clientId\" (MQTT $label)';
  }

  @override
  String skippedAPacketThatIsNot(Object error) {
    return 'Skipped a packet that is not valid: $error';
  }

  @override
  String get connected => 'Connected';

  @override
  String repeatingStoppedAfterMessageMessagesThe(Object topic, num sent) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent messages',
      one: '1 message',
    );
    return 'Repeating $topic stopped after $_temp0: the connection was lost. It does not start again by itself.';
  }

  @override
  String reconnectingInS(Object delay) {
    return 'Reconnecting in ${delay}s';
  }

  @override
  String get disconnected => 'Disconnected';

  @override
  String checkFailed(Object displayName) {
    return 'Check failed: $displayName';
  }

  @override
  String autoResponderPausedMoreThanReplies(
    Object displayName,
    Object responderBurstLimit,
  ) {
    return 'Auto-responder \"$displayName\" paused: more than $responderBurstLimit replies a second (a reply loop?)';
  }

  @override
  String autoResponderNoValidReplyTopic(Object displayName, Object topic) {
    return 'Auto-responder \"$displayName\": no valid reply topic for $topic';
  }

  @override
  String autoResponderReplyFailed(Object e) {
    return 'Auto-responder reply failed: $e';
  }

  @override
  String get aResponseTopicIsRequired => 'A response topic is required';

  @override
  String get theResponseTopicMustNotContain =>
      'The response topic must not contain wildcards';

  @override
  String theBrokerRefusedASubscriptionTo(Object responseTopic) {
    return 'The broker refused a subscription to $responseTopic';
  }

  @override
  String recordingStoppedTheDeviceCouldNot(Object writeError, num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages are',
      one: '1 message is',
    );
    return 'Recording stopped: the device could not store more ($writeError). $_temp0 saved.';
  }

  @override
  String get writeError => 'write error';

  @override
  String recordingTo(Object name) {
    return 'Recording to $name';
  }

  @override
  String recordingStoppedMessageMessagesIn(num messages, Object name) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'Recording stopped: $_temp0 in $name';
  }

  @override
  String recordingStoppedAtItsSizeLimit(num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages are',
      one: '1 message is',
    );
    return 'Recording stopped at its size limit. $_temp0 saved.';
  }

  @override
  String loadedMessageMessagesFrom(num n, Object last) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n messages',
      one: '1 message',
    );
    return 'Loaded $_temp0 from $last';
  }

  @override
  String alert(Object displayName, Object value) {
    return 'Alert: $displayName ($value)';
  }

  @override
  String get nothingReceivedSinceConnecting =>
      'nothing received since connecting';

  @override
  String silentSince(Object last) {
    return 'silent since $last';
  }

  @override
  String get notConnected => 'Not connected';

  @override
  String brokerRefusedTheMessageTo(Object topic, Object reason) {
    return 'Broker refused the message to $topic: $reason';
  }

  @override
  String repeatingStoppedTheBrokerRefusedThe(Object topic) {
    return 'Repeating $topic stopped: the broker refused the message.';
  }

  @override
  String publishedMessagePublishedMessagesHadNo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count published messages',
      one: '1 published message',
    );
    return '$_temp0 had no answer from the broker when the connection ended';
  }

  @override
  String repeatingStopped(Object topic, Object e) {
    return 'Repeating $topic stopped: $e';
  }

  @override
  String repeatingEveryMs(Object topic, Object every) {
    return 'Repeating $topic every $every ms';
  }

  @override
  String repeatingStoppedAfterMessageMessages(num sent) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent messages',
      one: '1 message',
    );
    return 'Repeating stopped after $_temp0';
  }

  @override
  String repeatingSent(Object topic, Object sent) {
    return 'Repeating $topic · $sent sent';
  }

  @override
  String sequence(Object name) {
    return 'Sequence \"$name\"';
  }

  @override
  String autoRespondersOnSent(Object b) {
    return 'Auto-responders on · $b sent';
  }

  @override
  String clearedRetainedMessageOn(Object topic) {
    return 'Cleared retained message on $topic';
  }

  @override
  String restoredTopicValueTopicValuesFrom(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n topic values',
      one: '1 topic value',
    );
    return 'Restored $_temp0 from the last session';
  }

  @override
  String subscribingToQos(Object filter, Object qos) {
    return 'Subscribing to $filter (QoS $qos)';
  }

  @override
  String subscribeToFailed(Object filter, Object e) {
    return 'Subscribe to $filter failed: $e';
  }

  @override
  String subscribedTo(Object filter) {
    return 'Subscribed to $filter';
  }

  @override
  String brokerRejectedSubscription(Object filter) {
    return 'Broker rejected subscription $filter';
  }

  @override
  String unsubscribedFrom(Object filter) {
    return 'Unsubscribed from $filter';
  }

  @override
  String unsubscribeFromFailed(Object filter, Object e) {
    return 'Unsubscribe from $filter failed: $e';
  }

  @override
  String sequenceStarted(Object name) {
    return 'Sequence \"$name\" started';
  }

  @override
  String sequenceStopped(Object name) {
    return 'Sequence \"$name\" stopped';
  }

  @override
  String sequenceFinished(Object name) {
    return 'Sequence \"$name\" finished';
  }

  @override
  String sequenceStopped2(Object name, Object sequenceError) {
    return 'Sequence \"$name\" stopped: $sequenceError';
  }

  @override
  String get dashboard2 => 'Dashboard';

  @override
  String get page => 'Page';

  @override
  String get thisTileHasNoCommandTopic => 'This tile has no command topic';

  @override
  String get dnsLookup => 'DNS lookup';

  @override
  String get tcpConnection => 'TCP connection';

  @override
  String get tlsHandshake => 'TLS handshake';

  @override
  String get websocketUpgrade => 'WebSocket upgrade';

  @override
  String get mqttConnect => 'MQTT connect';

  @override
  String get publishSubscribeRoundTrip => 'Publish / subscribe round trip';

  @override
  String notUsedPlain(Object label) {
    return 'Not used (plain $label)';
  }

  @override
  String notUsed(Object label) {
    return 'Not used ($label)';
  }

  @override
  String notRunTheConnectionIsMarked(String readOnly) {
    String _temp0 = intl.Intl.selectLogic(readOnly, {
      'readOnly': 'read-only',
      'other': 'production',
    });
    return 'Not run: the connection is marked $_temp0, and this step publishes a test message';
  }

  @override
  String get skipped => 'Skipped';

  @override
  String get noHostConfigured => 'No host configured';

  @override
  String isAnIpAddressNoLookup(Object host) {
    return '$host is an IP address, no lookup needed';
  }

  @override
  String connectedTo(Object address, Object port) {
    return 'Connected to $address:$port';
  }

  @override
  String handshakeFailed(Object e) {
    return 'Handshake failed: $e';
  }

  @override
  String get theCertificateIsNotTrustedBut =>
      'The certificate is not trusted, but \"Accept any certificate\" is on. Load the CA certificate instead for a secure connection.';

  @override
  String theServerCertificateExpiresInDay(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The server certificate expires in $_temp0.';
  }

  @override
  String subject(Object subject) {
    return 'Subject: $subject';
  }

  @override
  String issuer(Object issuer) {
    return 'Issuer: $issuer';
  }

  @override
  String certificateValidity(
    Object startValidity,
    Object endValidity,
    num days,
    String expired,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: ' ($days days left)',
      one: ' (1 day left)',
    );
    String _temp1 = intl.Intl.selectLogic(expired, {
      'yes': ' (EXPIRED)',
      'other': '$_temp0',
    });
    return 'Valid $startValidity → $endValidity$_temp1';
  }

  @override
  String upgradedProtocol(Object url, Object protocol) {
    return 'Upgraded $url (protocol: $protocol)';
  }

  @override
  String theServerDidNotAcceptA(Object path) {
    return 'The server did not accept a WebSocket upgrade at $path. Check the WebSocket path (often /mqtt or /) and that this port serves WebSockets rather than plain MQTT.';
  }

  @override
  String connackAcceptedMqtt(Object label) {
    return 'CONNACK accepted (MQTT $label)';
  }

  @override
  String subscriptionToWasNotAcknowledged(Object topic) {
    return 'Subscription to $topic was not acknowledged';
  }

  @override
  String get theBrokerMayRestrictTopicsWith =>
      'The broker may restrict topics with ACLs (common on AWS IoT, Azure IoT Hub and managed brokers). Connecting works; check which topics your credentials may use.';

  @override
  String echoReceivedInMs(Object elapsedMilliseconds) {
    return 'Echo received in $elapsedMilliseconds ms';
  }

  @override
  String get publishedButNoEchoWithinS => 'Published but no echo within 5 s';

  @override
  String publishingMayBeDeniedByThe(Object topic) {
    return 'Publishing may be denied by the broker\'s ACL for $topic.';
  }

  @override
  String mqtteyeConnectionCheck(Object dateTime) {
    return 'MqttEye connection check · $dateTime';
  }

  @override
  String get enterTheBrokerHostNameOr =>
      'Enter the broker host name or IP address.';

  @override
  String get theHostNameCouldNotBe =>
      'The host name could not be resolved. Check the spelling, your network connection, and whether the broker is only reachable on a local network or VPN.';

  @override
  String theHostIsReachableButNothing(Object port) {
    return 'The host is reachable but nothing accepts connections on port $port. Check the port (1883 TCP, 8883 TLS, 8080/8083 WS, 8084/443 WSS are common) and that the broker is running.';
  }

  @override
  String get noResponseCheckInTheIos =>
      'No response. Check in the iOS settings that MqttEye may use the local network (Privacy & Security, Local Network), and that the phone is on the same Wi-Fi as the broker.';

  @override
  String noResponseAFirewallVpnOr(Object port) {
    return 'No response. A firewall, VPN or mobile network may block port $port, or the host is down. Try another network, or port 443 with secure WebSockets.';
  }

  @override
  String get theCertificateWasIssuedForA =>
      'The certificate was issued for a different host name. Connect using the name in the certificate (see Subject), not an IP address.';

  @override
  String get theServerCertificateHasExpiredRenew =>
      'The server certificate has expired. Renew it on the broker.';

  @override
  String get theServerCertificateIsNotTrusted =>
      'The server certificate is not trusted. Load the CA certificate that signed it (Certificates, in the connection settings), or enable \"Accept any certificate\" for testing.';

  @override
  String get theServerIsNotSpeakingTls =>
      'The server is not speaking TLS on this port. Use plain TCP (usually port 1883) or the broker\'s TLS port (usually 8883).';

  @override
  String get theTlsHandshakeWasRejectedIf =>
      'The TLS handshake was rejected. If the broker requires a client certificate (mutual TLS), load it with its private key.';

  @override
  String get theBrokerRejectedTheCredentialsCheck =>
      'The broker rejected the credentials. Check username/password (or the SAS key / client certificate for cloud brokers).';

  @override
  String get theBrokerRejectedTheClientId =>
      'The broker rejected the client ID. Some brokers require a specific ID (e.g. the device/thing name) or limit its length.';

  @override
  String theBrokerDoesNotSupportMqtt(Object label) {
    return 'The broker does not support MQTT $label. Try the other MQTT version in the connection settings.';
  }

  @override
  String get theBrokerClosedTheConnectionCommon =>
      'The broker closed the connection. Common causes: a required client certificate is missing, the client ID is already in use, or the broker rejects the protocol version.';

  @override
  String get seeTheErrorDetailsAbove => 'See the error details above.';

  @override
  String get backgroundConnection => 'Background connection';

  @override
  String get shownWhileMqtteyeKeepsBrokerConnections =>
      'Shown while MqttEye keeps broker connections open in the background.';

  @override
  String connectedTo2(Object name) {
    return 'Connected to $name';
  }

  @override
  String connectedToBrokers(Object count) {
    return 'Connected to $count brokers';
  }

  @override
  String get mqtteyeIsWatching => 'MqttEye is watching';

  @override
  String get thisConnectionIsReadOnlyNothing =>
      'This connection is read-only. Nothing was sent.';

  @override
  String invalidTlsCertificateOrKey(Object e) {
    return 'Invalid TLS certificate or key: $e';
  }

  @override
  String get connectionLost => 'Connection lost';

  @override
  String get connectionTimedOut => 'Connection timed out';

  @override
  String networkError(Object e) {
    return 'Network error: $e';
  }

  @override
  String get theCertificateOfTheBrokerIs =>
      'The certificate of the broker is not trusted by this device. Diagnose shows the certificate and what to do.';

  @override
  String get thisPortDoesNotUseTls =>
      'This port does not use TLS. Check the port and the transport.';

  @override
  String get theSecureConnectionCouldNotBe =>
      'The secure connection could not be set up (TLS handshake failed). Diagnose shows the details.';

  @override
  String tlsError(Object e) {
    return 'TLS error: $e';
  }

  @override
  String websocketError(Object e) {
    return 'WebSocket error: $e';
  }

  @override
  String get moreArrivesThanThisDeviceCan =>
      'More arrives than this device can process. Subscribe to fewer topics.';

  @override
  String get connectionRefused => 'Connection refused';

  @override
  String get brokerRefusedConnectionUnacceptableProtocolVersion =>
      'Broker refused connection: unacceptable protocol version';

  @override
  String get brokerRefusedConnectionClientIdentifierRejected =>
      'Broker refused connection: client identifier rejected';

  @override
  String get brokerRefusedConnectionServerUnavailable =>
      'Broker refused connection: server unavailable';

  @override
  String get brokerRefusedConnectionBadUsernameOr =>
      'Broker refused connection: bad username or password';

  @override
  String get brokerRefusedConnectionNotAuthorized =>
      'Broker refused connection: not authorized';

  @override
  String brokerRefusedConnection(Object name) {
    return 'Broker refused connection ($name)';
  }

  @override
  String get anotherClientConnectedWithTheSame =>
      'Another client connected with the same client ID';

  @override
  String brokerDisconnected(Object name) {
    return 'Broker disconnected: $name';
  }

  @override
  String brokerRefusedConnection2(Object reason) {
    return 'Broker refused connection: $reason';
  }

  @override
  String get savedMessages => 'saved messages';

  @override
  String get unrecognizedProfileFormat => 'Unrecognized profile format';

  @override
  String get imported => 'Imported';

  @override
  String get notAnMqtteyeRecording => 'Not an MqttEye recording';

  @override
  String get emptyRecording => 'Empty recording';

  @override
  String get replayingARecording => 'Replaying a recording';

  @override
  String get targetDisconnected => 'Target disconnected';

  @override
  String replayStoppedAfterOfMessages(Object sent, Object total, Object error) {
    return 'Replay stopped after $sent of $total messages: $error';
  }

  @override
  String rules(Object count) {
    return 'Rules ($count)';
  }

  @override
  String history(Object count) {
    return 'History ($count)';
  }

  @override
  String get newRule => 'New rule';

  @override
  String get noAlertRules => 'No alert rules';

  @override
  String get getNotifiedWhenAValueCrosses =>
      'Get notified when a value crosses a threshold, a sensor stops reporting, or any message arrives on a topic.';

  @override
  String alert2(Object displayName) {
    return 'Alert $displayName';
  }

  @override
  String get oncePerSilence => 'once per silence';

  @override
  String atMostEvery(Object cooldownSeconds) {
    return 'at most every $cooldownSeconds';
  }

  @override
  String get inAppOnly => ' · in-app only';

  @override
  String get nothingHasFiredYet => 'Nothing has fired yet';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get newAlertRule => 'New alert rule';

  @override
  String get editAlertRule => 'Edit alert rule';

  @override
  String get topicOrFilter => 'Topic or filter';

  @override
  String get jsonFieldOptional => 'JSON field (optional)';

  @override
  String get eGTemperatureOrStatusOnline => 'e.g. temperature or status.online';

  @override
  String get whenLabel => 'When';

  @override
  String get minutes => 'Minutes';

  @override
  String get requiredLabel => 'Required';

  @override
  String get above => 'Above 0';

  @override
  String get nameOptional => 'Name (optional)';

  @override
  String get freezerTooWarm => 'Freezer too warm';

  @override
  String get reportsEachSilenceOnceOnlyTime =>
      'Reports each silence once. Only time while this app is connected counts. With wildcards, topics seen since connecting are watched.';

  @override
  String get cooldownSeconds => 'Cooldown (seconds)';

  @override
  String get minimumTimeBetweenAlertsForThe =>
      'Minimum time between alerts for the same topic';

  @override
  String get wholeNumber => 'Whole number';

  @override
  String get systemNotification => 'System notification';

  @override
  String get whenTheAppIsInThe => 'When the app is in the background';

  @override
  String get ignoreRetainedMessages => 'Ignore retained messages';

  @override
  String get skipOldStateReplayedWhenSubscribing =>
      'Skip old state replayed when subscribing';

  @override
  String get save => 'Save';

  @override
  String get passphrase => 'Passphrase';

  @override
  String get repeatPassphrase => 'Repeat passphrase';

  @override
  String get withoutPasswords => 'Without passwords';

  @override
  String get skipPasswords => 'Skip passwords';

  @override
  String get enterAPassphrase => 'Enter a passphrase';

  @override
  String get thePassphrasesDiffer => 'The passphrases differ';

  @override
  String get backUpEverything => 'Back up everything';

  @override
  String get creatingBackup => 'Creating backup…';

  @override
  String get mqtteyeBackup => 'MqttEye backup';

  @override
  String backupFailed(Object e) {
    return 'Backup failed: $e';
  }

  @override
  String get backupPassphrase => 'Backup passphrase';

  @override
  String get enterThePassphraseUsedForThis =>
      'Enter the passphrase used for this backup to restore passwords and keys.';

  @override
  String get restoreBackup => 'Restore backup?';

  @override
  String connectionConnectionsFrom(num count, String toLocal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connections',
      one: '1 connection',
    );
    String _temp1 = intl.Intl.selectLogic(toLocal, {
      'none': '',
      'other': ' from $toLocal',
    });
    return '$_temp0$_temp1.';
  }

  @override
  String withTheSameIdWillBe(Object replaced) {
    return '$replaced with the same ID will be replaced.';
  }

  @override
  String get passwordsAndKeysAreNotRestored =>
      'Passwords and keys are not restored.';

  @override
  String get appSettingsAreRestoredToo => 'App settings are restored too.';

  @override
  String get restore => 'Restore';

  @override
  String restoredConnectionConnections(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connections',
      one: '1 connection',
    );
    return 'Restored $_temp0';
  }

  @override
  String snapshot(Object dateTime) {
    return 'Snapshot $dateTime';
  }

  @override
  String get takeSnapshot => 'Take snapshot';

  @override
  String get aFilterSuchAsOrDevices => 'A filter such as # or devices/#';

  @override
  String get retainedTopicsOnly => 'Retained topics only';

  @override
  String get theBrokersStoredState => 'The broker\'s stored state';

  @override
  String get snapshot2 => 'Snapshot';

  @override
  String savedTopicValueTopicValues(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topic values',
      one: '1 topic value',
    );
    return 'Saved $_temp0';
  }

  @override
  String get noSnapshotsYet => 'No snapshots yet';

  @override
  String get saveTheValueOfEveryTopic =>
      'Save the value of every topic now, then come back after a firmware update, config change or restart to see exactly what changed, appeared or disappeared.';

  @override
  String topicTopics(Object created, num count, Object filter) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '1 topic',
    );
    return '$created · $_temp0 · $filter';
  }

  @override
  String delete2(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String since(Object name) {
    return 'Since $name';
  }

  @override
  String changed2(Object count) {
    return '$count changed';
  }

  @override
  String newLabel(Object count) {
    return '$count new';
  }

  @override
  String gone(Object count) {
    return '$count gone';
  }

  @override
  String unchanged(Object unchanged) {
    return '$unchanged unchanged';
  }

  @override
  String get comparedWithTheLatestValueOf =>
      'Compared with the latest value of each topic in the app. Topics that haven\'t been received (or restored) since count as gone.';

  @override
  String get nothingChanged => 'Nothing changed';

  @override
  String get changed3 => 'Changed';

  @override
  String get newLabel2 => 'New';

  @override
  String get gone2 => 'Gone';

  @override
  String get clearResults => 'Clear results';

  @override
  String get newCheck => 'New check';

  @override
  String get noPayloadChecks => 'No payload checks';

  @override
  String get describeWhatPayloadsOnATopic =>
      'Describe what payloads on a topic should look like (valid JSON, required fields, types, ranges, allowed values, maximum size) and every message is checked as it arrives. Catches devices sending broken or out-of-range data. \"Learn from data\" fills the fields in for you.';

  @override
  String fieldFields(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '1 field',
    );
    return '$_temp0';
  }

  @override
  String checkedFailed(Object n, Object bad) {
    return '$n checked, $bad failed';
  }

  @override
  String get noMessageYet => 'no message yet';

  @override
  String get recentProblems => 'Recent problems';

  @override
  String get enterAValidTopicFilterFirst => 'Enter a valid topic filter first';

  @override
  String get noJsonPayloadsOnMatchingTopics =>
      'No JSON payloads on matching topics yet';

  @override
  String foundFieldFieldsInMessageMessages(num count, num count2) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '1 field',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count2,
      locale: localeName,
      other: '$count2 messages',
      one: '1 message',
    );
    return 'Found $_temp0 in $_temp1';
  }

  @override
  String get editCheck => 'Edit check';

  @override
  String get eGThermostatTelemetry => 'e.g. Thermostat telemetry';

  @override
  String get topicFilter => 'Topic filter';

  @override
  String get onLabel2 => 'On';

  @override
  String get mustBeValidJson => 'Must be valid JSON';

  @override
  String get maximumSizeKbOptional => 'Maximum size (KB, optional)';

  @override
  String get alertMeAboutProblems => 'Alert me about problems';

  @override
  String get systemNotificationAtMostOnceA =>
      'System notification, at most once a minute per topic';

  @override
  String get fields => 'Fields';

  @override
  String get learnFromData => 'Learn from data';

  @override
  String get noFieldRulesOnlyJsonValidity =>
      'No field rules: only JSON validity and size are checked.';

  @override
  String get addField => 'Add field';

  @override
  String get jsonField => 'JSON field';

  @override
  String get remove => 'Remove';

  @override
  String get type => 'Type';

  @override
  String get min => 'Min';

  @override
  String get max => 'Max';

  @override
  String get allowedValuesOptional => 'Allowed values (optional)';

  @override
  String get all => 'All';

  @override
  String get min2 => '5 min';

  @override
  String get n15Min => '15 min';

  @override
  String get comparison => 'Comparison';

  @override
  String get addedToDashboard => 'Added to dashboard';

  @override
  String get compare => 'Compare';

  @override
  String get addToDashboard => 'Add to dashboard';

  @override
  String get addTopic => 'Add topic';

  @override
  String get ownScaleEach => 'Own scale each';

  @override
  String get stretchEveryLineToTheFull =>
      'Stretch every line to the full height, to compare shapes of values with different units';

  @override
  String get pickTopicsToCompare => 'Pick topics to compare';

  @override
  String get addTwoOrMoreNumericTopics =>
      'Add two or more numeric topics or JSON fields.';

  @override
  String get waitingForNumericData => 'Waiting for numeric data…';

  @override
  String get noNumericDataInTheSelected =>
      'No numeric data in the selected window';

  @override
  String pts(Object count) {
    return '$count pts';
  }

  @override
  String remove2(Object label) {
    return 'Remove $label';
  }

  @override
  String get typeOrPickATopicThat =>
      'Type or pick a topic that carries numbers.';

  @override
  String get theLatestValueOnThisTopic =>
      'The latest value on this topic is not numeric.';

  @override
  String couldNotRead(Object name, Object e) {
    return 'Could not read $name: $e';
  }

  @override
  String importFailed(Object e) {
    return 'Import failed: $e';
  }

  @override
  String get encrypted => 'Encrypted';

  @override
  String get notEncrypted => 'Not encrypted';

  @override
  String lastUsed(Object dateTime) {
    return 'last used $dateTime';
  }

  @override
  String get publishingAutomatically => 'publishing automatically';

  @override
  String get theSavedPasswordCouldNotBe =>
      'The saved password could not be read. Edit the connection to enter it again.';

  @override
  String get connectionCopiedToClipboardWithoutSecrets =>
      'Connection copied. Its passwords were left out; check the saved messages in it.';

  @override
  String get itsSettingsPasswordAndKeysDashboard =>
      'Its settings, password and keys, dashboard, rules, saved messages, last values and snapshots are removed from this device. Nothing changes on the broker.';

  @override
  String alsoDeleteRecordingRecordings(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordings',
      one: '1 recording',
    );
    return 'Also delete $_temp0';
  }

  @override
  String get theseAreRunByOtherCompanies =>
      'These are run by other companies and open to everyone. Anyone can read what you publish there, and you may receive messages from strangers. The connections are not encrypted.\n\nPicking one adds it to your list. MqttEye connects only when you open it.';

  @override
  String get added => 'Added';

  @override
  String get newDashboardPage => 'New dashboard page';

  @override
  String get add => 'Add';

  @override
  String get buildYourDashboard => 'Build your dashboard';

  @override
  String get addTilesToWatchValuesGauges =>
      'Add tiles to watch values, gauges and charts, or to control devices with switches, buttons and sliders. You can also pin topics from the tree.';

  @override
  String get addTile => 'Add tile';

  @override
  String get addPage => 'Add page';

  @override
  String get fullScreenKiosk => 'Full screen (kiosk)';

  @override
  String get done => 'Done';

  @override
  String get noTilesOnThisPage => 'No tiles on this page';

  @override
  String get noTilesOnThisPageYet =>
      'No tiles on this page yet. Tap + above to add one.';

  @override
  String rename(Object name) {
    return 'Rename \"$name\"';
  }

  @override
  String get deletePage => 'Delete page';

  @override
  String get itsTilesMoveToTheFirst => 'Its tiles move to the first page';

  @override
  String get renamePage => 'Rename page';

  @override
  String get notCoveredByAnyActiveSubscription =>
      'Not covered by any active subscription, so no state will arrive';

  @override
  String get moveEarlier => 'Move earlier';

  @override
  String get moveLater => 'Move later';

  @override
  String get nothingReceivedYet => 'Nothing received yet';

  @override
  String get ago2 => ' ago';

  @override
  String publishFrom(Object displayTitle) {
    return 'Publish from \"$displayTitle\"?';
  }

  @override
  String get anEmptyRetainedMessageRemovesThe =>
      'An empty retained message removes the value the broker has stored for this topic, for everyone.';

  @override
  String sendTo(Object anEmptyMessage, Object effectiveCommandTopic) {
    return 'Send $anEmptyMessage to $effectiveCommandTopic?';
  }

  @override
  String get anEmptyMessage => 'an empty message';

  @override
  String get send => 'Send';

  @override
  String publishFailed(Object e) {
    return 'Publish failed: $e';
  }

  @override
  String get sent => 'Sent…';

  @override
  String get unknown => 'Unknown';

  @override
  String get off => 'Off';

  @override
  String get noNewStateReported => 'No new state reported';

  @override
  String get outsideTheSlider => ' (outside the slider)';

  @override
  String get waitingForNumericData2 => 'Waiting for numeric data';

  @override
  String get waitingForAnImage => 'Waiting for an image';

  @override
  String get notAnImage => 'Not an image';

  @override
  String get decoders => 'Decoders';

  @override
  String get newDecoder => 'New decoder';

  @override
  String get noCustomDecoders => 'No custom decoders';

  @override
  String get turnBinarySensorPayloadsLorawanUplinks =>
      'Turn binary sensor payloads, LoRaWAN uplinks, CSV lines or key=value text into JSON so they can be charted, watched and alerted on.';

  @override
  String get editDecoder => 'Edit decoder';

  @override
  String get preview => 'Preview';

  @override
  String get noMessageReceivedOnAMatching =>
      'No message received on a matching topic yet.';

  @override
  String get theLatestPayloadDoesNotFit =>
      'The latest payload does not fit this decoder.';

  @override
  String get bytesComeFrom => 'Bytes come from';

  @override
  String get littleEndian => 'Little endian';

  @override
  String get leastSignificantByteFirst => 'Least significant byte first';

  @override
  String get scale => '× scale';

  @override
  String get offset => '+ offset';

  @override
  String get delimiter => 'Delimiter';

  @override
  String get fieldNamesCommaSeparated => 'Field names (comma separated)';

  @override
  String get pattern => 'Pattern';

  @override
  String get namedGroupsNameBecomeFields =>
      'Named groups (?<name>...) become fields';

  @override
  String get pairSeparator => 'Pair separator';

  @override
  String get keyValueSeparator => 'Key/value separator';

  @override
  String get subscribedDevicesAppearAsTheirDescriptions =>
      'Subscribed; devices appear as their descriptions arrive';

  @override
  String addedTileTilesAndNameAnd(num count, num count2) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tiles',
      one: '1 tile',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count2,
      locale: localeName,
      other: ' and $count2 names',
      one: ' and 1 name',
      zero: '',
    );
    return 'Added $_temp0$_temp1';
  }

  @override
  String get listenForDeviceDescriptions => 'Listen for device descriptions';

  @override
  String subscribesTo(Object join) {
    return 'Subscribes to $join';
  }

  @override
  String get subscribe => 'Subscribe';

  @override
  String get noDeviceDescriptionsYet => 'No device descriptions yet';

  @override
  String get homeAssistantMqttDiscoveryHomeassistantZigbee2mqtt =>
      'Home Assistant MQTT discovery (homeassistant/…), Zigbee2MQTT (zigbee2mqtt/bridge/devices) and Tasmota (tasmota/discovery/…) publish what each device can do. Once they arrive, tiles and names for your devices can be set up here in one go.';

  @override
  String get nameTopicsAfterDevices => 'Name topics after devices';

  @override
  String get eGShowZigbee2mqtt0x00158dAs =>
      'e.g. show zigbee2mqtt/0x00158d… as \"Kitchen sensor\". Names you gave yourself are kept.';

  @override
  String get applyNames => 'Apply names';

  @override
  String addTileTiles(num selected) {
    String _temp0 = intl.Intl.pluralLogic(
      selected,
      locale: localeName,
      other: '$selected tiles',
      one: '1 tile',
    );
    return 'Add $_temp0';
  }

  @override
  String get alreadyOnTheDashboard => 'Already on the dashboard';

  @override
  String get connectionCheck => 'Connection check';

  @override
  String get copyReport => 'Copy report';

  @override
  String get reportCopiedWithAddresses => 'Report copied, with addresses';

  @override
  String get reportCopiedAddressesHidden => 'Report copied, addresses hidden';

  @override
  String get copyReportAddressesHidden => 'Copy report, addresses hidden';

  @override
  String get copyReportWithAddresses => 'Copy report with addresses';

  @override
  String get checking => 'Checking…';

  @override
  String get runAgain => 'Run again';

  @override
  String get connectionWorks => 'Connection works';

  @override
  String get connectionFailed => 'Connection failed';

  @override
  String get allChecksPassedWarningsIfAny =>
      'All checks passed. Warnings (if any) are listed below.';

  @override
  String get seeTheFailedStepBelowFor =>
      'See the failed step below for what went wrong.';

  @override
  String get copiedWithSensitiveInformationHidden =>
      'Copied with sensitive information hidden';

  @override
  String get copiedAsReceived => 'Copied as received';

  @override
  String get passwordsTokensAndKeys => 'Passwords, tokens and keys';

  @override
  String get peopleAndAccounts => 'People and accounts';

  @override
  String get placesAndCoordinates => 'Places and coordinates';

  @override
  String get ipMacAndNetworkNames => 'IP, MAC and network names';

  @override
  String get serialNumbersAndDeviceIds => 'Serial numbers and device IDs';

  @override
  String get yourOwnWords => 'Your own words';

  @override
  String get binaryContentThatCannotBeChecked =>
      'Binary content that cannot be checked';

  @override
  String get copyBranch => 'Copy branch';

  @override
  String get shareMessages => 'Share messages';

  @override
  String get hideSensitiveInformation => 'Hide sensitive information';

  @override
  String get passwordsPeoplePlacesAndAddressesAre =>
      'Passwords, people, places and addresses are replaced in the copy';

  @override
  String get original => 'Original';

  @override
  String get everythingAsReceivedIncludingAnythingSensitive =>
      'Everything as received, including anything sensitive';

  @override
  String get whatToHide => 'What to hide';

  @override
  String found(Object n) {
    return '$n found';
  }

  @override
  String get connectionNameAndBrokerAddress =>
      'Connection name and broker address';

  @override
  String get alsoHideTheseWords => 'Also hide these words';

  @override
  String get customerNameSiteRecipe => 'Customer name, site, recipe';

  @override
  String get separatedByCommasAlsoMatchesTopic =>
      'Separated by commas. Also matches topic and field names.';

  @override
  String get format => 'Format';

  @override
  String get theFileCouldNotBeWritten =>
      'The file could not be written. The device may be full.';

  @override
  String thisCouldNotBePrepared(Object error) {
    return 'This could not be prepared: $error';
  }

  @override
  String get lookingForSensitiveInformation =>
      'Looking for sensitive information';

  @override
  String get theSearchCanMissThingsLook =>
      'The search can miss things. Look through the preview, also at the messages without a finding.';

  @override
  String get messagesInTheAppAndRecordings =>
      'Messages in the app and recordings on this device stay as they are.';

  @override
  String get withFindings => 'With findings';

  @override
  String get withoutFindings => 'Without findings';

  @override
  String thePreviewEndsHereTheFile(Object messages) {
    return 'The preview ends here. The file contains $messages messages.';
  }

  @override
  String get shareRedactedCopy => 'Share redacted copy';

  @override
  String get shareOriginal => 'Share original';

  @override
  String get copyRedacted => 'Copy redacted';

  @override
  String get copyOriginal => 'Copy original';

  @override
  String nothingSensitiveWasFoundInMessage(num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'Nothing sensitive was found in $_temp0.';
  }

  @override
  String noSensitiveInformationWasRecognisedIn(num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'No sensitive information was recognised in $_temp0.';
  }

  @override
  String hiddenInOfMessages(Object changed, Object messages) {
    return 'Hidden in $changed of $messages messages.';
  }

  @override
  String sensitiveInformationInOfMessagesWill(Object changed, Object messages) {
    return 'Sensitive information in $changed of $messages messages will be readable.';
  }

  @override
  String get before => 'Before';

  @override
  String get after => 'After';

  @override
  String get holdTheClockToLeaveKiosk => 'Hold the clock to leave kiosk mode';

  @override
  String get offline => 'Offline';

  @override
  String get showAll => 'Show all';

  @override
  String withAPositionLooksForLat(Object count) {
    return '$count with a position · looks for lat/lon (lng, latitude…) and GeoJSON points';
  }

  @override
  String mapWithPositions(Object count) {
    return 'Map with $count positions';
  }

  @override
  String get openstreetmapContributors => 'OpenStreetMap contributors';

  @override
  String get showStreets => 'Show streets?';

  @override
  String get theImagesComeFromOpenstreetmapOrg =>
      'The images come from openstreetmap.org, which then sees which area you look at. Topics and values are not sent.';

  @override
  String get showLabel => 'Show';

  @override
  String get noTopicsWithCoordinatesYet => 'No topics with coordinates yet';

  @override
  String trackOfPoints(Object count) {
    return ' · track of $count points';
  }

  @override
  String get open => 'Open';

  @override
  String get copyTopic => 'Copy topic';

  @override
  String get topicCopied => 'Topic copied';

  @override
  String get openTopic => 'Open topic';

  @override
  String get reply => 'Reply';

  @override
  String get showInTopics => 'Show in Topics';

  @override
  String get editAndPublish => 'Edit and publish';

  @override
  String get details => 'Details';

  @override
  String get checkTheMarkedFields => 'Check the marked fields';

  @override
  String get passwordNotSaved => 'Password not saved';

  @override
  String get theSecureStorageOfThisDevice =>
      'The secure storage of this device refused the password or keys. The connection works for now, but you will have to enter them again after closing the app.';

  @override
  String get discardChanges => 'Discard changes?';

  @override
  String get whatYouEnteredHereIsNot => 'What you entered here is not saved.';

  @override
  String get signIn => 'Sign-in';

  @override
  String get safety => 'Safety';

  @override
  String get readOnly => 'Read-only';

  @override
  String get neverPublishOnThisConnectionFrom =>
      'Never publish on this connection, from any screen';

  @override
  String get productionBroker => 'Production broker';

  @override
  String get markedInRedAndPublishingAsks =>
      'Marked in red, and publishing asks for confirmation';

  @override
  String get certificates => 'Certificates';

  @override
  String get noneNothingWillBeReceived => 'None: nothing will be received';

  @override
  String get protocolAndSession => 'Protocol and session';

  @override
  String mqttClientId(Object label, Object value) {
    return 'MQTT $label, client ID $value';
  }

  @override
  String get lastWill => 'Last will';

  @override
  String get colour => 'Colour';

  @override
  String get shownInTheList => 'Shown in the list';

  @override
  String get mqttNotEncrypted => 'MQTT, not encrypted';

  @override
  String get mqttWithTls => 'MQTT with TLS';

  @override
  String get websocketNotEncrypted => 'WebSocket, not encrypted';

  @override
  String get websocketWithTls => 'WebSocket with TLS';

  @override
  String get broker => 'Broker';

  @override
  String get hostOrUrl => 'Host or URL';

  @override
  String get enterTheNameOrIpAddress =>
      'Enter the name or IP address of the broker';

  @override
  String get thisAddressWasNotUnderstood => 'This address was not understood';

  @override
  String get onlyTheHostNameOrIp => 'Only the host name or IP address';

  @override
  String get transport => 'Transport';

  @override
  String get port => 'Port';

  @override
  String get to65535 => '1 to 65535';

  @override
  String get websocketPath => 'WebSocket path';

  @override
  String get sameAsTheHost => 'Same as the host';

  @override
  String get thePasswordTravelsUnencryptedToThis =>
      'The password travels unencrypted to this host. Use TLS if the broker offers it.';

  @override
  String get hideLabel => 'Hide';

  @override
  String get usernameOptional => 'Username (optional)';

  @override
  String get passwordOptional => 'Password (optional)';

  @override
  String get keptInThisDevicesSecureStorage =>
      'Kept in this device\'s secure storage';

  @override
  String get azureIotHubToken => 'Azure IoT Hub token';

  @override
  String get signInWithADeviceKey => 'Sign in with a device key instead';

  @override
  String get mqttVersion => 'MQTT version';

  @override
  String get deviceId => 'Device ID';

  @override
  String get clientId => 'Client ID';

  @override
  String get generate => 'Generate';

  @override
  String get addARandomEnding => 'Add a random ending';

  @override
  String get aBrokerAllowsEachClientId =>
      'A broker allows each client ID only once. Turn this on if another device may use this ID; leave it off if the broker expects an exact ID.';

  @override
  String get cleanStart => 'Clean start';

  @override
  String get cleanSession => 'Clean session';

  @override
  String get offTheBrokerKeepsMessagesFor =>
      'Off: the broker keeps messages for this client ID while it is away';

  @override
  String get reconnectAutomatically => 'Reconnect automatically';

  @override
  String get keepAliveInSeconds => 'Keep alive in seconds';

  @override
  String get giveUpConnectingAfterSeconds => 'Give up connecting after seconds';

  @override
  String get sessionExpiryInSeconds => 'Session expiry in seconds';

  @override
  String get registerALastWill => 'Register a last will';

  @override
  String get notUsedWhileTheConnectionIs =>
      'Not used while the connection is read-only';

  @override
  String get theBrokerPublishesThisIfThe =>
      'The broker publishes this if the connection is lost';

  @override
  String get willTopic => 'Will topic';

  @override
  String get willPayload => 'Will payload';

  @override
  String get retainTheWill => 'Retain the will';

  @override
  String get addSubscription => 'Add subscription';

  @override
  String colour2(Object i) {
    return 'Colour $i';
  }

  @override
  String get notChecked => 'Not checked';

  @override
  String get checked => 'Checked';

  @override
  String get ownCa => 'own CA';

  @override
  String loadedPkcs12Bundle(Object name) {
    return 'Loaded PKCS#12 bundle $name';
  }

  @override
  String loaded(Object name) {
    return 'Loaded $name';
  }

  @override
  String get anyMqttBroker => 'Any MQTT broker';

  @override
  String get pickAServiceToFillIn =>
      'Pick a service to fill in its usual settings';

  @override
  String get devicePrimaryKey => 'Device primary key';

  @override
  String get base64KeyFromIotHubDevices =>
      'Base64 key from IoT Hub, Devices. Kept in this device\'s secure storage';

  @override
  String get requiredForSasAuthentication => 'Required for SAS authentication';

  @override
  String get notValidBase64 => 'Not valid Base64';

  @override
  String get tokenLifetimeMinutes => 'Token lifetime (minutes)';

  @override
  String get usernameIsGeneratedAsHostDevice =>
      'Username is generated as <host>/<device ID>/?api-version=… and a new SAS token is created on every connect.';

  @override
  String get acceptAnyCertificate => 'Accept any certificate';

  @override
  String get skipsTheCheckThatThisIs =>
      'Skips the check that this is really your broker. For a self-signed broker, adding its CA certificate below is safer.';

  @override
  String get alpnProtocolsOptional => 'ALPN protocols (optional)';

  @override
  String get commaSeparatedAwsIotCoreOn =>
      'Comma separated. AWS IoT Core on port 443 needs x-amzn-mqtt-ca';

  @override
  String get forBrokersWithAPrivateOr =>
      'For brokers with a private or self-signed certificate';

  @override
  String get clientCertificate2 => 'Client certificate';

  @override
  String get ifTheBrokerAsksClientsFor =>
      'If the broker asks clients for one. Also reads .p12 and .pfx';

  @override
  String get clientPrivateKey => 'Client private key';

  @override
  String get pkcs12ClientCertificate => 'PKCS#12 client certificate';

  @override
  String kbKeptInSecureStorage(Object count) {
    return '$count KB · kept in secure storage';
  }

  @override
  String get pkcs12KeyPassword => 'PKCS#12 / key password';

  @override
  String get privateKeyPassword => 'Private key password';

  @override
  String get pastePemOrLoadAFile => 'Paste PEM or load a file';

  @override
  String get loadFromFile => 'Load from file';

  @override
  String to(Object min, Object max) {
    return '$min to $max';
  }

  @override
  String get thisIsARecording => 'This is a recording';

  @override
  String get toPublishItsMessagesOpenRecordings =>
      'To publish its messages, open Recordings from the list of connections and choose \"Replay to a broker\".';

  @override
  String get readOnlyConnection => 'Read-only connection';

  @override
  String get mqtteyePublishesNothingHereFromAny =>
      'MqttEye publishes nothing here, from any screen. You can change this under Edit connection.';

  @override
  String get deleteTheRetainedMessage => 'Delete the retained message?';

  @override
  String get publishToAProductionBroker => 'Publish to a production broker?';

  @override
  String nothingWasSent(Object e) {
    return 'Nothing was sent: $e';
  }

  @override
  String noReplyOnWithin10S(Object responseTopic, Object topic) {
    return 'No reply on $responseTopic within 10 s. Is a responder listening on $topic?';
  }

  @override
  String get waitingForReply => 'Waiting for reply…';

  @override
  String replyInMs(Object replyAfter, Object size) {
    return 'Reply in $replyAfter ms · $size';
  }

  @override
  String get theIntervalMustBeAtLeast => 'The interval must be at least 0.05 s';

  @override
  String get saveMessage => 'Save message';

  @override
  String replace(Object label) {
    return 'Replace \"$label\"?';
  }

  @override
  String get anotherSavedMessageHasThisName =>
      'Another saved message has this name.';

  @override
  String get replace2 => 'Replace';

  @override
  String saved(Object label) {
    return 'Saved \"$label\"';
  }

  @override
  String get millisecondsSince1970 => 'Milliseconds since 1970';

  @override
  String get secondsSince1970 => 'Seconds since 1970';

  @override
  String get dateAndTime => 'Date and time';

  @override
  String get countsUpWithEveryMessage => 'Counts up with every message';

  @override
  String get randomId => 'Random ID';

  @override
  String get randomNumberBetweenAnd10 => 'Random number between 0 and 10';

  @override
  String get randomWholeNumber => 'Random whole number';

  @override
  String get oneOfTheseWords => 'One of these words';

  @override
  String get trueOrFalse => 'true or false';

  @override
  String get waveBetween18And25Every => 'Wave between 18 and 25 every 60 s';

  @override
  String get climbsFromTo100Every30 => 'Climbs from 0 to 100 every 30 s';

  @override
  String get wandersFrom50InStepsUp => 'Wanders from 50 in steps up to 1';

  @override
  String get filledInAnewForEveryMessage =>
      'Filled in anew for every message sent, handy with Repeat.';

  @override
  String publishTo(Object name) {
    return 'Publish to $name';
  }

  @override
  String isNotConnected(Object name) {
    return '$name is not connected';
  }

  @override
  String get yourUnsentTextFromBefore => 'Your unsent text from before.';

  @override
  String get useLatestValue => 'Use latest value';

  @override
  String get payload => 'Payload';

  @override
  String writeAs(Object label) {
    return 'Write as $label';
  }

  @override
  String get prettyPrint => 'Pretty print';

  @override
  String get minify => 'Minify';

  @override
  String get retain => 'Retain';

  @override
  String get qosSentOnceNeverConfirmed => 'QoS 0: sent once, never confirmed.';

  @override
  String get qosTheBrokerConfirmsMayArrive =>
      'QoS 1: the broker confirms; may arrive twice.';

  @override
  String get qosTheBrokerConfirmsArrivesOnce =>
      'QoS 2: the broker confirms; arrives once.';

  @override
  String get retainTheBrokerKeepsItFor =>
      ' Retain: the broker keeps it for new subscribers.';

  @override
  String get propertiesResponseTopicAndRequestsNeed =>
      'Properties, response topic and requests need MQTT 5. This connection uses MQTT 3.1.1; the version is in its settings.';

  @override
  String get publish => 'Publish';

  @override
  String get stop => 'Stop';

  @override
  String get repeatEvery => 'Repeat every';

  @override
  String get start => 'Start';

  @override
  String get topic => 'Topic';

  @override
  String get mqttProperties => 'MQTT 5 properties';

  @override
  String get contentType => 'Content type';

  @override
  String get expiryInSeconds => 'Expiry in seconds';

  @override
  String get never => 'Never';

  @override
  String get responseTopic2 => 'Response topic';

  @override
  String get correlationData => 'Correlation data';

  @override
  String get sendAndWaitForReply => 'Send and wait for reply';

  @override
  String get key => 'Key';

  @override
  String get removeProperty => 'Remove property';

  @override
  String get userProperty => 'User property';

  @override
  String get savedMessages2 => 'Saved messages';

  @override
  String get retained => ' · retained';

  @override
  String get sendNow => 'Send now';

  @override
  String get openInTheForm => 'Open in the form';

  @override
  String playing(Object name) {
    return 'Playing \"$name\"';
  }

  @override
  String get publishSeveralMessagesWithPausesIn =>
      'Publish several messages with pauses in between';

  @override
  String saved2(Object count) {
    return '$count saved';
  }

  @override
  String get publishedThisSession => 'Published this session';

  @override
  String deleted(Object name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get undo => 'Undo';

  @override
  String get tooMuchDataForAQr => 'Too much data for a QR code';

  @override
  String leftOutToFitUseCopy(Object join) {
    return 'Left out to fit: $join. Use \"Copy as JSON\" to share everything.';
  }

  @override
  String get jsonCopied => 'JSON copied';

  @override
  String get copyJson => 'Copy JSON';

  @override
  String get notAnMqtteyeConnectionQrCode =>
      'Not an MqttEye connection QR code';

  @override
  String couldNotImport(Object e) {
    return 'Could not import: $e';
  }

  @override
  String get scanConnectionQrCode => 'Scan connection QR code';

  @override
  String get cameraUnavailable => 'Camera unavailable';

  @override
  String get allowCameraAccessInSystemSettings =>
      'Allow camera access in system settings to scan QR codes.';

  @override
  String get overdue => 'Overdue';

  @override
  String get quietMin => 'Quiet > 5 min';

  @override
  String get quietH => 'Quiet > 1 h';

  @override
  String notSelectSinceNothingCanArrive(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '',
      'other': ' since $offlineSince',
    });
    return 'Not connected$_temp0. Nothing can arrive, so nothing counts as overdue.';
  }

  @override
  String topicsSilentForMoreThanTheir(Object overdueFactor) {
    return 'Topics silent for more than $overdueFactor× their usual interval, and values only known from the last session.';
  }

  @override
  String get longestSilentFirst => 'Longest silent first.';

  @override
  String get staticRetained => 'Static retained';

  @override
  String get includeRetainedTopicsThatWereOnly =>
      'Include retained topics that were only sent once, such as configuration';

  @override
  String get noTopicsYet => 'No topics yet';

  @override
  String get nothingOverdue => 'Nothing overdue';

  @override
  String get noTopicsThisQuiet => 'No topics this quiet';

  @override
  String get everyTopicWithARegularRhythm =>
      'Every topic with a regular rhythm has reported on time.';

  @override
  String get notSeenSinceTheLastSession => 'not seen since the last session';

  @override
  String usuallyEvery(Object usual) {
    return 'usually every $usual';
  }

  @override
  String get retainedSentOnce => 'retained, sent once';

  @override
  String get notEnoughMessagesToKnowIts =>
      'not enough messages to know its rhythm';

  @override
  String get noRecordingsYet => 'No recordings yet';

  @override
  String get openAConnectionAndChooseTools =>
      'Open a connection and choose Tools, Record messages. The traffic is saved to a file that you can look through, share or replay to a broker later.';

  @override
  String msgs(Object started, Object value, Object messages, Object bytes) {
    return '$started · $value$messages msgs · $bytes';
  }

  @override
  String replay(Object connection) {
    return 'Replay · $connection';
  }

  @override
  String replayMessageMessages(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n messages',
      one: '1 message',
    );
    return 'Replay $_temp0?';
  }

  @override
  String theyArePublishedToOnTheir(Object uri) {
    return 'They are published to $uri on their original topics, including retained ones. Devices listening there may react.';
  }

  @override
  String get replay2 => 'Replay';

  @override
  String sentMessageMessagesTo(num sent, Object name) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent messages',
      one: '1 message',
    );
    return 'Sent $_temp0 to $name';
  }

  @override
  String get deleteRecording => 'Delete recording?';

  @override
  String theFileWithMessageMessagesIs(num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'The file with $_temp0 is removed for good.';
  }

  @override
  String get recording => 'Recording';

  @override
  String get share => 'Share';

  @override
  String get started => 'Started';

  @override
  String get duration => 'Duration';

  @override
  String get messages => 'Messages';

  @override
  String get size => 'Size';

  @override
  String get filter => 'Filter';

  @override
  String get openInExplorer => 'Open in explorer';

  @override
  String get replayToABroker => 'Replay to a broker';

  @override
  String get rePublishesTheReceivedMessagesWith =>
      'Re-publishes the received messages with their original timing to a connected broker (topics, QoS and retain flags are kept). Stops when you leave this screen.';

  @override
  String sent2(Object sent, Object total) {
    return '$sent / $total sent';
  }

  @override
  String get resume => 'Resume';

  @override
  String get pause => 'Pause';

  @override
  String get connectToABrokerFirstTo =>
      'Connect to a broker first to replay into it.';

  @override
  String replayTo(Object name) {
    return 'Replay to $name';
  }

  @override
  String get newResponder => 'New responder';

  @override
  String get noAutoResponders => 'No auto-responders';

  @override
  String get letTheAppPlayADevice =>
      'Let the app play a device or service while you test: when a matching message arrives, it publishes a reply. For example, answer \"devices/+/get\" with the device\'s state, acknowledge commands, or reply to MQTT 5 requests.';

  @override
  String get sendReplies => 'Send replies';

  @override
  String get thisConnectionIsReadOnly => 'This connection is read-only.';

  @override
  String onlyWhileThisConnectionIsOpen(String production) {
    String _temp0 = intl.Intl.selectLogic(production, {
      'yes': ' On a production broker this starts out off.',
      'other': '',
    });
    return 'Only while this connection is open.$_temp0';
  }

  @override
  String get sendAutomaticReplies => 'Send automatic replies?';

  @override
  String get allow => 'Allow';

  @override
  String repliesOnSent(Object describe, Object replyTopic, num id) {
    String _temp0 = intl.Intl.pluralLogic(
      id,
      locale: localeName,
      other: ' · $id sent',
      zero: '',
    );
    return '$describe\nReplies on $replyTopic$_temp0';
  }

  @override
  String get theMqtt5ResponseTopic => 'the MQTT 5 response topic';

  @override
  String get editResponder => 'Edit responder';

  @override
  String get eGFakeThermostat => 'e.g. Fake thermostat';

  @override
  String get eGCmd => 'e.g. cmd';

  @override
  String get condition => 'Condition';

  @override
  String get oldStateReplayedWhenSubscribing =>
      'Old state replayed when subscribing';

  @override
  String get replyTopic => 'Reply topic';

  @override
  String emptyTheRequestsMqttResponseTopic(Object value, Object value2) {
    return 'Empty: the request\'s MQTT 5 response topic. $value and $value2 (level N, -1 = last) work here.';
  }

  @override
  String get replyPayload => 'Reply payload';

  @override
  String get retainReplies => 'Retain replies';

  @override
  String get delayBeforeReplyingSeconds => 'Delay before replying (seconds)';

  @override
  String get to3600 => '0 to 3600';

  @override
  String repliesToTheAppsOwnReplies(Object responderBurstLimit) {
    return 'Replies to the app\'s own replies are ignored, and a rule that fires more than $responderBurstLimit times a second is paused to stop loops.';
  }

  @override
  String get repeatsUntilStopped => 'repeats until stopped';

  @override
  String get runsOnce => 'runs once';

  @override
  String runs(Object n) {
    return 'runs $n×';
  }

  @override
  String get noSequencesYet => 'No sequences yet';

  @override
  String get aSequencePublishesSeveralMessagesWith =>
      'A sequence publishes several messages with pauses in between, e.g. \"set mode, wait 2 s, trigger, wait 5 s, reset\", for repeatable device tests.';

  @override
  String playing2(Object name) {
    return 'Playing \"$name\"';
  }

  @override
  String stepOf(Object sequenceStep, Object count, Object sequenceRound) {
    return 'Step $sequenceStep of $count$sequenceRound';
  }

  @override
  String get lastRunStopped => 'Last run stopped';

  @override
  String stepSteps(num count, Object duration, Object s) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0 · $duration · $s';
  }

  @override
  String get run => 'Run';

  @override
  String run2(Object name) {
    return 'Run \"$name\"?';
  }

  @override
  String get editSequence => 'Edit sequence';

  @override
  String delete3(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get sequence2 => 'Sequence';

  @override
  String get untilStopped => 'until stopped';

  @override
  String get addStep => 'Add step';

  @override
  String step(Object index) {
    return 'Step $index';
  }

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String get thenWaitSeconds => 'Then wait (seconds)';

  @override
  String get secondsOrMore => 'Seconds, 0 or more';

  @override
  String get production => 'Production';

  @override
  String get simulated => 'Simulated';

  @override
  String newAlertNewAlerts(num unseen) {
    String _temp0 = intl.Intl.pluralLogic(
      unseen,
      locale: localeName,
      other: '$unseen new alerts',
      one: '1 new alert',
    );
    return '$_temp0';
  }

  @override
  String get clearAllData2 => 'Clear all data?';

  @override
  String get removesTheTopicsMessagesAndStatistics =>
      'Removes the topics, messages and statistics shown here. Nothing is deleted on the broker. Values it stores come back when you reconnect, others with their next message.';

  @override
  String get clear => 'Clear';

  @override
  String savedMessageMessagesFindThemUnder(num messages) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'Saved $_temp0. Find them under Tools, Recordings.';
  }

  @override
  String get writesEveryMessageToAFile =>
      'Writes every message to a file on this device until you stop (200 MB at most). Payloads are stored as they are, without encryption.';

  @override
  String get onlyTopicsMatching => 'Only topics matching';

  @override
  String couldNotStartRecording(Object e) {
    return 'Could not start recording: $e';
  }

  @override
  String recordingMessageMessages(Object filter, num messages, Object bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return 'Recording $filter· $_temp0 · $bytes';
  }

  @override
  String recordingWithMessageMessagesNotConnected(num streamLength) {
    String _temp0 = intl.Intl.pluralLogic(
      streamLength,
      locale: localeName,
      other: '$streamLength messages',
      one: '1 message',
    );
    return 'Recording with $_temp0. Not connected.';
  }

  @override
  String get theChangedConnectionSettingsApplyAfter =>
      'The changed connection settings apply after reconnecting.';

  @override
  String get reconnect => 'Reconnect';

  @override
  String get moreMessagesArriveThanThisDevice =>
      'More messages arrive than this device can process. Values are shown late; fewer subscriptions would help.';

  @override
  String anotherClientConnectedWithTheClient(Object connectedClientId) {
    return 'Another client connected with the client ID \"$connectedClientId\", so the broker closed this connection.';
  }

  @override
  String theBrokerKeepsClosingThisConnection(Object connectedClientId) {
    return 'The broker keeps closing this connection right after accepting it. Often another client is using the same client ID, \"$connectedClientId\".';
  }

  @override
  String get useANewId => 'Use a new ID';

  @override
  String connectionLostCouldNotConnectTrying(String value, Object secs) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'yes': 'Connection lost',
      'other': 'Could not connect',
    });
    return '$_temp0. Trying again in $secs s.';
  }

  @override
  String get now => 'Now';

  @override
  String get diagnose => 'Diagnose';

  @override
  String get retry => 'Retry';

  @override
  String get notConnected2 => 'Not connected.';

  @override
  String get notConnectedShowingTheLastValues =>
      'Not connected. Showing the last values received.';

  @override
  String get checkTheUsernameAndPasswordSome =>
      '. Check the username and password; some brokers also limit which client IDs may connect.';

  @override
  String get tryAnotherClientId => '. Try another client ID.';

  @override
  String get tryTheOtherMqttVersion => '. Try the other MQTT version.';

  @override
  String get appearance => 'Appearance';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get highlightUpdates => 'Highlight updates';

  @override
  String get flashTopicsInTheTreeWhen =>
      'Flash topics in the tree when they change';

  @override
  String get readableTimestamps => 'Readable timestamps';

  @override
  String get showTheDateNextToNumbers =>
      'Show the date next to numbers that look like Unix timestamps';

  @override
  String get showSysTopics => 'Show \$SYS topics';

  @override
  String get brokerStatisticsTopicsInTheTree =>
      'Broker statistics topics in the tree';

  @override
  String get defaultPayloadView => 'Default payload view';

  @override
  String get keepScreenOn => 'Keep screen on';

  @override
  String get whileABrokerSessionIsOpen => 'While a broker session is open';

  @override
  String get stayConnectedInBackground => 'Stay connected in background';

  @override
  String get keepsReceivingWhileTheAppIs =>
      'Keeps receiving while the app is in the background, with an ongoing notification. Uses more battery. From Android 15 on, at most 6 hours a day. Ends when you swipe the app away.';

  @override
  String get iosPausesAppsInTheBackground =>
      'iOS pauses apps in the background, so connections close and reconnect automatically when you return.';

  @override
  String get privacy => 'Privacy';

  @override
  String get appLock => 'App lock';

  @override
  String get askForFingerprintFaceOrScreen =>
      'Ask for fingerprint, face or screen lock to open MqttEye. Off by default.';

  @override
  String get lockAgainAfter => 'Lock again after';

  @override
  String get timeInTheBackgroundBeforeIt =>
      'Time in the background before it locks';

  @override
  String get immediately => 'Immediately';

  @override
  String get min3 => '1 min';

  @override
  String get hideContentInTheAppSwitcher => 'Hide content in the app switcher';

  @override
  String get showsABlankPageThereScreenshots =>
      'Shows a blank page there. Screenshots stay possible.';

  @override
  String get alsoBlocksScreenshotsAndScreenSharing =>
      'Also blocks screenshots and screen sharing.';

  @override
  String get streetImagesInTheMap => 'Street images in the map';

  @override
  String get fromOpenstreetmapOrgWhichSeesThe =>
      'From openstreetmap.org, which sees the area you look at';

  @override
  String get rememberLastValues => 'Remember last values';

  @override
  String get keepsTheLatestValueOfEvery =>
      'Keeps the latest value of every topic on this device, to show it right after opening the app. Turning this off deletes them.';

  @override
  String get memory => 'Memory';

  @override
  String get historyPerTopic => 'History per topic';

  @override
  String get messagesKeptForHistoryChartsDiffs =>
      'Messages kept for history, charts & diffs';

  @override
  String get dashboardHistory => 'Dashboard history';

  @override
  String get howFarBackValueGaugeAnd =>
      'How far back value, gauge and chart tiles remember (up to 10,000 points per topic), kept across restarts';

  @override
  String get days => '3 days';

  @override
  String get streamBuffer => 'Stream buffer';

  @override
  String get messagesKeptInTheLiveStream => 'Messages kept in the live stream';

  @override
  String get confirmDestructiveActions => 'Confirm destructive actions';

  @override
  String get askBeforeDeletingRetainedMessagesOr =>
      'Ask before deleting retained messages or clearing data';

  @override
  String get backupAndExport => 'Backup and export';

  @override
  String get connectionsDashboardsRulesAndSettingsIn =>
      'Connections, dashboards, rules and settings in one file; passwords only encrypted with a passphrase';

  @override
  String get restoreFromBackup => 'Restore from backup';

  @override
  String get forExampleOnANewPhone => 'For example on a new phone';

  @override
  String get exportAllConnections => 'Export all connections';

  @override
  String connectionConnectionsCopied(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connections',
      one: '1 connection',
    );
    return '$_temp0 copied';
  }

  @override
  String get about => 'About';

  @override
  String get mqttAndOverTcpTlsAnd =>
      'MQTT 3.1.1 and 5.0 over TCP, TLS and WebSockets. No account, no analytics: the app talks only to the brokers you add, and to openstreetmap.org if you allow map images.';

  @override
  String get nothingStored => 'Nothing stored';

  @override
  String onThisDevice(Object bytes) {
    return '$bytes on this device';
  }

  @override
  String delete4(Object toLowerCase) {
    return 'Delete $toLowerCase?';
  }

  @override
  String get forAllConnectionsThisCannotBe =>
      'For all connections. This cannot be undone.';

  @override
  String get lastValues => 'Last values';

  @override
  String get protocol => 'Protocol';

  @override
  String get pingLatency => 'Ping latency';

  @override
  String get reconnects => 'Reconnects';

  @override
  String get received => 'Received';

  @override
  String get published => 'Published';

  @override
  String get retained2 => 'Retained';

  @override
  String historyInMemoryOfAtMost(
    Object historyCost,
    Object maxHistoryCost,
    String memoryTrims,
  ) {
    String _temp0 = intl.Intl.selectLogic(memoryTrims, {
      'yes': ' The limit was reached, so older messages were dropped. Every topic keeps its latest value.',
      'other': '',
    });
    return 'History in memory: $historyCost of at most $maxHistoryCost.$_temp0';
  }

  @override
  String get messagesPerSecond => 'Messages per second';

  @override
  String sPeakMsgSInLast(Object round, Object round2) {
    return '$round/s · peak $round2 msg/s in last 60 s';
  }

  @override
  String get busiestTopics => 'Busiest topics';

  @override
  String get connectionLog => 'Connection log';

  @override
  String get noEvents => 'No events';

  @override
  String get seeTheBrokersOwnStatistics => 'See the broker\'s own statistics';

  @override
  String get manyBrokersMosquittoEmqxPublishVersion =>
      'Many brokers (Mosquitto, EMQX…) publish version, uptime, clients and load under \$SYS, which \"#\" does not include.';

  @override
  String get noMessagesYet => 'No messages yet';

  @override
  String get noMessagesMatchTheFilter => 'No messages match the filter';

  @override
  String get messagesAppearHereAsTheyArrive =>
      'Messages appear here as they arrive, newest first.';

  @override
  String get newest => 'Newest';

  @override
  String newLabel3(Object newWhileHeld) {
    return '$newWhileHeld new';
  }

  @override
  String get selectAMessageToInspectIt => 'Select a message to inspect it';

  @override
  String olderMessageOlderMessagesLeftThe(
    Object dropped,
    Object streamLimit,
    Object maxStreamCost,
    num dropped2,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      dropped2,
      locale: localeName,
      other: '$dropped older messages',
      one: '1 older message',
    );
    return '$_temp0 left the stream, which holds $streamLimit messages or $maxStreamCost. To keep everything, record to a file.';
  }

  @override
  String get publishedOnly => 'published only';

  @override
  String get receivedOnly => 'received only';

  @override
  String get retainedOnly => 'retained only';

  @override
  String get textOrWildcardEGHome => 'Text or wildcard, e.g. home/#';

  @override
  String get publishedHere => 'Published here';

  @override
  String get retainedOnly2 => 'Retained only';

  @override
  String get searchInPayloads => 'Search in payloads';

  @override
  String get clearStream => 'Clear stream';

  @override
  String messageMessages(Object total, num total2) {
    String _temp0 = intl.Intl.pluralLogic(
      total2,
      locale: localeName,
      other: '$total messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String ofMessages(Object shown, Object total) {
    return '$shown of $total messages';
  }

  @override
  String get emptyDeletesTheRetainedMessage =>
      '(empty: deletes the retained message)';

  @override
  String get editSubscription => 'Edit subscription';

  @override
  String get matchesOneLevelMatchesAllRemaining =>
      '+ matches one level, # matches all remaining levels';

  @override
  String get maxQos => 'Max QoS';

  @override
  String get noLocal => 'No local';

  @override
  String get dontReceiveMessagesYouPublish =>
      'Don\'t receive messages you publish';

  @override
  String get retainAsPublished => 'Retain as published';

  @override
  String get keepTheOriginalRetainFlag => 'Keep the original retain flag';

  @override
  String get retainHandling => 'Retain handling';

  @override
  String get noSubscriptions => 'No subscriptions';

  @override
  String get subscribeToATopicFilterSuch =>
      'Subscribe to a topic filter such as # to start receiving messages.';

  @override
  String receive(Object filter) {
    return 'Receive $filter';
  }

  @override
  String topicTopics2(num matched) {
    String _temp0 = intl.Intl.pluralLogic(
      matched,
      locale: localeName,
      other: '$matched topics',
      one: '1 topic',
    );
    return '$_temp0';
  }

  @override
  String get unsubscribe => 'Unsubscribe';

  @override
  String unsubscribedFrom2(Object filter) {
    return 'Unsubscribed from $filter';
  }

  @override
  String get receiving => 'Receiving';

  @override
  String get waitingForBroker => 'Waiting for broker';

  @override
  String get refusedByBroker => 'Refused by broker';

  @override
  String get updated => 'Updated';

  @override
  String get matchesOneLevelEverythingBelow =>
      '+ matches one level, # everything below';

  @override
  String get jsonFieldsColumns => 'JSON fields (columns)';

  @override
  String get emptyShowsTheWholePayload => 'Empty shows the whole payload';

  @override
  String get enterAFilterToCompareTopics =>
      'Enter a filter to compare topics side by side.';

  @override
  String matchingTopicMatchingTopics(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matching topics',
      one: '1 matching topic',
    );
    return '$_temp0';
  }

  @override
  String get noMatchingTopicsYet => 'No matching topics yet';

  @override
  String get editTile => 'Edit tile';

  @override
  String get close => 'Close';

  @override
  String get title => 'Title';

  @override
  String get stateTopic => 'State topic';

  @override
  String get whereTheCurrentValueIsRead =>
      'Where the current value is read from';

  @override
  String get whereCommandsArePublished => 'Where commands are published';

  @override
  String get eGStateOrSensorTemperature => 'e.g. state or sensor.temperature';

  @override
  String get unit => 'Unit';

  @override
  String get step2 => 'Step';

  @override
  String get onPayload => 'On payload';

  @override
  String get offPayload => 'Off payload';

  @override
  String get stateWhenOn => 'State when on';

  @override
  String get sameAsOnPayload => 'Same as on payload';

  @override
  String get stateWhenOff => 'State when off';

  @override
  String get sameAsOffPayload => 'Same as off payload';

  @override
  String get command => 'Command';

  @override
  String get commandTopic => 'Command topic';

  @override
  String get leaveEmptyToPublishToThe =>
      'Leave empty to publish to the state topic';

  @override
  String get payloadTemplate => 'Payload template';

  @override
  String isReplacedEmptySendsTheValue(Object value) {
    return '$value is replaced; empty sends the value as is';
  }

  @override
  String get askBeforeSending => 'Ask before sending';

  @override
  String get forThingsLikeDoorsLocksOr =>
      'For things like doors, locks or pumps, where a mistaken tap matters';

  @override
  String get look => 'Look';

  @override
  String get fullWidth => 'Full width';

  @override
  String get conversion => 'Conversion';

  @override
  String get shownValueReportedMultiplyAddFor =>
      'Shown value = reported × multiply + add. For raw readings, other units or percentages.';

  @override
  String get multiply => 'Multiply';

  @override
  String get decimals => 'Decimals';

  @override
  String get cToF => '°C to °F';

  @override
  String get fToC => '°F to °C';

  @override
  String get to2 => '0–1 to %';

  @override
  String get noConversion => 'No conversion';

  @override
  String newLabel4(Object unseenAlerts) {
    return '$unseenAlerts new';
  }

  @override
  String topicTopicsFailing(num failing) {
    String _temp0 = intl.Intl.pluralLogic(
      failing,
      locale: localeName,
      other: '$failing topics',
      one: '1 topic',
    );
    return '$_temp0 failing';
  }

  @override
  String messageMessages2(num messages, Object bytes) {
    String _temp0 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages messages',
      one: '1 message',
    );
    return '$_temp0, $bytes';
  }

  @override
  String running(Object name) {
    return 'Running \"$name\"';
  }

  @override
  String pausedReady(Object responders) {
    return 'Paused, $responders ready';
  }

  @override
  String refusedByTheBroker(Object refused) {
    return '$refused refused by the broker';
  }

  @override
  String get noMessagesToExport => 'No messages to export';

  @override
  String olderMessagesAreNoLongerIn(Object streamDropped) {
    return '$streamDropped older messages are no longer in memory and are not included.';
  }

  @override
  String get publishToThisTopic => 'Publish to this topic';

  @override
  String get history2 => 'History';

  @override
  String get diff => 'Diff';

  @override
  String notSelectSinceNoNewMessages(String offlineSince) {
    String _temp0 = intl.Intl.selectLogic(offlineSince, {
      'none': '',
      'other': ' since $offlineSince',
    });
    return 'Not connected$_temp0. No new messages can arrive.';
  }

  @override
  String pausedAtNewer(Object timestamp, num node) {
    String _temp0 = intl.Intl.pluralLogic(
      node,
      locale: localeName,
      other: ', $node newer',
      zero: '',
    );
    return 'Paused at $timestamp$_temp0';
  }

  @override
  String fails(Object displayName, Object join) {
    return 'Fails \"$displayName\": $join';
  }

  @override
  String get noValue => 'No value';

  @override
  String get theRetainedMessageWasDeletedFrom =>
      'The retained message was deleted from the broker.';

  @override
  String get theDataWasClearedInThis =>
      'The data was cleared in this app. The topic shows again when a message arrives.';

  @override
  String get nothingWasReceivedOnThisTopic =>
      'Nothing was received on this topic itself, only below it.';

  @override
  String get showInStream => 'Show in Stream';

  @override
  String get removeFromDashboard => 'Remove from dashboard';

  @override
  String get designADashboardTile => 'Design a dashboard tile…';

  @override
  String get createAlert => 'Create alert…';

  @override
  String get createDecoder => 'Create decoder…';

  @override
  String get friendlyName => 'Friendly name…';

  @override
  String get exportHistory => 'Export history…';

  @override
  String get requestSparkplugRebirth => 'Request Sparkplug rebirth';

  @override
  String get deleteRetainedMessage => 'Delete retained message';

  @override
  String get holdTwoMessagesToCompareThem =>
      'Hold two messages to compare them.';

  @override
  String get nowPickTheSecondOne => 'Now pick the second one.';

  @override
  String get twoPickedTheDiffTabCompares =>
      'Two picked. The Diff tab compares them.';

  @override
  String olderMessagesAreNoLongerIn2(Object gone) {
    return '$gone older messages are no longer in memory. Settings has the limit per topic.';
  }

  @override
  String get thatIsEverythingReceivedSinceConnecting =>
      'That is everything received since connecting.';

  @override
  String get fromAnEarlierSession => 'From an earlier session';

  @override
  String get nothingToCompareYet => 'Nothing to compare yet';

  @override
  String get theDiffAppearsOnceThisTopic =>
      'The diff appears once this topic has received at least two messages.';

  @override
  String toApart(Object timestamp, Object timestamp2, Object timestamp3) {
    return '$timestamp to $timestamp2, $timestamp3 apart';
  }

  @override
  String get latestTwo => 'Latest two';

  @override
  String get sameAsBefore => 'Same as before';

  @override
  String removed(Object path) {
    return '$path removed';
  }

  @override
  String wasNow(Object path, Object before, Object after) {
    return '$path was $before, now $after';
  }

  @override
  String more2(Object more) {
    return ', $more more';
  }

  @override
  String get chartThisField => 'Chart this field';

  @override
  String get sameAsTheMessageBefore => 'Same as the message before.';

  @override
  String before2(Object maxLength, Object changed) {
    return 'Before: $maxLength$changed';
  }

  @override
  String get message => 'Message';

  @override
  String get timing => 'Timing';

  @override
  String get justNow => 'just now';

  @override
  String ago3(Object age) {
    return '$age ago';
  }

  @override
  String savedFromAnEarlierSessionNothing(Object ago) {
    return 'Saved from an earlier session, $ago. Nothing received since.';
  }

  @override
  String publishedFromThisApp(Object ago) {
    return 'Published from this app $ago';
  }

  @override
  String storedByTheBrokerDeliveredWhen(Object ago) {
    return 'Stored by the broker, delivered $ago. When it was published is not known.';
  }

  @override
  String receivedMessagesUsuallyComeEverySo(Object ago, Object usual) {
    return 'Received $ago, longer ago than usual (every $usual).';
  }

  @override
  String receivedUsuallyEvery(Object ago, String usual) {
    String _temp0 = intl.Intl.selectLogic(usual, {
      'none': '',
      'other': ', usually every $usual',
    });
    return 'Received $ago$_temp0';
  }

  @override
  String get usualInterval => 'Usual interval';

  @override
  String get shortest => 'Shortest';

  @override
  String get longest => 'Longest';

  @override
  String get basedOn => 'Based on';

  @override
  String theLastLiveMessages(Object count) {
    return 'the last $count live messages';
  }

  @override
  String get nothingToChart => 'Nothing to chart';

  @override
  String get numbersOnOffValuesAndNumeric =>
      'Numbers, on/off values and numeric fields inside JSON can be charted. This topic has none.';

  @override
  String get field => 'Field';

  @override
  String get latest => 'Latest';

  @override
  String get lowest => 'Lowest';

  @override
  String get highest => 'Highest';

  @override
  String get average => 'Average';

  @override
  String get oneValueSoFar => 'One value so far.';

  @override
  String selectTheLineBreaksWhereNothing(Object count, String gaps) {
    String _temp0 = intl.Intl.selectLogic(gaps, {
      'yes': '. The line breaks where nothing arrived for a while.',
      'other': '',
    });
    return '$count values$_temp0';
  }

  @override
  String get holdEachValueUntilTheNext => 'Hold each value until the next';

  @override
  String get forTopicsThatOnlySendChanges =>
      'For topics that only send changes';

  @override
  String get compareWithOtherTopics => 'Compare with other topics';

  @override
  String get selectATopicToSeeIts =>
      'Select a topic to see its value, history and chart';

  @override
  String theBrokerRefusedTheSubscriptionTo(Object single) {
    return 'The broker refused the subscription to $single. Topics may be missing.';
  }

  @override
  String theBrokerRefusedSubscriptionsTopicsMay(Object count) {
    return 'The broker refused $count subscriptions. Topics may be missing.';
  }

  @override
  String get review => 'Review';

  @override
  String get findATopic => 'Find a topic';

  @override
  String get sortAndExpand => 'Sort and expand';

  @override
  String get expandAll => 'Expand all';

  @override
  String get collapseAll => 'Collapse all';

  @override
  String topicLimitReachedMessagesOnOther(
    Object maxTopics,
    Object messagesOnIgnoredTopics,
  ) {
    return 'Topic limit reached ($maxTopics). $messagesOnIgnoredTopics messages on other topics are only in the stream. Subscribe to fewer topics to see them here.';
  }

  @override
  String noTopicsMatch(Object query) {
    return 'No topics match \"$query\"';
  }

  @override
  String get onlyTopicsAndFriendlyNamesAre =>
      'Only topics and friendly names are searched here.';

  @override
  String get searchPayloadsInStream => 'Search payloads in Stream';

  @override
  String get addASubscriptionToChooseWhich =>
      'Add a subscription to choose which topics to receive.';

  @override
  String subscribedToTopicsAppearAsSoon(Object filters) {
    return 'Subscribed to $filters. Topics appear as soon as something is published to them.';
  }

  @override
  String get connectToTheBrokerToBuild =>
      'Connect to the broker to build the topic tree.';

  @override
  String get copyValue => 'Copy value';

  @override
  String get valueCopied => 'Value copied';

  @override
  String get giveItAFriendlyName => 'Give it a friendly name';

  @override
  String rename2(Object path) {
    return 'Rename \"$path\"';
  }

  @override
  String get showAsTable => 'Show as table';

  @override
  String get copyBranchAsJson => 'Copy branch as JSON…';

  @override
  String get expandEverythingBelow => 'Expand everything below';

  @override
  String requestRebirthFrom(Object e) {
    return 'Request rebirth from $e';
  }

  @override
  String sparkplugNcmdToGroup(Object g) {
    return 'Sparkplug NCMD to group $g';
  }

  @override
  String deleteRetainedBelow(Object retainedBelow) {
    return 'Delete $retainedBelow retained below';
  }

  @override
  String get noLongerInMemory => '(no longer in memory)';

  @override
  String get collapse => 'Collapse';

  @override
  String get expand => 'Expand';

  @override
  String get onDashboard => 'On dashboard';

  @override
  String ago4(Object value) {
    return '$value ago';
  }

  @override
  String savedBeforeThisSessionNothingNewer(Object ago) {
    return 'Saved $ago, before this session. Nothing newer received.';
  }

  @override
  String retainedStoredByTheBrokerAnd(Object ago) {
    return 'Retained: stored by the broker and delivered $ago. The broker does not say when it was published.';
  }

  @override
  String lastMessageTheyUsuallyComeEvery(Object ago, Object usual) {
    return 'Last message $ago; they usually come every $usual.';
  }

  @override
  String received2(Object ago) {
    return 'Received $ago';
  }

  @override
  String get topic2 => '1 topic';

  @override
  String topics(Object n) {
    return '$n topics';
  }

  @override
  String get mqtteyeIsLocked => 'MqttEye is locked';

  @override
  String get unlock => 'Unlock';

  @override
  String get connecting => 'Connecting…';

  @override
  String get publishingAsksForConfirmation =>
      'Publishing asks for confirmation';

  @override
  String get thisAppNeverPublishesOnThis =>
      'This app never publishes on this connection';

  @override
  String get demo => 'Demo';

  @override
  String get simulatedOnThisDeviceNoNetwork =>
      'Simulated on this device, no network';

  @override
  String get certificateNotChecked => 'Certificate not checked';

  @override
  String get anyoneOnTheNetworkCouldImpersonate =>
      'Anyone on the network could impersonate this broker';

  @override
  String qualityOfService(Object qos) {
    return 'Quality of service $qos';
  }

  @override
  String get deliveredAsARetainedMessageThe =>
      'Delivered as a retained message: the broker had stored it, so it may be old';

  @override
  String get removedFromDashboard => 'Removed from dashboard';

  @override
  String get copied => 'Copied';

  @override
  String get whatYouEnteredHereHasNot =>
      'What you entered here has not been saved.';

  @override
  String requestRebirthFrom2(Object edge) {
    return 'Request rebirth from $edge?';
  }

  @override
  String get thisIsACommandToThe =>
      'This is a command to the device: \"Node Control/Rebirth = true\". It is expected to resend its birth certificates with all metric names and values.';

  @override
  String get sendCommand => 'Send command';

  @override
  String rebirthRequestSentToWatchFor(Object t) {
    return 'Rebirth request sent to $t. Watch for a new NBIRTH message.';
  }

  @override
  String deleteRetainedMessages(Object n) {
    return 'Delete $n retained messages?';
  }

  @override
  String ifTheBrokerHasStoredA(num n, String subtree) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'If the broker has stored messages for these topics, they',
      one: 'If the broker has stored a message for this topic, it',
    );
    String _temp1 = intl.Intl.selectLogic(subtree, {
      'yes': '\n\nThese are the topics known to have one. There may be more: brokers do not mark live messages as stored.',
      'other': '',
    });
    return '$_temp0 will be gone for everyone, and new subscribers get nothing until something is published again.$_temp1';
  }

  @override
  String deleteRequestSentTheTopicDisappears(num n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n delete requests sent. Topics disappear',
      one: 'Delete request sent. The topic disappears',
    );
    return '$_temp0 once the broker acknowledges.';
  }

  @override
  String get friendlyName2 => 'Friendly name';

  @override
  String get eGKitchenSensor => 'e.g. Kitchen sensor';

  @override
  String shownInsteadOfInTheTree(Object topic) {
    return 'Shown instead of \"$topic\" in the tree, stream, charts and alerts. Leave empty to remove.';
  }

  @override
  String get payloadsAreIdentical => 'Payloads are identical';

  @override
  String lines(Object added, Object removed) {
    return '+$added  −$removed lines';
  }

  @override
  String get showMore => 'Show more';

  @override
  String get fold => 'Fold';

  @override
  String get unfold => 'Unfold';

  @override
  String get newLabel5 => '  new';

  @override
  String was(Object before) {
    return '  was $before';
  }

  @override
  String get changed4 => '  changed';

  @override
  String get wholePayload => 'Whole payload';

  @override
  String get copyPath => 'Copy path';

  @override
  String get pathCopied => 'Path copied';

  @override
  String get emptyPayload => '(empty payload)';

  @override
  String text2(Object d) {
    return 'Decoded$d';
  }

  @override
  String asLabel(Object label) {
    return 'As $label';
  }

  @override
  String get doNotWrapLines => 'Do not wrap lines';

  @override
  String get wrapLines => 'Wrap lines';

  @override
  String get copyPayload => 'Copy payload';

  @override
  String get copiedThePartShown => 'Copied the part shown';

  @override
  String get payloadCopied => 'Payload copied';

  @override
  String asATimestamp(Object plainDate, Object dateTime) {
    return 'As a timestamp: $plainDate ($dateTime)';
  }

  @override
  String showingTheFirstExportTheMessage(Object renderLimit) {
    return 'Showing the first $renderLimit. Export the message to get all of it.';
  }

  @override
  String get direction => 'Direction';

  @override
  String get publishedFromThisApp2 => 'Published from this app';

  @override
  String get delivery => 'Delivery';

  @override
  String get yesTheBrokerWasAskedTo => 'Yes, the broker was asked to keep it';

  @override
  String get no => 'No';

  @override
  String get yesItMayHaveBeenPublished =>
      'Yes, it may have been published long before it arrived';

  @override
  String get notMarkedBrokersLeaveTheMark =>
      'Not marked. Brokers leave the mark out for live messages.';

  @override
  String get yes => 'Yes';

  @override
  String get messageExpiry => 'Message expiry';

  @override
  String get payloadFormat => 'Payload format';

  @override
  String couldNotDecodeThisImage(Object format) {
    return 'Could not decode this $format image';
  }

  @override
  String imageSentAsBase64TapTo(Object format, Object count, String base64) {
    String _temp0 = intl.Intl.selectLogic(base64, {
      'yes': ' · sent as base64',
      'other': '',
    });
    return '$format image · $count$_temp0 · tap to zoom';
  }

  @override
  String get thisIsARecordingNotA => 'This is a recording, not a broker';

  @override
  String get notConnectedNothingWasSent => 'Not connected. Nothing was sent.';

  @override
  String get sentWith => 'Sent with';

  @override
  String qosRetainedTheBrokerKeepsIt(Object qos, String retain) {
    String _temp0 = intl.Intl.selectLogic(retain, {
      'yes': 'retained: the broker keeps it for new subscribers',
      'other': 'not retained',
    });
    return 'QoS $qos, $_temp0';
  }

  @override
  String get keepsPublishingUntilYouStopIt =>
      'Keeps publishing until you stop it.';

  @override
  String get dontAskForSingleMessagesFor =>
      'Don\'t ask for single messages for 5 minutes';

  @override
  String get noDeliveryInformationWasRecordedFor =>
      'No delivery information was recorded for this message.';

  @override
  String get sent3 => 'Sent';

  @override
  String get handedToTheConnectionMqttNever =>
      'Handed to the connection. MQTT never confirms QoS 0, so whether the broker got it is not known. Use QoS 1 to find out.';

  @override
  String sentWithQosTheBrokerHas(Object qos) {
    return 'Sent with QoS $qos. The broker has not answered yet.';
  }

  @override
  String get acknowledgedByBroker => 'Acknowledged by broker';

  @override
  String theBrokerTookTheSelectAfter(String value, String noSubscribers) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'none': '',
      'other': ' after $value ms',
    });
    String _temp1 = intl.Intl.selectLogic(noSubscribers, {
      'yes': 'It reported that nobody is subscribed to this topic. ',
      'other': '',
    });
    return 'The broker took the message$_temp0. ${_temp1}This does not tell whether a device received or acted on it, and brokers may acknowledge messages they then drop.';
  }

  @override
  String reasonGiven(Object reason) {
    return 'Reason given: $reason.';
  }

  @override
  String get noAnswerFromBroker => 'No answer from broker';

  @override
  String noAcknowledgementWithinSTheMessage(Object inSeconds) {
    return 'No acknowledgement within $inSeconds s. The message may still have arrived.';
  }

  @override
  String get outcomeUnknown => 'Outcome unknown';

  @override
  String get theConnectionEndedBeforeTheBroker =>
      'The connection ended before the broker answered. The message may or may not have arrived. Check the topic before sending it again.';

  @override
  String publishingToProductionWithoutAskingLeft(Object value) {
    return 'Publishing to production without asking, $value left';
  }

  @override
  String get askAgain => 'Ask again';

  @override
  String automationsArePublishing(Object count) {
    return '$count automations are publishing';
  }

  @override
  String get stopAll => 'Stop all';

  @override
  String disconnectFrom(Object name) {
    return 'Disconnect from $name?';
  }

  @override
  String get automatedPublishingStops => 'Automated publishing stops.';

  @override
  String messageIsStillWaitingForThe(num waiting) {
    String _temp0 = intl.Intl.pluralLogic(
      waiting,
      locale: localeName,
      other: '$waiting messages are still waiting for the broker; their',
      one: '1 message is still waiting for the broker; its',
    );
    return '$_temp0 outcome will be unknown.';
  }

  @override
  String get theRecordingStaysOpenButReceives =>
      'The recording stays open but receives nothing until you reconnect.';

  @override
  String chartFromToLatestLowestHighest(
    Object time,
    Object time2,
    Object value,
    Object first,
    Object first2,
  ) {
    return 'Chart from $time to $time2, latest $value, lowest $first, highest $first2';
  }
}
