import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ms'),
    Locale('zh'),
  ];

  /// No description provided for @importConnections.
  ///
  /// In en, this message translates to:
  /// **'Import connections'**
  String get importConnections;

  /// No description provided for @scanQrCode.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get scanQrCode;

  /// No description provided for @pasteJson.
  ///
  /// In en, this message translates to:
  /// **'Import from clipboard'**
  String get pasteJson;

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get importFile;

  /// No description provided for @importFileFormats.
  ///
  /// In en, this message translates to:
  /// **'MqttEye, MQTT Explorer or MQTTX'**
  String get importFileFormats;

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Paste exported MqttEye JSON, MQTT Explorer settings.json or an MQTTX export'**
  String get importHint;

  /// No description provided for @recordings.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get recordings;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @newConnection.
  ///
  /// In en, this message translates to:
  /// **'New connection'**
  String get newConnection;

  /// No description provided for @addConnection.
  ///
  /// In en, this message translates to:
  /// **'Add connection'**
  String get addConnection;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @checkConnection.
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get checkConnection;

  /// No description provided for @shareAsQr.
  ///
  /// In en, this message translates to:
  /// **'Share as QR code'**
  String get shareAsQr;

  /// No description provided for @copyAsJson.
  ///
  /// In en, this message translates to:
  /// **'Copy as JSON'**
  String get copyAsJson;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @deleteConnectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteConnectionTitle(String name);

  /// No description provided for @importedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 connection} other{Imported {count} connections}}'**
  String importedCount(int count);

  /// No description provided for @importedCountFrom.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 connection from {source}} other{Imported {count} connections from {source}}}'**
  String importedCountFrom(int count, String source);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore your MQTT broker'**
  String get welcomeTitle;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'See every topic as a live tree, inspect and chart what devices send, and publish messages to test them.'**
  String get welcomeMessage;

  /// No description provided for @tabTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get tabTopics;

  /// No description provided for @tabStream.
  ///
  /// In en, this message translates to:
  /// **'Stream'**
  String get tabStream;

  /// No description provided for @tabPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get tabPublish;

  /// No description provided for @tabDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get tabDashboard;

  /// No description provided for @clearAllData.
  ///
  /// In en, this message translates to:
  /// **'Clear all data'**
  String get clearAllData;

  /// No description provided for @compareTopics.
  ///
  /// In en, this message translates to:
  /// **'Compare topics'**
  String get compareTopics;

  /// No description provided for @quietTopics.
  ///
  /// In en, this message translates to:
  /// **'Quiet topics'**
  String get quietTopics;

  /// No description provided for @payloadChecks.
  ///
  /// In en, this message translates to:
  /// **'Payload checks'**
  String get payloadChecks;

  /// No description provided for @autoResponders.
  ///
  /// In en, this message translates to:
  /// **'Auto-responders'**
  String get autoResponders;

  /// No description provided for @mapView.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapView;

  /// No description provided for @snapshots.
  ///
  /// In en, this message translates to:
  /// **'Snapshots'**
  String get snapshots;

  /// No description provided for @tableView.
  ///
  /// In en, this message translates to:
  /// **'Table view'**
  String get tableView;

  /// No description provided for @setUpDevices.
  ///
  /// In en, this message translates to:
  /// **'Set up devices'**
  String get setUpDevices;

  /// No description provided for @payloadDecoders.
  ///
  /// In en, this message translates to:
  /// **'Payload decoders'**
  String get payloadDecoders;

  /// No description provided for @editConnection.
  ///
  /// In en, this message translates to:
  /// **'Edit connection'**
  String get editConnection;

  /// No description provided for @tabTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tabTools;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @pauseView.
  ///
  /// In en, this message translates to:
  /// **'Pause view'**
  String get pauseView;

  /// No description provided for @resumeView.
  ///
  /// In en, this message translates to:
  /// **'Resume view'**
  String get resumeView;

  /// No description provided for @switchBroker.
  ///
  /// In en, this message translates to:
  /// **'Switch broker'**
  String get switchBroker;

  /// No description provided for @allConnections.
  ///
  /// In en, this message translates to:
  /// **'All connections'**
  String get allConnections;

  /// No description provided for @subscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subscriptions;

  /// No description provided for @startRecording.
  ///
  /// In en, this message translates to:
  /// **'Record messages'**
  String get startRecording;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @sequences.
  ///
  /// In en, this message translates to:
  /// **'Sequences'**
  String get sequences;

  /// No description provided for @exportMessages.
  ///
  /// In en, this message translates to:
  /// **'Export messages'**
  String get exportMessages;

  /// No description provided for @toolsInvestigate.
  ///
  /// In en, this message translates to:
  /// **'Investigate'**
  String get toolsInvestigate;

  /// No description provided for @toolsRecord.
  ///
  /// In en, this message translates to:
  /// **'Record and replay'**
  String get toolsRecord;

  /// No description provided for @toolsWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get toolsWatch;

  /// No description provided for @toolsSimulate.
  ///
  /// In en, this message translates to:
  /// **'Simulate'**
  String get toolsSimulate;

  /// No description provided for @toolsConfigure.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get toolsConfigure;

  /// No description provided for @statisticsHint.
  ///
  /// In en, this message translates to:
  /// **'Traffic, busiest topics, broker load, connection log'**
  String get statisticsHint;

  /// No description provided for @quietTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Which devices stopped sending'**
  String get quietTopicsHint;

  /// No description provided for @compareTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Several values on one chart'**
  String get compareTopicsHint;

  /// No description provided for @tableViewHint.
  ///
  /// In en, this message translates to:
  /// **'One row per device'**
  String get tableViewHint;

  /// No description provided for @snapshotsHint.
  ///
  /// In en, this message translates to:
  /// **'What changed since a saved moment'**
  String get snapshotsHint;

  /// No description provided for @mapViewHint.
  ///
  /// In en, this message translates to:
  /// **'Topics that contain a position'**
  String get mapViewHint;

  /// No description provided for @recordingHint.
  ///
  /// In en, this message translates to:
  /// **'Save everything received to a file'**
  String get recordingHint;

  /// No description provided for @recordingsHint.
  ///
  /// In en, this message translates to:
  /// **'Open, share or replay saved traffic'**
  String get recordingsHint;

  /// No description provided for @alertsHint.
  ///
  /// In en, this message translates to:
  /// **'Notify me when a value crosses a limit'**
  String get alertsHint;

  /// No description provided for @payloadChecksHint.
  ///
  /// In en, this message translates to:
  /// **'Find malformed or out-of-range payloads'**
  String get payloadChecksHint;

  /// No description provided for @sequencesHint.
  ///
  /// In en, this message translates to:
  /// **'Publish several messages in order'**
  String get sequencesHint;

  /// No description provided for @autoRespondersHint.
  ///
  /// In en, this message translates to:
  /// **'Answer messages like a device would'**
  String get autoRespondersHint;

  /// No description provided for @subscriptionsHint.
  ///
  /// In en, this message translates to:
  /// **'Which topics are received'**
  String get subscriptionsHint;

  /// No description provided for @payloadDecodersHint.
  ///
  /// In en, this message translates to:
  /// **'Turn binary payloads into values'**
  String get payloadDecodersHint;

  /// No description provided for @setUpDevicesHint.
  ///
  /// In en, this message translates to:
  /// **'Dashboard tiles for Home Assistant, Zigbee2MQTT and Tasmota'**
  String get setUpDevicesHint;

  /// No description provided for @exportMessagesHint.
  ///
  /// In en, this message translates to:
  /// **'JSON or CSV of the stream'**
  String get exportMessagesHint;

  /// No description provided for @checkConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'Test each step from DNS to publish'**
  String get checkConnectionHint;

  /// No description provided for @demoTitle.
  ///
  /// In en, this message translates to:
  /// **'Try the demo'**
  String get demoTitle;

  /// No description provided for @demoHint.
  ///
  /// In en, this message translates to:
  /// **'Simulated devices inside the app. No network, nothing to set up.'**
  String get demoHint;

  /// No description provided for @publicBrokers.
  ///
  /// In en, this message translates to:
  /// **'Public test brokers'**
  String get publicBrokers;

  /// No description provided for @publicBrokersHint.
  ///
  /// In en, this message translates to:
  /// **'Shared with everyone. Not for private data.'**
  String get publicBrokersHint;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @nowShort.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get nowShort;

  /// No description provided for @unitSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String unitSeconds(Object n);

  /// No description provided for @unitMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n}m'**
  String unitMinutes(Object n);

  /// No description provided for @unitHours.
  ///
  /// In en, this message translates to:
  /// **'{n}h'**
  String unitHours(Object n);

  /// No description provided for @unitDays.
  ///
  /// In en, this message translates to:
  /// **'{n}d'**
  String unitDays(Object n);

  /// No description provided for @topicCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 topic} other{{shown} topics}}'**
  String topicCount(num count, Object shown);

  /// No description provided for @messageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{shown} messages}}'**
  String messageCount(num count, Object shown);

  /// No description provided for @sequenceRound.
  ///
  /// In en, this message translates to:
  /// **', round {round}'**
  String sequenceRound(Object round);

  /// No description provided for @sequenceRoundOf.
  ///
  /// In en, this message translates to:
  /// **', round {round} of {rounds}'**
  String sequenceRoundOf(Object round, Object rounds);

  /// No description provided for @emptyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get emptyPlaceholder;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @activeRules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active rule} other{{count} active rules}}'**
  String activeRules(num count);

  /// No description provided for @checkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 check} other{{count} checks}}'**
  String checkCount(num count);

  /// No description provided for @sequenceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sequence} other{{count} sequences}}'**
  String sequenceCount(num count);

  /// No description provided for @activeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeCount(Object count);

  /// No description provided for @decoderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 decoder} other{{count} decoders}}'**
  String decoderCount(num count);

  /// No description provided for @decoderNamed.
  ///
  /// In en, this message translates to:
  /// **'Decoder: {name}'**
  String decoderNamed(Object name);

  /// No description provided for @kindText.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get kindText;

  /// No description provided for @kindBinary.
  ///
  /// In en, this message translates to:
  /// **'binary'**
  String get kindBinary;

  /// No description provided for @wholeValue.
  ///
  /// In en, this message translates to:
  /// **'(value)'**
  String get wholeValue;

  /// No description provided for @statLast.
  ///
  /// In en, this message translates to:
  /// **'last'**
  String get statLast;

  /// No description provided for @statMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get statMin;

  /// No description provided for @statMax.
  ///
  /// In en, this message translates to:
  /// **'max'**
  String get statMax;

  /// No description provided for @offShort.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get offShort;

  /// No description provided for @recordingState.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recordingState;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'once'**
  String get repeatOnce;

  /// No description provided for @pageNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Garage'**
  String get pageNameHint;

  /// No description provided for @bytesLabel.
  ///
  /// In en, this message translates to:
  /// **'Bytes'**
  String get bytesLabel;

  /// No description provided for @fileLabel.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get fileLabel;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get reconnecting;

  /// No description provided for @inTime.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String inTime(Object time);

  /// No description provided for @backgroundEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'Background connection ended'**
  String get backgroundEndedTitle;

  /// No description provided for @backgroundEndedByAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android ended it: from version 15 it allows 6 hours a day. Nothing is received and no alert fires until you open MqttEye.'**
  String get backgroundEndedByAndroid;

  /// No description provided for @backgroundNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Android did not allow the background connection. MqttEye only receives while it is open.'**
  String get backgroundNotStarted;

  /// No description provided for @backgroundReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to {name}'**
  String backgroundReconnecting(Object name);

  /// No description provided for @backgroundConnectedOf.
  ///
  /// In en, this message translates to:
  /// **'Connected to {n} of {count} brokers'**
  String backgroundConnectedOf(Object n, Object count);

  /// No description provided for @alertsOnlyWhileOpenIos.
  ///
  /// In en, this message translates to:
  /// **'Alerts only fire while MqttEye is open: iOS pauses apps in the background.'**
  String get alertsOnlyWhileOpenIos;

  /// No description provided for @alertsOnlyWhileOpen.
  ///
  /// In en, this message translates to:
  /// **'Alerts only fire while MqttEye is open.'**
  String get alertsOnlyWhileOpen;

  /// No description provided for @stayConnectedAction.
  ///
  /// In en, this message translates to:
  /// **'Stay connected'**
  String get stayConnectedAction;

  /// No description provided for @alertsNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for MqttEye, so alerts only show inside the app. Allow them in the system settings.'**
  String get alertsNotificationsOff;

  /// No description provided for @automationStoppedBySettings.
  ///
  /// In en, this message translates to:
  /// **'Automated publishing was stopped because the connection\'s settings changed.'**
  String get automationStoppedBySettings;

  /// No description provided for @brokerDoesNotAnswer.
  ///
  /// In en, this message translates to:
  /// **'The broker no longer answers'**
  String get brokerDoesNotAnswer;

  /// No description provided for @checkUsedOwnClientId.
  ///
  /// In en, this message translates to:
  /// **'Checked with a client ID of its own, so that your connection and its stored messages are left alone.'**
  String get checkUsedOwnClientId;

  /// No description provided for @checkUsedOwnClientIdRefused.
  ///
  /// In en, this message translates to:
  /// **'The check used a client ID of its own to leave your connection alone, and the broker refused it. Some brokers only accept registered client IDs. This says nothing about your own connection. To check with its client ID, disconnect first.'**
  String get checkUsedOwnClientIdRefused;

  /// No description provided for @checkInconclusive.
  ///
  /// In en, this message translates to:
  /// **'Login not checked'**
  String get checkInconclusive;

  /// No description provided for @checkInconclusiveDetail.
  ///
  /// In en, this message translates to:
  /// **'The broker can be reached. The login was not checked, to leave your open connection alone.'**
  String get checkInconclusiveDetail;

  /// No description provided for @passwordsAndKeysAreKept.
  ///
  /// In en, this message translates to:
  /// **'The backup has no passwords or keys; those on this device stay as they are.'**
  String get passwordsAndKeysAreKept;

  /// No description provided for @passphraseTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters, for example several words.'**
  String get passphraseTooShort;

  /// No description provided for @importedRepliesAreOff.
  ///
  /// In en, this message translates to:
  /// **'The connection has auto-responders, which publish by themselves. They are switched off; check them before switching them on.'**
  String get importedRepliesAreOff;

  /// No description provided for @connectionsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved connection} other{{count} saved connections}} could not be read. Nothing was deleted: the data is kept in case a newer version can read it. If you have a backup, restore it in Settings.'**
  String connectionsUnreadable(num count);

  /// No description provided for @copyOf.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String copyOf(Object name);

  /// No description provided for @qrContents.
  ///
  /// In en, this message translates to:
  /// **'Scan with MqttEye (More, then Scan QR code). It contains the address, the user name and saved messages. Passwords and private keys are left out, also where they were found in saved messages.'**
  String get qrContents;

  /// No description provided for @exportContents.
  ///
  /// In en, this message translates to:
  /// **'Copies JSON to the clipboard: addresses, user names, dashboards and saved messages. Passwords and keys are left out, also those recognised in saved messages. Check notes and texts yourself.'**
  String get exportContents;

  /// No description provided for @backupContents.
  ///
  /// In en, this message translates to:
  /// **'Passwords and keys are included only encrypted with a passphrase. You need it to restore them; it can\'t be recovered. Everything else, such as addresses, user names and saved messages, is readable in the file either way.'**
  String get backupContents;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @discardUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Discard the unreadable connections?'**
  String get discardUnreadable;

  /// No description provided for @discardUnreadableDetail.
  ///
  /// In en, this message translates to:
  /// **'They are deleted from this device for good.'**
  String get discardUnreadableDetail;

  /// No description provided for @connectionLostNoAlerts.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get connectionLostNoAlerts;

  /// No description provided for @connectionLostNoAlertsDetail.
  ///
  /// In en, this message translates to:
  /// **'No alerts from {name} until it is connected again.'**
  String connectionLostNoAlertsDetail(Object name);

  /// No description provided for @alertHiddenContent.
  ///
  /// In en, this message translates to:
  /// **'An alert fired. Open MqttEye to see it.'**
  String get alertHiddenContent;

  /// No description provided for @checkingPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Checking the passphrase…'**
  String get checkingPassphrase;

  /// No description provided for @pausedAtStillReceiving.
  ///
  /// In en, this message translates to:
  /// **'Paused at {time}. Messages are still being received.'**
  String pausedAtStillReceiving(Object time);

  /// No description provided for @retainedDeleteRequested.
  ///
  /// In en, this message translates to:
  /// **'Yes, and empty: the broker was asked to delete the stored message'**
  String get retainedDeleteRequested;

  /// No description provided for @yourTextWasReplaced.
  ///
  /// In en, this message translates to:
  /// **'What you had typed was replaced.'**
  String get yourTextWasReplaced;

  /// No description provided for @connectingWorksPublishingNotTried.
  ///
  /// In en, this message translates to:
  /// **'Connecting works. Publishing was not tried. Warnings (if any) are listed below.'**
  String get connectingWorksPublishingNotTried;

  /// No description provided for @hostNameNotFound.
  ///
  /// In en, this message translates to:
  /// **'The host name was not found. Check the spelling and your network.'**
  String get hostNameNotFound;

  /// No description provided for @nothingAnswersOnThisPort.
  ///
  /// In en, this message translates to:
  /// **'Connection refused: nothing answers on this port.'**
  String get nothingAnswersOnThisPort;

  /// No description provided for @brokerClosedTheConnection.
  ///
  /// In en, this message translates to:
  /// **'The broker closed the connection.'**
  String get brokerClosedTheConnection;

  /// No description provided for @brokerCannotBeReached.
  ///
  /// In en, this message translates to:
  /// **'The broker can\'t be reached from this network.'**
  String get brokerCannotBeReached;

  /// No description provided for @portMayExpectTls.
  ///
  /// In en, this message translates to:
  /// **'This port may expect an encrypted connection: try MQTT with TLS.'**
  String get portMayExpectTls;

  /// No description provided for @receivedAt.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get receivedAt;

  /// No description provided for @repliesPausedAfterBreak.
  ///
  /// In en, this message translates to:
  /// **'Replies are paused: the connection to this production broker was interrupted. Allow them again in Auto-responders.'**
  String get repliesPausedAfterBreak;

  /// No description provided for @backgroundEndedNote.
  ///
  /// In en, this message translates to:
  /// **'Android ended the background connection while the app was closed. Messages and alerts since then may be missing.'**
  String get backgroundEndedNote;

  /// No description provided for @importedPlaceholders.
  ///
  /// In en, this message translates to:
  /// **'Some messages contain {mark} where a password or code was left out. Fill it in before sending them.'**
  String importedPlaceholders(Object mark);

  /// No description provided for @passwordsNotStored.
  ///
  /// In en, this message translates to:
  /// **'The password or keys of {count, plural, =1{one connection} other{{count} connections}} could not be stored. They last until the app is closed.'**
  String passwordsNotStored(num count);

  /// No description provided for @resetSecureStorage.
  ///
  /// In en, this message translates to:
  /// **'Reset secure storage'**
  String get resetSecureStorage;

  /// No description provided for @resetSecureStorageDetail.
  ///
  /// In en, this message translates to:
  /// **'The device can no longer read or write the storage that holds passwords and keys, for example after its screen lock changed. Resetting deletes what is in it. What the app still knows is saved again; enter the rest in each connection.'**
  String get resetSecureStorageDetail;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @secureStorageStillFails.
  ///
  /// In en, this message translates to:
  /// **'The secure storage still does not work.'**
  String get secureStorageStillFails;

  /// No description provided for @brokerDoesNotAnswerLogin.
  ///
  /// In en, this message translates to:
  /// **'The broker accepted the connection but did not answer the login. It may be overloaded, or not be an MQTT broker.'**
  String get brokerDoesNotAnswerLogin;

  /// No description provided for @sendPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Send without the password?'**
  String get sendPlaceholderTitle;

  /// No description provided for @sendPlaceholderDetail.
  ///
  /// In en, this message translates to:
  /// **'The message contains {mark}, which stands for a password or code left out when it was shared. It would be sent like this.'**
  String sendPlaceholderDetail(Object mark);

  /// No description provided for @publishAnyway.
  ///
  /// In en, this message translates to:
  /// **'Send anyway'**
  String get publishAnyway;

  /// No description provided for @sameValuesOtherFormat.
  ///
  /// In en, this message translates to:
  /// **'Same values, written differently.'**
  String get sameValuesOtherFormat;

  /// No description provided for @deleteRetainedLocalToo.
  ///
  /// In en, this message translates to:
  /// **'The history of the topic on this device is deleted as well.'**
  String get deleteRetainedLocalToo;

  /// No description provided for @messageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'MQTT can\'t carry a message this large.'**
  String get messageTooLarge;

  /// No description provided for @compactRows.
  ///
  /// In en, this message translates to:
  /// **'Compact rows'**
  String get compactRows;

  /// No description provided for @compactRowsHint.
  ///
  /// In en, this message translates to:
  /// **'One line per topic and message, so more fits on the screen'**
  String get compactRowsHint;

  /// No description provided for @formatShort.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get formatShort;

  /// No description provided for @placeholderShort.
  ///
  /// In en, this message translates to:
  /// **'Placeholder'**
  String get placeholderShort;

  /// No description provided for @repeatMenu.
  ///
  /// In en, this message translates to:
  /// **'Repeat…'**
  String get repeatMenu;

  /// No description provided for @repeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat this message'**
  String get repeatTitle;

  /// No description provided for @repeatExplained.
  ///
  /// In en, this message translates to:
  /// **'Sends it again and again until you stop it. Changes you make later are not picked up.'**
  String get repeatExplained;

  /// No description provided for @savedMessagesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Save a message to send it again later with one tap.'**
  String get savedMessagesEmpty;

  /// No description provided for @toolsNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get toolsNow;

  /// No description provided for @toolsFindProblem.
  ///
  /// In en, this message translates to:
  /// **'Find a problem'**
  String get toolsFindProblem;

  /// No description provided for @toolsLookAtData.
  ///
  /// In en, this message translates to:
  /// **'Look at data'**
  String get toolsLookAtData;

  /// No description provided for @toolsWatchRecord.
  ///
  /// In en, this message translates to:
  /// **'Watch and record'**
  String get toolsWatchRecord;

  /// No description provided for @toolsAutomate.
  ///
  /// In en, this message translates to:
  /// **'Send automatically'**
  String get toolsAutomate;

  /// No description provided for @exportEmpty.
  ///
  /// In en, this message translates to:
  /// **'The stream is empty'**
  String get exportEmpty;

  /// No description provided for @payloadEncoding.
  ///
  /// In en, this message translates to:
  /// **'Payload format'**
  String get payloadEncoding;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'MQTT in eleven words'**
  String get terms;

  /// No description provided for @termsHint.
  ///
  /// In en, this message translates to:
  /// **'New to MQTT? What the words in this app mean.'**
  String get termsHint;

  /// No description provided for @termsLink.
  ///
  /// In en, this message translates to:
  /// **'What do these words mean?'**
  String get termsLink;

  /// No description provided for @termBroker.
  ///
  /// In en, this message translates to:
  /// **'The server in the middle. Devices send their messages to it, and it passes them on to everyone who subscribed.'**
  String get termBroker;

  /// No description provided for @termTopic.
  ///
  /// In en, this message translates to:
  /// **'The address of a message. Levels are separated by /, as in hall/pump/pressure. Nobody creates topics beforehand: publishing is enough.'**
  String get termTopic;

  /// No description provided for @termSubscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription and wildcards'**
  String get termSubscriptionTitle;

  /// No description provided for @termSubscription.
  ///
  /// In en, this message translates to:
  /// **'Tells the broker which topics you want. + stands for one level, # for everything below: hall/+/pressure, hall/#'**
  String get termSubscription;

  /// No description provided for @termPayload.
  ///
  /// In en, this message translates to:
  /// **'The content of a message, often a number, a word or JSON. MQTT itself doesn\'t look inside.'**
  String get termPayload;

  /// No description provided for @termQos.
  ///
  /// In en, this message translates to:
  /// **'How carefully a message is handed over between one client and the broker. 0: sent once, never confirmed. 1: confirmed, may arrive twice. 2: confirmed, arrives once. None of them says that a device received the message or acted on it.'**
  String get termQos;

  /// No description provided for @termRetainedTitle.
  ///
  /// In en, this message translates to:
  /// **'Retained message'**
  String get termRetainedTitle;

  /// No description provided for @termRetained.
  ///
  /// In en, this message translates to:
  /// **'The broker keeps the last retained message of a topic and gives it to everyone who subscribes later, so it can be old. An empty retained message deletes it.'**
  String get termRetained;

  /// No description provided for @termClientId.
  ///
  /// In en, this message translates to:
  /// **'The name of a connection at the broker. When two connections use the same one, the broker closes the older.'**
  String get termClientId;

  /// No description provided for @termSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Session and clean start'**
  String get termSessionTitle;

  /// No description provided for @termSession.
  ///
  /// In en, this message translates to:
  /// **'With clean start (clean session) off, the broker can remember your subscriptions and keep QoS 1 and 2 messages for you while you are away.'**
  String get termSession;

  /// No description provided for @termKeepAlive.
  ///
  /// In en, this message translates to:
  /// **'How often a quiet connection shows that it is still there. If the broker hears nothing for one and a half times as long, it ends the connection.'**
  String get termKeepAlive;

  /// No description provided for @termWill.
  ///
  /// In en, this message translates to:
  /// **'A message left with the broker in advance. It is published when the connection breaks without a goodbye; many devices report \"offline\" this way.'**
  String get termWill;

  /// No description provided for @termSys.
  ///
  /// In en, this message translates to:
  /// **'Topics where some brokers publish figures about themselves. Not every broker has them, and many hide them.'**
  String get termSys;

  /// No description provided for @theDeviceKeyIsNotValid.
  ///
  /// In en, this message translates to:
  /// **'The device key is not valid Base64'**
  String get theDeviceKeyIsNotValid;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @uptime.
  ///
  /// In en, this message translates to:
  /// **'Uptime'**
  String get uptime;

  /// No description provided for @clientsConnected.
  ///
  /// In en, this message translates to:
  /// **'Clients connected'**
  String get clientsConnected;

  /// No description provided for @clientsTotal.
  ///
  /// In en, this message translates to:
  /// **'Clients total'**
  String get clientsTotal;

  /// No description provided for @retainedMessages.
  ///
  /// In en, this message translates to:
  /// **'Retained messages'**
  String get retainedMessages;

  /// No description provided for @messagesIn.
  ///
  /// In en, this message translates to:
  /// **'Messages in'**
  String get messagesIn;

  /// No description provided for @messagesOut.
  ///
  /// In en, this message translates to:
  /// **'Messages out'**
  String get messagesOut;

  /// No description provided for @dataIn.
  ///
  /// In en, this message translates to:
  /// **'Data in'**
  String get dataIn;

  /// No description provided for @dataOut.
  ///
  /// In en, this message translates to:
  /// **'Data out'**
  String get dataOut;

  /// No description provided for @messagesReceived.
  ///
  /// In en, this message translates to:
  /// **'Messages received'**
  String get messagesReceived;

  /// No description provided for @messagesSent.
  ///
  /// In en, this message translates to:
  /// **'Messages sent'**
  String get messagesSent;

  /// No description provided for @heap.
  ///
  /// In en, this message translates to:
  /// **'Heap'**
  String get heap;

  /// No description provided for @thisIsNotPemTextIt.
  ///
  /// In en, this message translates to:
  /// **'This is not PEM text. It should start with -----BEGIN.'**
  String get thisIsNotPemTextIt;

  /// No description provided for @thisIsAPrivateKeyNot.
  ///
  /// In en, this message translates to:
  /// **'This is a private key, not a certificate.'**
  String get thisIsAPrivateKeyNot;

  /// No description provided for @thisIsACertificateNotA.
  ///
  /// In en, this message translates to:
  /// **'This is a certificate, not a private key.'**
  String get thisIsACertificateNotA;

  /// No description provided for @theEndIsMissing.
  ///
  /// In en, this message translates to:
  /// **'The end is missing.'**
  String get theEndIsMissing;

  /// No description provided for @thisKeyDoesNotBelongTo.
  ///
  /// In en, this message translates to:
  /// **'This key does not belong to the client certificate.'**
  String get thisKeyDoesNotBelongTo;

  /// No description provided for @theKeyIsEncryptedEnterIts.
  ///
  /// In en, this message translates to:
  /// **'The key is encrypted; enter its password below.'**
  String get theKeyIsEncryptedEnterIts;

  /// No description provided for @theKeyCouldNotBeRead.
  ///
  /// In en, this message translates to:
  /// **'The key could not be read. Is it complete, and does it need a password?'**
  String get theKeyCouldNotBeRead;

  /// No description provided for @theCertificateCouldNotBeRead.
  ///
  /// In en, this message translates to:
  /// **'The certificate could not be read. Is it complete?'**
  String get theCertificateCouldNotBeRead;

  /// No description provided for @noCertificateOrPrivateKeyFound.
  ///
  /// In en, this message translates to:
  /// **'No certificate or private key found in the file'**
  String get noCertificateOrPrivateKeyFound;

  /// No description provided for @unrecognisedCertificateFormat.
  ///
  /// In en, this message translates to:
  /// **'Unrecognised certificate format'**
  String get unrecognisedCertificateFormat;

  /// No description provided for @zigbeeDevice.
  ///
  /// In en, this message translates to:
  /// **'Zigbee device'**
  String get zigbeeDevice;

  /// No description provided for @ago.
  ///
  /// In en, this message translates to:
  /// **'{s} ago'**
  String ago(Object s);

  /// No description provided for @couldNotReadLoadItAgain.
  ///
  /// In en, this message translates to:
  /// **'{name}: could not read {what}, load it again in the editor.'**
  String couldNotReadLoadItAgain(Object name, Object what);

  /// No description provided for @aCertificate.
  ///
  /// In en, this message translates to:
  /// **'a certificate'**
  String get aCertificate;

  /// No description provided for @mqttIsNotSupportedUsing.
  ///
  /// In en, this message translates to:
  /// **'{name}: MQTT 3.1 is not supported, using 3.1.1.'**
  String mqttIsNotSupportedUsing(Object name);

  /// No description provided for @caCertificate.
  ///
  /// In en, this message translates to:
  /// **'CA certificate'**
  String get caCertificate;

  /// No description provided for @clientCertificate.
  ///
  /// In en, this message translates to:
  /// **'client certificate'**
  String get clientCertificate;

  /// No description provided for @clientKey.
  ///
  /// In en, this message translates to:
  /// **'client key'**
  String get clientKey;

  /// No description provided for @theIsAFileOnAnother.
  ///
  /// In en, this message translates to:
  /// **'{name}: the {label} is a file on another computer ({v}); load it again in the editor.'**
  String theIsAFileOnAnother(Object name, Object label, Object v);

  /// No description provided for @sAgo.
  ///
  /// In en, this message translates to:
  /// **'{inSeconds}s ago'**
  String sAgo(Object inSeconds);

  /// No description provided for @mAgo.
  ///
  /// In en, this message translates to:
  /// **'{inMinutes}m ago'**
  String mAgo(Object inMinutes);

  /// No description provided for @hAgo.
  ///
  /// In en, this message translates to:
  /// **'{inHours}h ago'**
  String hAgo(Object inHours);

  /// No description provided for @dAgo.
  ///
  /// In en, this message translates to:
  /// **'{inDays}d ago'**
  String dAgo(Object inDays);

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// No description provided for @moreBytes.
  ///
  /// In en, this message translates to:
  /// **'… {count} more bytes'**
  String moreBytes(Object count);

  /// No description provided for @notAValidProtobufMessage.
  ///
  /// In en, this message translates to:
  /// **'(not a valid protobuf message)'**
  String get notAValidProtobufMessage;

  /// No description provided for @notValidCbor.
  ///
  /// In en, this message translates to:
  /// **'(not valid CBOR)'**
  String get notValidCbor;

  /// No description provided for @notValidMessagepack.
  ///
  /// In en, this message translates to:
  /// **'(not valid MessagePack)'**
  String get notValidMessagepack;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'[{f} image · {count}]'**
  String image(Object f, Object count);

  /// No description provided for @invalidJson.
  ///
  /// In en, this message translates to:
  /// **'Invalid JSON: {e}'**
  String invalidJson(Object e);

  /// No description provided for @invalidHexString.
  ///
  /// In en, this message translates to:
  /// **'Invalid hex string'**
  String get invalidHexString;

  /// No description provided for @invalidBase64String.
  ///
  /// In en, this message translates to:
  /// **'Invalid Base64 string'**
  String get invalidBase64String;

  /// No description provided for @expected.
  ///
  /// In en, this message translates to:
  /// **'Expected {r}'**
  String expected(Object r);

  /// No description provided for @metricMustBeANumberBool.
  ///
  /// In en, this message translates to:
  /// **'Metric \"{name}\" must be a number, bool or string'**
  String metricMustBeANumberBool(Object name);

  /// No description provided for @seqMustBeANumber.
  ///
  /// In en, this message translates to:
  /// **'\"seq\" must be a number'**
  String get seqMustBeANumber;

  /// No description provided for @placeholders.
  ///
  /// In en, this message translates to:
  /// **'Placeholders: {value}'**
  String placeholders(Object value);

  /// No description provided for @boolean.
  ///
  /// In en, this message translates to:
  /// **'Boolean'**
  String get boolean;

  /// No description provided for @invalidSparkplugPayload.
  ///
  /// In en, this message translates to:
  /// **'Invalid Sparkplug payload: {e}'**
  String invalidSparkplugPayload(Object e);

  /// No description provided for @topicFilterCannotBeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Topic filter cannot be empty'**
  String get topicFilterCannotBeEmpty;

  /// No description provided for @topicFilterCannotContainNul.
  ///
  /// In en, this message translates to:
  /// **'Topic filter cannot contain NUL'**
  String get topicFilterCannotContainNul;

  /// No description provided for @mustOccupyAnEntireLevel.
  ///
  /// In en, this message translates to:
  /// **'\'#\' must occupy an entire level'**
  String get mustOccupyAnEntireLevel;

  /// No description provided for @mustBeTheLastLevel.
  ///
  /// In en, this message translates to:
  /// **'\'#\' must be the last level'**
  String get mustBeTheLastLevel;

  /// No description provided for @mustOccupyAnEntireLevel2.
  ///
  /// In en, this message translates to:
  /// **'\'+\' must occupy an entire level'**
  String get mustOccupyAnEntireLevel2;

  /// No description provided for @topicCannotBeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Topic cannot be empty'**
  String get topicCannotBeEmpty;

  /// No description provided for @wildcardsAreNotAllowedWhenPublishing.
  ///
  /// In en, this message translates to:
  /// **'Wildcards are not allowed when publishing'**
  String get wildcardsAreNotAllowedWhenPublishing;

  /// No description provided for @topicCannotContainNul.
  ///
  /// In en, this message translates to:
  /// **'Topic cannot contain NUL'**
  String get topicCannotContainNul;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @recentlyUpdated.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get recentlyUpdated;

  /// No description provided for @mostMessages.
  ///
  /// In en, this message translates to:
  /// **'Most messages'**
  String get mostMessages;

  /// No description provided for @anyMessage.
  ///
  /// In en, this message translates to:
  /// **'Any message'**
  String get anyMessage;

  /// No description provided for @valueChanged.
  ///
  /// In en, this message translates to:
  /// **'Value changed'**
  String get valueChanged;

  /// No description provided for @equals.
  ///
  /// In en, this message translates to:
  /// **'Equals'**
  String get equals;

  /// No description provided for @doesNotEqual.
  ///
  /// In en, this message translates to:
  /// **'Does not equal'**
  String get doesNotEqual;

  /// No description provided for @contains.
  ///
  /// In en, this message translates to:
  /// **'Contains'**
  String get contains;

  /// No description provided for @greaterThan.
  ///
  /// In en, this message translates to:
  /// **'Greater than'**
  String get greaterThan;

  /// No description provided for @lessThan.
  ///
  /// In en, this message translates to:
  /// **'Less than'**
  String get lessThan;

  /// No description provided for @noMessageFor.
  ///
  /// In en, this message translates to:
  /// **'No message for'**
  String get noMessageFor;

  /// No description provided for @anyMessageOn.
  ///
  /// In en, this message translates to:
  /// **'Any message on {subject}'**
  String anyMessageOn(Object subject);

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'{subject} changed'**
  String changed(Object subject);

  /// No description provided for @contains2.
  ///
  /// In en, this message translates to:
  /// **'{subject} contains \"{value}\"'**
  String contains2(Object subject, Object value);

  /// No description provided for @noMessageForMin.
  ///
  /// In en, this message translates to:
  /// **'{topicFilter}: no message for {value} min'**
  String noMessageForMin(Object topicFilter, Object value);

  /// No description provided for @genericMqtt.
  ///
  /// In en, this message translates to:
  /// **'Generic MQTT'**
  String get genericMqtt;

  /// No description provided for @anyBrokerOverTcpTlsOr.
  ///
  /// In en, this message translates to:
  /// **'Any broker over TCP, TLS or WebSockets'**
  String get anyBrokerOverTcpTlsOr;

  /// No description provided for @mutualTlsWithADeviceCertificate.
  ///
  /// In en, this message translates to:
  /// **'Mutual TLS with a device certificate'**
  String get mutualTlsWithADeviceCertificate;

  /// No description provided for @hostYourAccountEndpointEG.
  ///
  /// In en, this message translates to:
  /// **'Host: your account endpoint, e.g. abc123-ats.iot.eu-west-1.amazonaws.com (AWS IoT console → Settings).\nLoad the device certificate and private key downloaded when you created the thing. Amazon Root CA 1 is trusted by default.\nPort 8883 is standard; port 443 works through firewalls using ALPN \"x-amzn-mqtt-ca\" (already set).\nThe client ID must be allowed by the thing\'s IoT policy, usually the thing name. AWS does not accept subscriptions to \"#\".'**
  String get hostYourAccountEndpointEG;

  /// No description provided for @deviceIdSasTokenGeneratedFrom.
  ///
  /// In en, this message translates to:
  /// **'Device ID + SAS token generated from the device key'**
  String get deviceIdSasTokenGeneratedFrom;

  /// No description provided for @hostYourHubAzureDevicesNet.
  ///
  /// In en, this message translates to:
  /// **'Host: <your-hub>.azure-devices.net. Client ID: the device ID.\nPaste the device\'s primary key (IoT Hub → Devices → your device). A fresh SAS token is generated on every connect.\nPublish device-to-cloud messages to devices/<device-id>/messages/events/. Cloud-to-device messages, twin responses and direct methods arrive on the pre-filled subscriptions. IoT Hub does not allow \"#\".'**
  String get hostYourHubAzureDevicesNet;

  /// No description provided for @tlsWithUsernamePassword.
  ///
  /// In en, this message translates to:
  /// **'TLS with username & password'**
  String get tlsWithUsernamePassword;

  /// No description provided for @hostTheClusterUrlFromThe.
  ///
  /// In en, this message translates to:
  /// **'Host: the cluster URL from the HiveMQ Cloud console, e.g. abc123.s1.eu.hivemq.cloud. Create credentials under Access Management.'**
  String get hostTheClusterUrlFromThe;

  /// No description provided for @hostTheDeploymentAddressFromThe.
  ///
  /// In en, this message translates to:
  /// **'Host: the deployment address from the EMQX Cloud console. Add authentication credentials under Access Control. Serverless deployments only accept TLS (8883) or secure WebSockets (8084).'**
  String get hostTheDeploymentAddressFromThe;

  /// No description provided for @mosquittoAddOnOnYourLocal.
  ///
  /// In en, this message translates to:
  /// **'Mosquitto add-on on your local network'**
  String get mosquittoAddOnOnYourLocal;

  /// No description provided for @hostYourHomeAssistantAddressE.
  ///
  /// In en, this message translates to:
  /// **'Host: your Home Assistant address, e.g. homeassistant.local or its IP. Use a Home Assistant user (or the add-on\'s logins) as username and password.'**
  String get hostYourHomeAssistantAddressE;

  /// No description provided for @localMosquitto.
  ///
  /// In en, this message translates to:
  /// **'Local Mosquitto'**
  String get localMosquitto;

  /// No description provided for @plainTcpOnYourLan.
  ///
  /// In en, this message translates to:
  /// **'Plain TCP on your LAN'**
  String get plainTcpOnYourLan;

  /// No description provided for @mosquittoOnlyAllowsAnonymousClientsWhen.
  ///
  /// In en, this message translates to:
  /// **'Mosquitto 2 only allows anonymous clients when configured with \"allow_anonymous true\"; otherwise set a username and password.'**
  String get mosquittoOnlyAllowsAnonymousClientsWhen;

  /// No description provided for @secureWebsocket.
  ///
  /// In en, this message translates to:
  /// **'Secure WebSocket'**
  String get secureWebsocket;

  /// No description provided for @usernamePassword.
  ///
  /// In en, this message translates to:
  /// **'Username & password'**
  String get usernamePassword;

  /// No description provided for @azureIotHubSasToken.
  ///
  /// In en, this message translates to:
  /// **'Azure IoT Hub SAS token'**
  String get azureIotHubSasToken;

  /// No description provided for @sendRetainedOnSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Send retained on subscribe'**
  String get sendRetainedOnSubscribe;

  /// No description provided for @sendRetainedOnlyIfNewSubscription.
  ///
  /// In en, this message translates to:
  /// **'Send retained only if new subscription'**
  String get sendRetainedOnlyIfNewSubscription;

  /// No description provided for @neverSendRetained.
  ///
  /// In en, this message translates to:
  /// **'Never send retained'**
  String get neverSendRetained;

  /// No description provided for @simulatedOnThisDevice.
  ///
  /// In en, this message translates to:
  /// **'Simulated on this device'**
  String get simulatedOnThisDevice;

  /// No description provided for @connection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection;

  /// No description provided for @demoWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Demo workspace'**
  String get demoWorkspace;

  /// No description provided for @livingRoom.
  ///
  /// In en, this message translates to:
  /// **'Living room'**
  String get livingRoom;

  /// No description provided for @lamp.
  ///
  /// In en, this message translates to:
  /// **'Lamp'**
  String get lamp;

  /// No description provided for @pumpPressure.
  ///
  /// In en, this message translates to:
  /// **'Pump pressure'**
  String get pumpPressure;

  /// No description provided for @hivemqPublicBroker.
  ///
  /// In en, this message translates to:
  /// **'HiveMQ public broker'**
  String get hivemqPublicBroker;

  /// No description provided for @eclipseMosquittoTest.
  ///
  /// In en, this message translates to:
  /// **'Eclipse Mosquitto test'**
  String get eclipseMosquittoTest;

  /// No description provided for @emqxPublicBroker.
  ///
  /// In en, this message translates to:
  /// **'EMQX public broker'**
  String get emqxPublicBroker;

  /// No description provided for @binaryStruct.
  ///
  /// In en, this message translates to:
  /// **'Binary struct'**
  String get binaryStruct;

  /// No description provided for @fixedLayoutOfIntegersFloatsSensors.
  ///
  /// In en, this message translates to:
  /// **'Fixed layout of integers/floats (sensors, LoRaWAN)'**
  String get fixedLayoutOfIntegersFloatsSensors;

  /// No description provided for @delimitedText.
  ///
  /// In en, this message translates to:
  /// **'Delimited text'**
  String get delimitedText;

  /// No description provided for @eG2345OkSplit.
  ///
  /// In en, this message translates to:
  /// **'e.g. 23.5,45,OK split into named fields'**
  String get eG2345OkSplit;

  /// No description provided for @regularExpression.
  ///
  /// In en, this message translates to:
  /// **'Regular expression'**
  String get regularExpression;

  /// No description provided for @namedGroupsBecomeFields.
  ///
  /// In en, this message translates to:
  /// **'Named groups become fields'**
  String get namedGroupsBecomeFields;

  /// No description provided for @keyValue.
  ///
  /// In en, this message translates to:
  /// **'Key = value'**
  String get keyValue;

  /// No description provided for @eGTemp21Hum40.
  ///
  /// In en, this message translates to:
  /// **'e.g. temp=21.5;hum=40'**
  String get eGTemp21Hum40;

  /// No description provided for @rawPayloadBytes.
  ///
  /// In en, this message translates to:
  /// **'Raw payload bytes'**
  String get rawPayloadBytes;

  /// No description provided for @payloadIsHexText.
  ///
  /// In en, this message translates to:
  /// **'Payload is hex text'**
  String get payloadIsHexText;

  /// No description provided for @payloadIsBase64Text.
  ///
  /// In en, this message translates to:
  /// **'Payload is Base64 text'**
  String get payloadIsBase64Text;

  /// No description provided for @base64InAJsonField.
  ///
  /// In en, this message translates to:
  /// **'Base64 in a JSON field'**
  String get base64InAJsonField;

  /// No description provided for @hexInAJsonField.
  ///
  /// In en, this message translates to:
  /// **'Hex in a JSON field'**
  String get hexInAJsonField;

  /// No description provided for @onLabel.
  ///
  /// In en, this message translates to:
  /// **'{label} on {topicFilter}'**
  String onLabel(Object label, Object topicFilter);

  /// No description provided for @invalidHex.
  ///
  /// In en, this message translates to:
  /// **'Invalid hex'**
  String get invalidHex;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @latestValueWithTrend.
  ///
  /// In en, this message translates to:
  /// **'Latest value with trend'**
  String get latestValueWithTrend;

  /// No description provided for @gauge.
  ///
  /// In en, this message translates to:
  /// **'Gauge'**
  String get gauge;

  /// No description provided for @dialBetweenMinAndMax.
  ///
  /// In en, this message translates to:
  /// **'Dial between min and max'**
  String get dialBetweenMinAndMax;

  /// No description provided for @switchLabel.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchLabel;

  /// No description provided for @onOffStateWithASwitch.
  ///
  /// In en, this message translates to:
  /// **'On/off state with a switch'**
  String get onOffStateWithASwitch;

  /// No description provided for @button.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get button;

  /// No description provided for @publishesAFixedPayload.
  ///
  /// In en, this message translates to:
  /// **'Publishes a fixed payload'**
  String get publishesAFixedPayload;

  /// No description provided for @slider.
  ///
  /// In en, this message translates to:
  /// **'Slider'**
  String get slider;

  /// No description provided for @publishesANumber.
  ///
  /// In en, this message translates to:
  /// **'Publishes a number'**
  String get publishesANumber;

  /// No description provided for @textInput.
  ///
  /// In en, this message translates to:
  /// **'Text input'**
  String get textInput;

  /// No description provided for @typeAndSendAPayload.
  ///
  /// In en, this message translates to:
  /// **'Type and send a payload'**
  String get typeAndSendAPayload;

  /// No description provided for @chart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get chart;

  /// No description provided for @historyOfANumericValue.
  ///
  /// In en, this message translates to:
  /// **'History of a numeric value'**
  String get historyOfANumericValue;

  /// No description provided for @image2.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image2;

  /// No description provided for @latestPictureEGACamera.
  ///
  /// In en, this message translates to:
  /// **'Latest picture, e.g. a camera snapshot'**
  String get latestPictureEGACamera;

  /// No description provided for @any.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get any;

  /// No description provided for @number.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get number;

  /// No description provided for @object.
  ///
  /// In en, this message translates to:
  /// **'Object'**
  String get object;

  /// No description provided for @list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// No description provided for @sizeIsOver.
  ///
  /// In en, this message translates to:
  /// **'Size {size} is over {maxBytes}'**
  String sizeIsOver(Object size, Object maxBytes);

  /// No description provided for @notValidJson.
  ///
  /// In en, this message translates to:
  /// **'Not valid JSON'**
  String get notValidJson;

  /// No description provided for @missing.
  ///
  /// In en, this message translates to:
  /// **'{path}: missing'**
  String missing(Object path);

  /// No description provided for @expectedGot.
  ///
  /// In en, this message translates to:
  /// **'{path}: expected {toLowerCase}, got {toLowerCase2}'**
  String expectedGot(Object path, Object toLowerCase, Object toLowerCase2);

  /// No description provided for @isBelow.
  ///
  /// In en, this message translates to:
  /// **'{path}: {v} is below {min}'**
  String isBelow(Object path, Object v, Object min);

  /// No description provided for @isAbove.
  ///
  /// In en, this message translates to:
  /// **'{path}: {v} is above {max}'**
  String isAbove(Object path, Object v, Object max);

  /// No description provided for @isNotOneOf.
  ///
  /// In en, this message translates to:
  /// **'{path}: \"{v}\" is not one of {join}'**
  String isNotOneOf(Object path, Object v, Object join);

  /// No description provided for @newSequence.
  ///
  /// In en, this message translates to:
  /// **'New sequence'**
  String get newSequence;

  /// No description provided for @responseTopic.
  ///
  /// In en, this message translates to:
  /// **'response topic'**
  String get responseTopic;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @alertsFromYourMqttRules.
  ///
  /// In en, this message translates to:
  /// **'Alerts from your MQTT rules'**
  String get alertsFromYourMqttRules;

  /// No description provided for @unlockMqtteye.
  ///
  /// In en, this message translates to:
  /// **'Unlock MqttEye'**
  String get unlockMqtteye;

  /// No description provided for @setUpAFingerprintFaceUnlock.
  ///
  /// In en, this message translates to:
  /// **'Set up a fingerprint, face unlock or screen lock on this phone first.'**
  String get setUpAFingerprintFaceUnlock;

  /// No description provided for @turnOnAppLock.
  ///
  /// In en, this message translates to:
  /// **'Turn on app lock'**
  String get turnOnAppLock;

  /// No description provided for @notVerifiedAppLockStaysOff.
  ///
  /// In en, this message translates to:
  /// **'Not verified; app lock stays off.'**
  String get notVerifiedAppLockStaysOff;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard · {host}'**
  String dashboard(Object host);

  /// No description provided for @notAnMqtteyeBackup.
  ///
  /// In en, this message translates to:
  /// **'Not an MqttEye backup'**
  String get notAnMqtteyeBackup;

  /// No description provided for @backupFromANewerVersionOf.
  ///
  /// In en, this message translates to:
  /// **'Backup from a newer version of MqttEye'**
  String get backupFromANewerVersionOf;

  /// No description provided for @wrongPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Wrong passphrase'**
  String get wrongPassphrase;

  /// No description provided for @theEncryptedPartOfTheBackup.
  ///
  /// In en, this message translates to:
  /// **'The encrypted part of the backup is damaged'**
  String get theEncryptedPartOfTheBackup;

  /// No description provided for @productionConnectionConfirmFirstNothingWas.
  ///
  /// In en, this message translates to:
  /// **'Production connection: confirm first. Nothing was sent.'**
  String get productionConnectionConfirmFirstNothingWas;

  /// No description provided for @reconnectingConnectingToAsMqtt.
  ///
  /// In en, this message translates to:
  /// **'{isReconnect, select, yes{Reconnecting} other{Connecting}} to {uri} as \"{clientId}\" (MQTT {label})'**
  String reconnectingConnectingToAsMqtt(
    Object uri,
    Object clientId,
    Object label,
    String isReconnect,
  );

  /// No description provided for @skippedAPacketThatIsNot.
  ///
  /// In en, this message translates to:
  /// **'Skipped a packet that is not valid: {error}'**
  String skippedAPacketThatIsNot(Object error);

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @repeatingStoppedAfterMessageMessagesThe.
  ///
  /// In en, this message translates to:
  /// **'Repeating {topic} stopped after {sent, plural, =1{1 message} other{{sent} messages}}: the connection was lost. It does not start again by itself.'**
  String repeatingStoppedAfterMessageMessagesThe(Object topic, num sent);

  /// No description provided for @reconnectingInS.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting in {delay}s'**
  String reconnectingInS(Object delay);

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @checkFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed: {displayName}'**
  String checkFailed(Object displayName);

  /// No description provided for @autoResponderPausedMoreThanReplies.
  ///
  /// In en, this message translates to:
  /// **'Auto-responder \"{displayName}\" paused: more than {responderBurstLimit} replies a second (a reply loop?)'**
  String autoResponderPausedMoreThanReplies(
    Object displayName,
    Object responderBurstLimit,
  );

  /// No description provided for @autoResponderNoValidReplyTopic.
  ///
  /// In en, this message translates to:
  /// **'Auto-responder \"{displayName}\": no valid reply topic for {topic}'**
  String autoResponderNoValidReplyTopic(Object displayName, Object topic);

  /// No description provided for @autoResponderReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Auto-responder reply failed: {e}'**
  String autoResponderReplyFailed(Object e);

  /// No description provided for @aResponseTopicIsRequired.
  ///
  /// In en, this message translates to:
  /// **'A response topic is required'**
  String get aResponseTopicIsRequired;

  /// No description provided for @theResponseTopicMustNotContain.
  ///
  /// In en, this message translates to:
  /// **'The response topic must not contain wildcards'**
  String get theResponseTopicMustNotContain;

  /// No description provided for @theBrokerRefusedASubscriptionTo.
  ///
  /// In en, this message translates to:
  /// **'The broker refused a subscription to {responseTopic}'**
  String theBrokerRefusedASubscriptionTo(Object responseTopic);

  /// No description provided for @recordingStoppedTheDeviceCouldNot.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped: the device could not store more ({writeError}). {messages, plural, =1{1 message is} other{{messages} messages are}} saved.'**
  String recordingStoppedTheDeviceCouldNot(Object writeError, num messages);

  /// No description provided for @writeError.
  ///
  /// In en, this message translates to:
  /// **'write error'**
  String get writeError;

  /// No description provided for @recordingTo.
  ///
  /// In en, this message translates to:
  /// **'Recording to {name}'**
  String recordingTo(Object name);

  /// No description provided for @recordingStoppedMessageMessagesIn.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped: {messages, plural, =1{1 message} other{{messages} messages}} in {name}'**
  String recordingStoppedMessageMessagesIn(num messages, Object name);

  /// No description provided for @recordingStoppedAtItsSizeLimit.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped at its size limit. {messages, plural, =1{1 message is} other{{messages} messages are}} saved.'**
  String recordingStoppedAtItsSizeLimit(num messages);

  /// No description provided for @loadedMessageMessagesFrom.
  ///
  /// In en, this message translates to:
  /// **'Loaded {n, plural, =1{1 message} other{{n} messages}} from {last}'**
  String loadedMessageMessagesFrom(num n, Object last);

  /// No description provided for @alert.
  ///
  /// In en, this message translates to:
  /// **'Alert: {displayName} ({value})'**
  String alert(Object displayName, Object value);

  /// No description provided for @nothingReceivedSinceConnecting.
  ///
  /// In en, this message translates to:
  /// **'nothing received since connecting'**
  String get nothingReceivedSinceConnecting;

  /// No description provided for @silentSince.
  ///
  /// In en, this message translates to:
  /// **'silent since {last}'**
  String silentSince(Object last);

  /// No description provided for @notConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get notConnected;

  /// No description provided for @brokerRefusedTheMessageTo.
  ///
  /// In en, this message translates to:
  /// **'Broker refused the message to {topic}: {reason}'**
  String brokerRefusedTheMessageTo(Object topic, Object reason);

  /// No description provided for @repeatingStoppedTheBrokerRefusedThe.
  ///
  /// In en, this message translates to:
  /// **'Repeating {topic} stopped: the broker refused the message.'**
  String repeatingStoppedTheBrokerRefusedThe(Object topic);

  /// No description provided for @publishedMessagePublishedMessagesHadNo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 published message} other{{count} published messages}} had no answer from the broker when the connection ended'**
  String publishedMessagePublishedMessagesHadNo(num count);

  /// No description provided for @repeatingStopped.
  ///
  /// In en, this message translates to:
  /// **'Repeating {topic} stopped: {e}'**
  String repeatingStopped(Object topic, Object e);

  /// No description provided for @repeatingEveryMs.
  ///
  /// In en, this message translates to:
  /// **'Repeating {topic} every {every} ms'**
  String repeatingEveryMs(Object topic, Object every);

  /// No description provided for @repeatingStoppedAfterMessageMessages.
  ///
  /// In en, this message translates to:
  /// **'Repeating stopped after {sent, plural, =1{1 message} other{{sent} messages}}'**
  String repeatingStoppedAfterMessageMessages(num sent);

  /// No description provided for @repeatingSent.
  ///
  /// In en, this message translates to:
  /// **'Repeating {topic} · {sent} sent'**
  String repeatingSent(Object topic, Object sent);

  /// No description provided for @sequence.
  ///
  /// In en, this message translates to:
  /// **'Sequence \"{name}\"'**
  String sequence(Object name);

  /// No description provided for @autoRespondersOnSent.
  ///
  /// In en, this message translates to:
  /// **'Auto-responders on · {b} sent'**
  String autoRespondersOnSent(Object b);

  /// No description provided for @clearedRetainedMessageOn.
  ///
  /// In en, this message translates to:
  /// **'Cleared retained message on {topic}'**
  String clearedRetainedMessageOn(Object topic);

  /// No description provided for @restoredTopicValueTopicValuesFrom.
  ///
  /// In en, this message translates to:
  /// **'Restored {n, plural, =1{1 topic value} other{{n} topic values}} from the last session'**
  String restoredTopicValueTopicValuesFrom(num n);

  /// No description provided for @subscribingToQos.
  ///
  /// In en, this message translates to:
  /// **'Subscribing to {filter} (QoS {qos})'**
  String subscribingToQos(Object filter, Object qos);

  /// No description provided for @subscribeToFailed.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to {filter} failed: {e}'**
  String subscribeToFailed(Object filter, Object e);

  /// No description provided for @subscribedTo.
  ///
  /// In en, this message translates to:
  /// **'Subscribed to {filter}'**
  String subscribedTo(Object filter);

  /// No description provided for @brokerRejectedSubscription.
  ///
  /// In en, this message translates to:
  /// **'Broker rejected subscription {filter}'**
  String brokerRejectedSubscription(Object filter);

  /// No description provided for @unsubscribedFrom.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribed from {filter}'**
  String unsubscribedFrom(Object filter);

  /// No description provided for @unsubscribeFromFailed.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe from {filter} failed: {e}'**
  String unsubscribeFromFailed(Object filter, Object e);

  /// No description provided for @sequenceStarted.
  ///
  /// In en, this message translates to:
  /// **'Sequence \"{name}\" started'**
  String sequenceStarted(Object name);

  /// No description provided for @sequenceStopped.
  ///
  /// In en, this message translates to:
  /// **'Sequence \"{name}\" stopped'**
  String sequenceStopped(Object name);

  /// No description provided for @sequenceFinished.
  ///
  /// In en, this message translates to:
  /// **'Sequence \"{name}\" finished'**
  String sequenceFinished(Object name);

  /// No description provided for @sequenceStopped2.
  ///
  /// In en, this message translates to:
  /// **'Sequence \"{name}\" stopped: {sequenceError}'**
  String sequenceStopped2(Object name, Object sequenceError);

  /// No description provided for @dashboard2.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard2;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @thisTileHasNoCommandTopic.
  ///
  /// In en, this message translates to:
  /// **'This tile has no command topic'**
  String get thisTileHasNoCommandTopic;

  /// No description provided for @dnsLookup.
  ///
  /// In en, this message translates to:
  /// **'DNS lookup'**
  String get dnsLookup;

  /// No description provided for @tcpConnection.
  ///
  /// In en, this message translates to:
  /// **'TCP connection'**
  String get tcpConnection;

  /// No description provided for @tlsHandshake.
  ///
  /// In en, this message translates to:
  /// **'TLS handshake'**
  String get tlsHandshake;

  /// No description provided for @websocketUpgrade.
  ///
  /// In en, this message translates to:
  /// **'WebSocket upgrade'**
  String get websocketUpgrade;

  /// No description provided for @mqttConnect.
  ///
  /// In en, this message translates to:
  /// **'MQTT connect'**
  String get mqttConnect;

  /// No description provided for @publishSubscribeRoundTrip.
  ///
  /// In en, this message translates to:
  /// **'Publish / subscribe round trip'**
  String get publishSubscribeRoundTrip;

  /// No description provided for @notUsedPlain.
  ///
  /// In en, this message translates to:
  /// **'Not used (plain {label})'**
  String notUsedPlain(Object label);

  /// No description provided for @notUsed.
  ///
  /// In en, this message translates to:
  /// **'Not used ({label})'**
  String notUsed(Object label);

  /// No description provided for @notRunTheConnectionIsMarked.
  ///
  /// In en, this message translates to:
  /// **'Not run: the connection is marked {readOnly, select, readOnly{read-only} other{production}}, and this step publishes a test message'**
  String notRunTheConnectionIsMarked(String readOnly);

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @noHostConfigured.
  ///
  /// In en, this message translates to:
  /// **'No host configured'**
  String get noHostConfigured;

  /// No description provided for @isAnIpAddressNoLookup.
  ///
  /// In en, this message translates to:
  /// **'{host} is an IP address, no lookup needed'**
  String isAnIpAddressNoLookup(Object host);

  /// No description provided for @connectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {address}:{port}'**
  String connectedTo(Object address, Object port);

  /// No description provided for @handshakeFailed.
  ///
  /// In en, this message translates to:
  /// **'Handshake failed: {e}'**
  String handshakeFailed(Object e);

  /// No description provided for @theCertificateIsNotTrustedBut.
  ///
  /// In en, this message translates to:
  /// **'The certificate is not trusted, but \"Accept any certificate\" is on. Load the CA certificate instead for a secure connection.'**
  String get theCertificateIsNotTrustedBut;

  /// No description provided for @theServerCertificateExpiresInDay.
  ///
  /// In en, this message translates to:
  /// **'The server certificate expires in {days, plural, =1{1 day} other{{days} days}}.'**
  String theServerCertificateExpiresInDay(num days);

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject: {subject}'**
  String subject(Object subject);

  /// No description provided for @issuer.
  ///
  /// In en, this message translates to:
  /// **'Issuer: {issuer}'**
  String issuer(Object issuer);

  /// No description provided for @certificateValidity.
  ///
  /// In en, this message translates to:
  /// **'Valid {startValidity} → {endValidity}{expired, select, yes{ (EXPIRED)} other{{days, plural, =1{ (1 day left)} other{ ({days} days left)}}}}'**
  String certificateValidity(
    Object startValidity,
    Object endValidity,
    num days,
    String expired,
  );

  /// No description provided for @upgradedProtocol.
  ///
  /// In en, this message translates to:
  /// **'Upgraded {url} (protocol: {protocol})'**
  String upgradedProtocol(Object url, Object protocol);

  /// No description provided for @theServerDidNotAcceptA.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept a WebSocket upgrade at {path}. Check the WebSocket path (often /mqtt or /) and that this port serves WebSockets rather than plain MQTT.'**
  String theServerDidNotAcceptA(Object path);

  /// No description provided for @connackAcceptedMqtt.
  ///
  /// In en, this message translates to:
  /// **'CONNACK accepted (MQTT {label})'**
  String connackAcceptedMqtt(Object label);

  /// No description provided for @subscriptionToWasNotAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'Subscription to {topic} was not acknowledged'**
  String subscriptionToWasNotAcknowledged(Object topic);

  /// No description provided for @theBrokerMayRestrictTopicsWith.
  ///
  /// In en, this message translates to:
  /// **'The broker may restrict topics with ACLs (common on AWS IoT, Azure IoT Hub and managed brokers). Connecting works; check which topics your credentials may use.'**
  String get theBrokerMayRestrictTopicsWith;

  /// No description provided for @echoReceivedInMs.
  ///
  /// In en, this message translates to:
  /// **'Echo received in {elapsedMilliseconds} ms'**
  String echoReceivedInMs(Object elapsedMilliseconds);

  /// No description provided for @publishedButNoEchoWithinS.
  ///
  /// In en, this message translates to:
  /// **'Published but no echo within 5 s'**
  String get publishedButNoEchoWithinS;

  /// No description provided for @publishingMayBeDeniedByThe.
  ///
  /// In en, this message translates to:
  /// **'Publishing may be denied by the broker\'s ACL for {topic}.'**
  String publishingMayBeDeniedByThe(Object topic);

  /// No description provided for @mqtteyeConnectionCheck.
  ///
  /// In en, this message translates to:
  /// **'MqttEye connection check · {dateTime}'**
  String mqtteyeConnectionCheck(Object dateTime);

  /// No description provided for @enterTheBrokerHostNameOr.
  ///
  /// In en, this message translates to:
  /// **'Enter the broker host name or IP address.'**
  String get enterTheBrokerHostNameOr;

  /// No description provided for @theHostNameCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The host name could not be resolved. Check the spelling, your network connection, and whether the broker is only reachable on a local network or VPN.'**
  String get theHostNameCouldNotBe;

  /// No description provided for @theHostIsReachableButNothing.
  ///
  /// In en, this message translates to:
  /// **'The host is reachable but nothing accepts connections on port {port}. Check the port (1883 TCP, 8883 TLS, 8080/8083 WS, 8084/443 WSS are common) and that the broker is running.'**
  String theHostIsReachableButNothing(Object port);

  /// No description provided for @noResponseCheckInTheIos.
  ///
  /// In en, this message translates to:
  /// **'No response. Check in the iOS settings that MqttEye may use the local network (Privacy & Security, Local Network), and that the phone is on the same Wi-Fi as the broker.'**
  String get noResponseCheckInTheIos;

  /// No description provided for @noResponseAFirewallVpnOr.
  ///
  /// In en, this message translates to:
  /// **'No response. A firewall, VPN or mobile network may block port {port}, or the host is down. Try another network, or port 443 with secure WebSockets.'**
  String noResponseAFirewallVpnOr(Object port);

  /// No description provided for @theCertificateWasIssuedForA.
  ///
  /// In en, this message translates to:
  /// **'The certificate was issued for a different host name. Connect using the name in the certificate (see Subject), not an IP address.'**
  String get theCertificateWasIssuedForA;

  /// No description provided for @theServerCertificateHasExpiredRenew.
  ///
  /// In en, this message translates to:
  /// **'The server certificate has expired. Renew it on the broker.'**
  String get theServerCertificateHasExpiredRenew;

  /// No description provided for @theServerCertificateIsNotTrusted.
  ///
  /// In en, this message translates to:
  /// **'The server certificate is not trusted. Load the CA certificate that signed it (Certificates, in the connection settings), or enable \"Accept any certificate\" for testing.'**
  String get theServerCertificateIsNotTrusted;

  /// No description provided for @theServerIsNotSpeakingTls.
  ///
  /// In en, this message translates to:
  /// **'The server is not speaking TLS on this port. Use plain TCP (usually port 1883) or the broker\'s TLS port (usually 8883).'**
  String get theServerIsNotSpeakingTls;

  /// No description provided for @theTlsHandshakeWasRejectedIf.
  ///
  /// In en, this message translates to:
  /// **'The TLS handshake was rejected. If the broker requires a client certificate (mutual TLS), load it with its private key.'**
  String get theTlsHandshakeWasRejectedIf;

  /// No description provided for @theBrokerRejectedTheCredentialsCheck.
  ///
  /// In en, this message translates to:
  /// **'The broker rejected the credentials. Check username/password (or the SAS key / client certificate for cloud brokers).'**
  String get theBrokerRejectedTheCredentialsCheck;

  /// No description provided for @theBrokerRejectedTheClientId.
  ///
  /// In en, this message translates to:
  /// **'The broker rejected the client ID. Some brokers require a specific ID (e.g. the device/thing name) or limit its length.'**
  String get theBrokerRejectedTheClientId;

  /// No description provided for @theBrokerDoesNotSupportMqtt.
  ///
  /// In en, this message translates to:
  /// **'The broker does not support MQTT {label}. Try the other MQTT version in the connection settings.'**
  String theBrokerDoesNotSupportMqtt(Object label);

  /// No description provided for @theBrokerClosedTheConnectionCommon.
  ///
  /// In en, this message translates to:
  /// **'The broker closed the connection. Common causes: a required client certificate is missing, the client ID is already in use, or the broker rejects the protocol version.'**
  String get theBrokerClosedTheConnectionCommon;

  /// No description provided for @seeTheErrorDetailsAbove.
  ///
  /// In en, this message translates to:
  /// **'See the error details above.'**
  String get seeTheErrorDetailsAbove;

  /// No description provided for @backgroundConnection.
  ///
  /// In en, this message translates to:
  /// **'Background connection'**
  String get backgroundConnection;

  /// No description provided for @shownWhileMqtteyeKeepsBrokerConnections.
  ///
  /// In en, this message translates to:
  /// **'Shown while MqttEye keeps broker connections open in the background.'**
  String get shownWhileMqtteyeKeepsBrokerConnections;

  /// No description provided for @connectedTo2.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String connectedTo2(Object name);

  /// No description provided for @connectedToBrokers.
  ///
  /// In en, this message translates to:
  /// **'Connected to {count} brokers'**
  String connectedToBrokers(Object count);

  /// No description provided for @mqtteyeIsWatching.
  ///
  /// In en, this message translates to:
  /// **'MqttEye is watching'**
  String get mqtteyeIsWatching;

  /// No description provided for @thisConnectionIsReadOnlyNothing.
  ///
  /// In en, this message translates to:
  /// **'This connection is read-only. Nothing was sent.'**
  String get thisConnectionIsReadOnlyNothing;

  /// No description provided for @invalidTlsCertificateOrKey.
  ///
  /// In en, this message translates to:
  /// **'Invalid TLS certificate or key: {e}'**
  String invalidTlsCertificateOrKey(Object e);

  /// No description provided for @connectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get connectionLost;

  /// No description provided for @connectionTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out'**
  String get connectionTimedOut;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Network error: {e}'**
  String networkError(Object e);

  /// No description provided for @theCertificateOfTheBrokerIs.
  ///
  /// In en, this message translates to:
  /// **'The certificate of the broker is not trusted by this device. Diagnose shows the certificate and what to do.'**
  String get theCertificateOfTheBrokerIs;

  /// No description provided for @thisPortDoesNotUseTls.
  ///
  /// In en, this message translates to:
  /// **'This port does not use TLS. Check the port and the transport.'**
  String get thisPortDoesNotUseTls;

  /// No description provided for @theSecureConnectionCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The secure connection could not be set up (TLS handshake failed). Diagnose shows the details.'**
  String get theSecureConnectionCouldNotBe;

  /// No description provided for @tlsError.
  ///
  /// In en, this message translates to:
  /// **'TLS error: {e}'**
  String tlsError(Object e);

  /// No description provided for @websocketError.
  ///
  /// In en, this message translates to:
  /// **'WebSocket error: {e}'**
  String websocketError(Object e);

  /// No description provided for @moreArrivesThanThisDeviceCan.
  ///
  /// In en, this message translates to:
  /// **'More arrives than this device can process. Subscribe to fewer topics.'**
  String get moreArrivesThanThisDeviceCan;

  /// No description provided for @connectionRefused.
  ///
  /// In en, this message translates to:
  /// **'Connection refused'**
  String get connectionRefused;

  /// No description provided for @brokerRefusedConnectionUnacceptableProtocolVersion.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: unacceptable protocol version'**
  String get brokerRefusedConnectionUnacceptableProtocolVersion;

  /// No description provided for @brokerRefusedConnectionClientIdentifierRejected.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: client identifier rejected'**
  String get brokerRefusedConnectionClientIdentifierRejected;

  /// No description provided for @brokerRefusedConnectionServerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: server unavailable'**
  String get brokerRefusedConnectionServerUnavailable;

  /// No description provided for @brokerRefusedConnectionBadUsernameOr.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: bad username or password'**
  String get brokerRefusedConnectionBadUsernameOr;

  /// No description provided for @brokerRefusedConnectionNotAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: not authorized'**
  String get brokerRefusedConnectionNotAuthorized;

  /// No description provided for @brokerRefusedConnection.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection ({name})'**
  String brokerRefusedConnection(Object name);

  /// No description provided for @anotherClientConnectedWithTheSame.
  ///
  /// In en, this message translates to:
  /// **'Another client connected with the same client ID'**
  String get anotherClientConnectedWithTheSame;

  /// No description provided for @brokerDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Broker disconnected: {name}'**
  String brokerDisconnected(Object name);

  /// No description provided for @brokerRefusedConnection2.
  ///
  /// In en, this message translates to:
  /// **'Broker refused connection: {reason}'**
  String brokerRefusedConnection2(Object reason);

  /// No description provided for @savedMessages.
  ///
  /// In en, this message translates to:
  /// **'saved messages'**
  String get savedMessages;

  /// No description provided for @unrecognizedProfileFormat.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized profile format'**
  String get unrecognizedProfileFormat;

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get imported;

  /// No description provided for @notAnMqtteyeRecording.
  ///
  /// In en, this message translates to:
  /// **'Not an MqttEye recording'**
  String get notAnMqtteyeRecording;

  /// No description provided for @emptyRecording.
  ///
  /// In en, this message translates to:
  /// **'Empty recording'**
  String get emptyRecording;

  /// No description provided for @replayingARecording.
  ///
  /// In en, this message translates to:
  /// **'Replaying a recording'**
  String get replayingARecording;

  /// No description provided for @targetDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Target disconnected'**
  String get targetDisconnected;

  /// No description provided for @replayStoppedAfterOfMessages.
  ///
  /// In en, this message translates to:
  /// **'Replay stopped after {sent} of {total} messages: {error}'**
  String replayStoppedAfterOfMessages(Object sent, Object total, Object error);

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Rules ({count})'**
  String rules(Object count);

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History ({count})'**
  String history(Object count);

  /// No description provided for @newRule.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get newRule;

  /// No description provided for @noAlertRules.
  ///
  /// In en, this message translates to:
  /// **'No alert rules'**
  String get noAlertRules;

  /// No description provided for @getNotifiedWhenAValueCrosses.
  ///
  /// In en, this message translates to:
  /// **'Get notified when a value crosses a threshold, a sensor stops reporting, or any message arrives on a topic.'**
  String get getNotifiedWhenAValueCrosses;

  /// No description provided for @alert2.
  ///
  /// In en, this message translates to:
  /// **'Alert {displayName}'**
  String alert2(Object displayName);

  /// No description provided for @oncePerSilence.
  ///
  /// In en, this message translates to:
  /// **'once per silence'**
  String get oncePerSilence;

  /// No description provided for @atMostEvery.
  ///
  /// In en, this message translates to:
  /// **'at most every {cooldownSeconds}'**
  String atMostEvery(Object cooldownSeconds);

  /// No description provided for @inAppOnly.
  ///
  /// In en, this message translates to:
  /// **' · in-app only'**
  String get inAppOnly;

  /// No description provided for @nothingHasFiredYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing has fired yet'**
  String get nothingHasFiredYet;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// No description provided for @newAlertRule.
  ///
  /// In en, this message translates to:
  /// **'New alert rule'**
  String get newAlertRule;

  /// No description provided for @editAlertRule.
  ///
  /// In en, this message translates to:
  /// **'Edit alert rule'**
  String get editAlertRule;

  /// No description provided for @topicOrFilter.
  ///
  /// In en, this message translates to:
  /// **'Topic or filter'**
  String get topicOrFilter;

  /// No description provided for @jsonFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'JSON field (optional)'**
  String get jsonFieldOptional;

  /// No description provided for @eGTemperatureOrStatusOnline.
  ///
  /// In en, this message translates to:
  /// **'e.g. temperature or status.online'**
  String get eGTemperatureOrStatusOnline;

  /// No description provided for @whenLabel.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get whenLabel;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// No description provided for @requiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredLabel;

  /// No description provided for @above.
  ///
  /// In en, this message translates to:
  /// **'Above 0'**
  String get above;

  /// No description provided for @nameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get nameOptional;

  /// No description provided for @freezerTooWarm.
  ///
  /// In en, this message translates to:
  /// **'Freezer too warm'**
  String get freezerTooWarm;

  /// No description provided for @reportsEachSilenceOnceOnlyTime.
  ///
  /// In en, this message translates to:
  /// **'Reports each silence once. Only time while this app is connected counts. With wildcards, topics seen since connecting are watched.'**
  String get reportsEachSilenceOnceOnlyTime;

  /// No description provided for @cooldownSeconds.
  ///
  /// In en, this message translates to:
  /// **'Cooldown (seconds)'**
  String get cooldownSeconds;

  /// No description provided for @minimumTimeBetweenAlertsForThe.
  ///
  /// In en, this message translates to:
  /// **'Minimum time between alerts for the same topic'**
  String get minimumTimeBetweenAlertsForThe;

  /// No description provided for @wholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Whole number'**
  String get wholeNumber;

  /// No description provided for @systemNotification.
  ///
  /// In en, this message translates to:
  /// **'System notification'**
  String get systemNotification;

  /// No description provided for @whenTheAppIsInThe.
  ///
  /// In en, this message translates to:
  /// **'When the app is in the background'**
  String get whenTheAppIsInThe;

  /// No description provided for @ignoreRetainedMessages.
  ///
  /// In en, this message translates to:
  /// **'Ignore retained messages'**
  String get ignoreRetainedMessages;

  /// No description provided for @skipOldStateReplayedWhenSubscribing.
  ///
  /// In en, this message translates to:
  /// **'Skip old state replayed when subscribing'**
  String get skipOldStateReplayedWhenSubscribing;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @passphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get passphrase;

  /// No description provided for @repeatPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Repeat passphrase'**
  String get repeatPassphrase;

  /// No description provided for @withoutPasswords.
  ///
  /// In en, this message translates to:
  /// **'Without passwords'**
  String get withoutPasswords;

  /// No description provided for @skipPasswords.
  ///
  /// In en, this message translates to:
  /// **'Skip passwords'**
  String get skipPasswords;

  /// No description provided for @enterAPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Enter a passphrase'**
  String get enterAPassphrase;

  /// No description provided for @thePassphrasesDiffer.
  ///
  /// In en, this message translates to:
  /// **'The passphrases differ'**
  String get thePassphrasesDiffer;

  /// No description provided for @backUpEverything.
  ///
  /// In en, this message translates to:
  /// **'Back up everything'**
  String get backUpEverything;

  /// No description provided for @passwordsAndKeysAreIncludedOnly.
  ///
  /// In en, this message translates to:
  /// **'Passwords and keys are included only encrypted with a passphrase. You need it to restore them; it can\'t be recovered.'**
  String get passwordsAndKeysAreIncludedOnly;

  /// No description provided for @creatingBackup.
  ///
  /// In en, this message translates to:
  /// **'Creating backup…'**
  String get creatingBackup;

  /// No description provided for @mqtteyeBackup.
  ///
  /// In en, this message translates to:
  /// **'MqttEye backup'**
  String get mqtteyeBackup;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {e}'**
  String backupFailed(Object e);

  /// No description provided for @backupPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase'**
  String get backupPassphrase;

  /// No description provided for @enterThePassphraseUsedForThis.
  ///
  /// In en, this message translates to:
  /// **'Enter the passphrase used for this backup to restore passwords and keys.'**
  String get enterThePassphraseUsedForThis;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get restoreBackup;

  /// No description provided for @connectionConnectionsFrom.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 connection} other{{count} connections}}{toLocal, select, none{} other{ from {toLocal}}}.'**
  String connectionConnectionsFrom(num count, String toLocal);

  /// No description provided for @withTheSameIdWillBe.
  ///
  /// In en, this message translates to:
  /// **'{replaced} with the same ID will be replaced.'**
  String withTheSameIdWillBe(Object replaced);

  /// No description provided for @passwordsAndKeysAreNotRestored.
  ///
  /// In en, this message translates to:
  /// **'Passwords and keys are not restored.'**
  String get passwordsAndKeysAreNotRestored;

  /// No description provided for @appSettingsAreRestoredToo.
  ///
  /// In en, this message translates to:
  /// **'App settings are restored too.'**
  String get appSettingsAreRestoredToo;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoredConnectionConnections.
  ///
  /// In en, this message translates to:
  /// **'Restored {count, plural, =1{1 connection} other{{count} connections}}'**
  String restoredConnectionConnections(num count);

  /// No description provided for @snapshot.
  ///
  /// In en, this message translates to:
  /// **'Snapshot {dateTime}'**
  String snapshot(Object dateTime);

  /// No description provided for @takeSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Take snapshot'**
  String get takeSnapshot;

  /// No description provided for @aFilterSuchAsOrDevices.
  ///
  /// In en, this message translates to:
  /// **'A filter such as # or devices/#'**
  String get aFilterSuchAsOrDevices;

  /// No description provided for @retainedTopicsOnly.
  ///
  /// In en, this message translates to:
  /// **'Retained topics only'**
  String get retainedTopicsOnly;

  /// No description provided for @theBrokersStoredState.
  ///
  /// In en, this message translates to:
  /// **'The broker\'s stored state'**
  String get theBrokersStoredState;

  /// No description provided for @snapshot2.
  ///
  /// In en, this message translates to:
  /// **'Snapshot'**
  String get snapshot2;

  /// No description provided for @savedTopicValueTopicValues.
  ///
  /// In en, this message translates to:
  /// **'Saved {count, plural, =1{1 topic value} other{{count} topic values}}'**
  String savedTopicValueTopicValues(num count);

  /// No description provided for @noSnapshotsYet.
  ///
  /// In en, this message translates to:
  /// **'No snapshots yet'**
  String get noSnapshotsYet;

  /// No description provided for @saveTheValueOfEveryTopic.
  ///
  /// In en, this message translates to:
  /// **'Save the value of every topic now, then come back after a firmware update, config change or restart to see exactly what changed, appeared or disappeared.'**
  String get saveTheValueOfEveryTopic;

  /// No description provided for @topicTopics.
  ///
  /// In en, this message translates to:
  /// **'{created} · {count, plural, =1{1 topic} other{{count} topics}} · {filter}'**
  String topicTopics(Object created, num count, Object filter);

  /// No description provided for @delete2.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String delete2(Object name);

  /// No description provided for @since.
  ///
  /// In en, this message translates to:
  /// **'Since {name}'**
  String since(Object name);

  /// No description provided for @changed2.
  ///
  /// In en, this message translates to:
  /// **'{count} changed'**
  String changed2(Object count);

  /// No description provided for @newLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String newLabel(Object count);

  /// No description provided for @gone.
  ///
  /// In en, this message translates to:
  /// **'{count} gone'**
  String gone(Object count);

  /// No description provided for @unchanged.
  ///
  /// In en, this message translates to:
  /// **'{unchanged} unchanged'**
  String unchanged(Object unchanged);

  /// No description provided for @comparedWithTheLatestValueOf.
  ///
  /// In en, this message translates to:
  /// **'Compared with the latest value of each topic in the app. Topics that haven\'t been received (or restored) since count as gone.'**
  String get comparedWithTheLatestValueOf;

  /// No description provided for @nothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed'**
  String get nothingChanged;

  /// No description provided for @changed3.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get changed3;

  /// No description provided for @newLabel2.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newLabel2;

  /// No description provided for @gone2.
  ///
  /// In en, this message translates to:
  /// **'Gone'**
  String get gone2;

  /// No description provided for @clearResults.
  ///
  /// In en, this message translates to:
  /// **'Clear results'**
  String get clearResults;

  /// No description provided for @newCheck.
  ///
  /// In en, this message translates to:
  /// **'New check'**
  String get newCheck;

  /// No description provided for @noPayloadChecks.
  ///
  /// In en, this message translates to:
  /// **'No payload checks'**
  String get noPayloadChecks;

  /// No description provided for @describeWhatPayloadsOnATopic.
  ///
  /// In en, this message translates to:
  /// **'Describe what payloads on a topic should look like (valid JSON, required fields, types, ranges, allowed values, maximum size) and every message is checked as it arrives. Catches devices sending broken or out-of-range data. \"Learn from data\" fills the fields in for you.'**
  String get describeWhatPayloadsOnATopic;

  /// No description provided for @fieldFields.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 field} other{{count} fields}}'**
  String fieldFields(num count);

  /// No description provided for @checkedFailed.
  ///
  /// In en, this message translates to:
  /// **'{n} checked, {bad} failed'**
  String checkedFailed(Object n, Object bad);

  /// No description provided for @noMessageYet.
  ///
  /// In en, this message translates to:
  /// **'no message yet'**
  String get noMessageYet;

  /// No description provided for @recentProblems.
  ///
  /// In en, this message translates to:
  /// **'Recent problems'**
  String get recentProblems;

  /// No description provided for @enterAValidTopicFilterFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid topic filter first'**
  String get enterAValidTopicFilterFirst;

  /// No description provided for @noJsonPayloadsOnMatchingTopics.
  ///
  /// In en, this message translates to:
  /// **'No JSON payloads on matching topics yet'**
  String get noJsonPayloadsOnMatchingTopics;

  /// No description provided for @foundFieldFieldsInMessageMessages.
  ///
  /// In en, this message translates to:
  /// **'Found {count, plural, =1{1 field} other{{count} fields}} in {count2, plural, =1{1 message} other{{count2} messages}}'**
  String foundFieldFieldsInMessageMessages(num count, num count2);

  /// No description provided for @editCheck.
  ///
  /// In en, this message translates to:
  /// **'Edit check'**
  String get editCheck;

  /// No description provided for @eGThermostatTelemetry.
  ///
  /// In en, this message translates to:
  /// **'e.g. Thermostat telemetry'**
  String get eGThermostatTelemetry;

  /// No description provided for @topicFilter.
  ///
  /// In en, this message translates to:
  /// **'Topic filter'**
  String get topicFilter;

  /// No description provided for @onLabel2.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel2;

  /// No description provided for @mustBeValidJson.
  ///
  /// In en, this message translates to:
  /// **'Must be valid JSON'**
  String get mustBeValidJson;

  /// No description provided for @maximumSizeKbOptional.
  ///
  /// In en, this message translates to:
  /// **'Maximum size (KB, optional)'**
  String get maximumSizeKbOptional;

  /// No description provided for @alertMeAboutProblems.
  ///
  /// In en, this message translates to:
  /// **'Alert me about problems'**
  String get alertMeAboutProblems;

  /// No description provided for @systemNotificationAtMostOnceA.
  ///
  /// In en, this message translates to:
  /// **'System notification, at most once a minute per topic'**
  String get systemNotificationAtMostOnceA;

  /// No description provided for @fields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get fields;

  /// No description provided for @learnFromData.
  ///
  /// In en, this message translates to:
  /// **'Learn from data'**
  String get learnFromData;

  /// No description provided for @noFieldRulesOnlyJsonValidity.
  ///
  /// In en, this message translates to:
  /// **'No field rules: only JSON validity and size are checked.'**
  String get noFieldRulesOnlyJsonValidity;

  /// No description provided for @addField.
  ///
  /// In en, this message translates to:
  /// **'Add field'**
  String get addField;

  /// No description provided for @jsonField.
  ///
  /// In en, this message translates to:
  /// **'JSON field'**
  String get jsonField;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @min.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get min;

  /// No description provided for @max.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get max;

  /// No description provided for @allowedValuesOptional.
  ///
  /// In en, this message translates to:
  /// **'Allowed values (optional)'**
  String get allowedValuesOptional;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @min2.
  ///
  /// In en, this message translates to:
  /// **'5 min'**
  String get min2;

  /// No description provided for @n15Min.
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get n15Min;

  /// No description provided for @comparison.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get comparison;

  /// No description provided for @addedToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Added to dashboard'**
  String get addedToDashboard;

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compare;

  /// No description provided for @addToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Add to dashboard'**
  String get addToDashboard;

  /// No description provided for @addTopic.
  ///
  /// In en, this message translates to:
  /// **'Add topic'**
  String get addTopic;

  /// No description provided for @ownScaleEach.
  ///
  /// In en, this message translates to:
  /// **'Own scale each'**
  String get ownScaleEach;

  /// No description provided for @stretchEveryLineToTheFull.
  ///
  /// In en, this message translates to:
  /// **'Stretch every line to the full height, to compare shapes of values with different units'**
  String get stretchEveryLineToTheFull;

  /// No description provided for @pickTopicsToCompare.
  ///
  /// In en, this message translates to:
  /// **'Pick topics to compare'**
  String get pickTopicsToCompare;

  /// No description provided for @addTwoOrMoreNumericTopics.
  ///
  /// In en, this message translates to:
  /// **'Add two or more numeric topics or JSON fields.'**
  String get addTwoOrMoreNumericTopics;

  /// No description provided for @waitingForNumericData.
  ///
  /// In en, this message translates to:
  /// **'Waiting for numeric data…'**
  String get waitingForNumericData;

  /// No description provided for @noNumericDataInTheSelected.
  ///
  /// In en, this message translates to:
  /// **'No numeric data in the selected window'**
  String get noNumericDataInTheSelected;

  /// No description provided for @pts.
  ///
  /// In en, this message translates to:
  /// **'{count} pts'**
  String pts(Object count);

  /// No description provided for @remove2.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String remove2(Object label);

  /// No description provided for @typeOrPickATopicThat.
  ///
  /// In en, this message translates to:
  /// **'Type or pick a topic that carries numbers.'**
  String get typeOrPickATopicThat;

  /// No description provided for @theLatestValueOnThisTopic.
  ///
  /// In en, this message translates to:
  /// **'The latest value on this topic is not numeric.'**
  String get theLatestValueOnThisTopic;

  /// No description provided for @couldNotRead.
  ///
  /// In en, this message translates to:
  /// **'Could not read {name}: {e}'**
  String couldNotRead(Object name, Object e);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {e}'**
  String importFailed(Object e);

  /// No description provided for @encrypted.
  ///
  /// In en, this message translates to:
  /// **'Encrypted'**
  String get encrypted;

  /// No description provided for @notEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Not encrypted'**
  String get notEncrypted;

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'last used {dateTime}'**
  String lastUsed(Object dateTime);

  /// No description provided for @publishingAutomatically.
  ///
  /// In en, this message translates to:
  /// **'publishing automatically'**
  String get publishingAutomatically;

  /// No description provided for @theSavedPasswordCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The saved password could not be read. Edit the connection to enter it again.'**
  String get theSavedPasswordCouldNotBe;

  /// No description provided for @connectionCopiedToClipboardWithoutSecrets.
  ///
  /// In en, this message translates to:
  /// **'Connection copied. Its passwords were left out; check the saved messages in it.'**
  String get connectionCopiedToClipboardWithoutSecrets;

  /// No description provided for @itsSettingsPasswordAndKeysDashboard.
  ///
  /// In en, this message translates to:
  /// **'Its settings, password and keys, dashboard, rules, saved messages, last values and snapshots are removed from this device. Nothing changes on the broker.'**
  String get itsSettingsPasswordAndKeysDashboard;

  /// No description provided for @alsoDeleteRecordingRecordings.
  ///
  /// In en, this message translates to:
  /// **'Also delete {count, plural, =1{1 recording} other{{count} recordings}}'**
  String alsoDeleteRecordingRecordings(num count);

  /// No description provided for @theseAreRunByOtherCompanies.
  ///
  /// In en, this message translates to:
  /// **'These are run by other companies and open to everyone. Anyone can read what you publish there, and you may receive messages from strangers. The connections are not encrypted.\n\nPicking one adds it to your list. MqttEye connects only when you open it.'**
  String get theseAreRunByOtherCompanies;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @newDashboardPage.
  ///
  /// In en, this message translates to:
  /// **'New dashboard page'**
  String get newDashboardPage;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @buildYourDashboard.
  ///
  /// In en, this message translates to:
  /// **'Build your dashboard'**
  String get buildYourDashboard;

  /// No description provided for @addTilesToWatchValuesGauges.
  ///
  /// In en, this message translates to:
  /// **'Add tiles to watch values, gauges and charts, or to control devices with switches, buttons and sliders. You can also pin topics from the tree.'**
  String get addTilesToWatchValuesGauges;

  /// No description provided for @addTile.
  ///
  /// In en, this message translates to:
  /// **'Add tile'**
  String get addTile;

  /// No description provided for @tileTiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tile} other{{count} tiles}}'**
  String tileTiles(num count);

  /// No description provided for @addPage.
  ///
  /// In en, this message translates to:
  /// **'Add page'**
  String get addPage;

  /// No description provided for @fullScreenKiosk.
  ///
  /// In en, this message translates to:
  /// **'Full screen (kiosk)'**
  String get fullScreenKiosk;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @noTilesOnThisPage.
  ///
  /// In en, this message translates to:
  /// **'No tiles on this page'**
  String get noTilesOnThisPage;

  /// No description provided for @noTilesOnThisPageYet.
  ///
  /// In en, this message translates to:
  /// **'No tiles on this page yet. Tap + above to add one.'**
  String get noTilesOnThisPageYet;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename \"{name}\"'**
  String rename(Object name);

  /// No description provided for @deletePage.
  ///
  /// In en, this message translates to:
  /// **'Delete page'**
  String get deletePage;

  /// No description provided for @itsTilesMoveToTheFirst.
  ///
  /// In en, this message translates to:
  /// **'Its tiles move to the first page'**
  String get itsTilesMoveToTheFirst;

  /// No description provided for @renamePage.
  ///
  /// In en, this message translates to:
  /// **'Rename page'**
  String get renamePage;

  /// No description provided for @notCoveredByAnyActiveSubscription.
  ///
  /// In en, this message translates to:
  /// **'Not covered by any active subscription, so no state will arrive'**
  String get notCoveredByAnyActiveSubscription;

  /// No description provided for @moveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get moveEarlier;

  /// No description provided for @moveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get moveLater;

  /// No description provided for @nothingReceivedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing received yet'**
  String get nothingReceivedYet;

  /// No description provided for @ago2.
  ///
  /// In en, this message translates to:
  /// **' ago'**
  String get ago2;

  /// No description provided for @publishFrom.
  ///
  /// In en, this message translates to:
  /// **'Publish from \"{displayTitle}\"?'**
  String publishFrom(Object displayTitle);

  /// No description provided for @anEmptyRetainedMessageRemovesThe.
  ///
  /// In en, this message translates to:
  /// **'An empty retained message removes the value the broker has stored for this topic, for everyone.'**
  String get anEmptyRetainedMessageRemovesThe;

  /// No description provided for @sendTo.
  ///
  /// In en, this message translates to:
  /// **'Send {anEmptyMessage} to {effectiveCommandTopic}?'**
  String sendTo(Object anEmptyMessage, Object effectiveCommandTopic);

  /// No description provided for @anEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'an empty message'**
  String get anEmptyMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @publishFailed.
  ///
  /// In en, this message translates to:
  /// **'Publish failed: {e}'**
  String publishFailed(Object e);

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent…'**
  String get sent;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @noNewStateReported.
  ///
  /// In en, this message translates to:
  /// **'No new state reported'**
  String get noNewStateReported;

  /// No description provided for @outsideTheSlider.
  ///
  /// In en, this message translates to:
  /// **' (outside the slider)'**
  String get outsideTheSlider;

  /// No description provided for @waitingForNumericData2.
  ///
  /// In en, this message translates to:
  /// **'Waiting for numeric data'**
  String get waitingForNumericData2;

  /// No description provided for @waitingForAnImage.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an image'**
  String get waitingForAnImage;

  /// No description provided for @notAnImage.
  ///
  /// In en, this message translates to:
  /// **'Not an image'**
  String get notAnImage;

  /// No description provided for @decoders.
  ///
  /// In en, this message translates to:
  /// **'Decoders'**
  String get decoders;

  /// No description provided for @newDecoder.
  ///
  /// In en, this message translates to:
  /// **'New decoder'**
  String get newDecoder;

  /// No description provided for @noCustomDecoders.
  ///
  /// In en, this message translates to:
  /// **'No custom decoders'**
  String get noCustomDecoders;

  /// No description provided for @turnBinarySensorPayloadsLorawanUplinks.
  ///
  /// In en, this message translates to:
  /// **'Turn binary sensor payloads, LoRaWAN uplinks, CSV lines or key=value text into JSON so they can be charted, watched and alerted on.'**
  String get turnBinarySensorPayloadsLorawanUplinks;

  /// No description provided for @editDecoder.
  ///
  /// In en, this message translates to:
  /// **'Edit decoder'**
  String get editDecoder;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @noMessageReceivedOnAMatching.
  ///
  /// In en, this message translates to:
  /// **'No message received on a matching topic yet.'**
  String get noMessageReceivedOnAMatching;

  /// No description provided for @theLatestPayloadDoesNotFit.
  ///
  /// In en, this message translates to:
  /// **'The latest payload does not fit this decoder.'**
  String get theLatestPayloadDoesNotFit;

  /// No description provided for @bytesComeFrom.
  ///
  /// In en, this message translates to:
  /// **'Bytes come from'**
  String get bytesComeFrom;

  /// No description provided for @littleEndian.
  ///
  /// In en, this message translates to:
  /// **'Little endian'**
  String get littleEndian;

  /// No description provided for @leastSignificantByteFirst.
  ///
  /// In en, this message translates to:
  /// **'Least significant byte first'**
  String get leastSignificantByteFirst;

  /// No description provided for @scale.
  ///
  /// In en, this message translates to:
  /// **'× scale'**
  String get scale;

  /// No description provided for @offset.
  ///
  /// In en, this message translates to:
  /// **'+ offset'**
  String get offset;

  /// No description provided for @delimiter.
  ///
  /// In en, this message translates to:
  /// **'Delimiter'**
  String get delimiter;

  /// No description provided for @fieldNamesCommaSeparated.
  ///
  /// In en, this message translates to:
  /// **'Field names (comma separated)'**
  String get fieldNamesCommaSeparated;

  /// No description provided for @pattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get pattern;

  /// No description provided for @namedGroupsNameBecomeFields.
  ///
  /// In en, this message translates to:
  /// **'Named groups (?<name>...) become fields'**
  String get namedGroupsNameBecomeFields;

  /// No description provided for @pairSeparator.
  ///
  /// In en, this message translates to:
  /// **'Pair separator'**
  String get pairSeparator;

  /// No description provided for @keyValueSeparator.
  ///
  /// In en, this message translates to:
  /// **'Key/value separator'**
  String get keyValueSeparator;

  /// No description provided for @subscribedDevicesAppearAsTheirDescriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscribed; devices appear as their descriptions arrive'**
  String get subscribedDevicesAppearAsTheirDescriptions;

  /// No description provided for @addedTileTilesAndNameAnd.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 tile} other{{count} tiles}}{count2, plural, =0{} =1{ and 1 name} other{ and {count2} names}}'**
  String addedTileTilesAndNameAnd(num count, num count2);

  /// No description provided for @listenForDeviceDescriptions.
  ///
  /// In en, this message translates to:
  /// **'Listen for device descriptions'**
  String get listenForDeviceDescriptions;

  /// No description provided for @subscribesTo.
  ///
  /// In en, this message translates to:
  /// **'Subscribes to {join}'**
  String subscribesTo(Object join);

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @noDeviceDescriptionsYet.
  ///
  /// In en, this message translates to:
  /// **'No device descriptions yet'**
  String get noDeviceDescriptionsYet;

  /// No description provided for @homeAssistantMqttDiscoveryHomeassistantZigbee2mqtt.
  ///
  /// In en, this message translates to:
  /// **'Home Assistant MQTT discovery (homeassistant/…), Zigbee2MQTT (zigbee2mqtt/bridge/devices) and Tasmota (tasmota/discovery/…) publish what each device can do. Once they arrive, tiles and names for your devices can be set up here in one go.'**
  String get homeAssistantMqttDiscoveryHomeassistantZigbee2mqtt;

  /// No description provided for @nameTopicsAfterDevices.
  ///
  /// In en, this message translates to:
  /// **'Name topics after devices'**
  String get nameTopicsAfterDevices;

  /// No description provided for @eGShowZigbee2mqtt0x00158dAs.
  ///
  /// In en, this message translates to:
  /// **'e.g. show zigbee2mqtt/0x00158d… as \"Kitchen sensor\". Names you gave yourself are kept.'**
  String get eGShowZigbee2mqtt0x00158dAs;

  /// No description provided for @applyNames.
  ///
  /// In en, this message translates to:
  /// **'Apply names'**
  String get applyNames;

  /// No description provided for @addTileTiles.
  ///
  /// In en, this message translates to:
  /// **'Add {selected, plural, =1{1 tile} other{{selected} tiles}}'**
  String addTileTiles(num selected);

  /// No description provided for @alreadyOnTheDashboard.
  ///
  /// In en, this message translates to:
  /// **'Already on the dashboard'**
  String get alreadyOnTheDashboard;

  /// No description provided for @connectionCheck.
  ///
  /// In en, this message translates to:
  /// **'Connection check'**
  String get connectionCheck;

  /// No description provided for @copyReport.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get copyReport;

  /// No description provided for @reportCopiedWithAddresses.
  ///
  /// In en, this message translates to:
  /// **'Report copied, with addresses'**
  String get reportCopiedWithAddresses;

  /// No description provided for @reportCopiedAddressesHidden.
  ///
  /// In en, this message translates to:
  /// **'Report copied, addresses hidden'**
  String get reportCopiedAddressesHidden;

  /// No description provided for @copyReportAddressesHidden.
  ///
  /// In en, this message translates to:
  /// **'Copy report, addresses hidden'**
  String get copyReportAddressesHidden;

  /// No description provided for @copyReportWithAddresses.
  ///
  /// In en, this message translates to:
  /// **'Copy report with addresses'**
  String get copyReportWithAddresses;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @runAgain.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get runAgain;

  /// No description provided for @connectionWorks.
  ///
  /// In en, this message translates to:
  /// **'Connection works'**
  String get connectionWorks;

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get connectionFailed;

  /// No description provided for @allChecksPassedWarningsIfAny.
  ///
  /// In en, this message translates to:
  /// **'All checks passed. Warnings (if any) are listed below.'**
  String get allChecksPassedWarningsIfAny;

  /// No description provided for @seeTheFailedStepBelowFor.
  ///
  /// In en, this message translates to:
  /// **'See the failed step below for what went wrong.'**
  String get seeTheFailedStepBelowFor;

  /// No description provided for @copiedWithSensitiveInformationHidden.
  ///
  /// In en, this message translates to:
  /// **'Copied with sensitive information hidden'**
  String get copiedWithSensitiveInformationHidden;

  /// No description provided for @copiedAsReceived.
  ///
  /// In en, this message translates to:
  /// **'Copied as received'**
  String get copiedAsReceived;

  /// No description provided for @passwordsTokensAndKeys.
  ///
  /// In en, this message translates to:
  /// **'Passwords, tokens and keys'**
  String get passwordsTokensAndKeys;

  /// No description provided for @peopleAndAccounts.
  ///
  /// In en, this message translates to:
  /// **'People and accounts'**
  String get peopleAndAccounts;

  /// No description provided for @placesAndCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Places and coordinates'**
  String get placesAndCoordinates;

  /// No description provided for @ipMacAndNetworkNames.
  ///
  /// In en, this message translates to:
  /// **'IP, MAC and network names'**
  String get ipMacAndNetworkNames;

  /// No description provided for @serialNumbersAndDeviceIds.
  ///
  /// In en, this message translates to:
  /// **'Serial numbers and device IDs'**
  String get serialNumbersAndDeviceIds;

  /// No description provided for @yourOwnWords.
  ///
  /// In en, this message translates to:
  /// **'Your own words'**
  String get yourOwnWords;

  /// No description provided for @binaryContentThatCannotBeChecked.
  ///
  /// In en, this message translates to:
  /// **'Binary content that cannot be checked'**
  String get binaryContentThatCannotBeChecked;

  /// No description provided for @copyBranch.
  ///
  /// In en, this message translates to:
  /// **'Copy branch'**
  String get copyBranch;

  /// No description provided for @shareMessages.
  ///
  /// In en, this message translates to:
  /// **'Share messages'**
  String get shareMessages;

  /// No description provided for @hideSensitiveInformation.
  ///
  /// In en, this message translates to:
  /// **'Hide sensitive information'**
  String get hideSensitiveInformation;

  /// No description provided for @passwordsPeoplePlacesAndAddressesAre.
  ///
  /// In en, this message translates to:
  /// **'Passwords, people, places and addresses are replaced in the copy'**
  String get passwordsPeoplePlacesAndAddressesAre;

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @everythingAsReceivedIncludingAnythingSensitive.
  ///
  /// In en, this message translates to:
  /// **'Everything as received, including anything sensitive'**
  String get everythingAsReceivedIncludingAnythingSensitive;

  /// No description provided for @whatToHide.
  ///
  /// In en, this message translates to:
  /// **'What to hide'**
  String get whatToHide;

  /// No description provided for @found.
  ///
  /// In en, this message translates to:
  /// **'{n} found'**
  String found(Object n);

  /// No description provided for @connectionNameAndBrokerAddress.
  ///
  /// In en, this message translates to:
  /// **'Connection name and broker address'**
  String get connectionNameAndBrokerAddress;

  /// No description provided for @alsoHideTheseWords.
  ///
  /// In en, this message translates to:
  /// **'Also hide these words'**
  String get alsoHideTheseWords;

  /// No description provided for @customerNameSiteRecipe.
  ///
  /// In en, this message translates to:
  /// **'Customer name, site, recipe'**
  String get customerNameSiteRecipe;

  /// No description provided for @separatedByCommasAlsoMatchesTopic.
  ///
  /// In en, this message translates to:
  /// **'Separated by commas. Also matches topic and field names.'**
  String get separatedByCommasAlsoMatchesTopic;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @theFileCouldNotBeWritten.
  ///
  /// In en, this message translates to:
  /// **'The file could not be written. The device may be full.'**
  String get theFileCouldNotBeWritten;

  /// No description provided for @thisCouldNotBePrepared.
  ///
  /// In en, this message translates to:
  /// **'This could not be prepared: {error}'**
  String thisCouldNotBePrepared(Object error);

  /// No description provided for @lookingForSensitiveInformation.
  ///
  /// In en, this message translates to:
  /// **'Looking for sensitive information'**
  String get lookingForSensitiveInformation;

  /// No description provided for @theSearchCanMissThingsLook.
  ///
  /// In en, this message translates to:
  /// **'The search can miss things. Look through the preview, also at the messages without a finding.'**
  String get theSearchCanMissThingsLook;

  /// No description provided for @messagesInTheAppAndRecordings.
  ///
  /// In en, this message translates to:
  /// **'Messages in the app and recordings on this device stay as they are.'**
  String get messagesInTheAppAndRecordings;

  /// No description provided for @withFindings.
  ///
  /// In en, this message translates to:
  /// **'With findings'**
  String get withFindings;

  /// No description provided for @withoutFindings.
  ///
  /// In en, this message translates to:
  /// **'Without findings'**
  String get withoutFindings;

  /// No description provided for @thePreviewEndsHereTheFile.
  ///
  /// In en, this message translates to:
  /// **'The preview ends here. The file contains {messages} messages.'**
  String thePreviewEndsHereTheFile(Object messages);

  /// No description provided for @shareRedactedCopy.
  ///
  /// In en, this message translates to:
  /// **'Share redacted copy'**
  String get shareRedactedCopy;

  /// No description provided for @shareOriginal.
  ///
  /// In en, this message translates to:
  /// **'Share original'**
  String get shareOriginal;

  /// No description provided for @copyRedacted.
  ///
  /// In en, this message translates to:
  /// **'Copy redacted'**
  String get copyRedacted;

  /// No description provided for @copyOriginal.
  ///
  /// In en, this message translates to:
  /// **'Copy original'**
  String get copyOriginal;

  /// No description provided for @nothingSensitiveWasFoundInMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing sensitive was found in {messages, plural, =1{1 message} other{{messages} messages}}.'**
  String nothingSensitiveWasFoundInMessage(num messages);

  /// No description provided for @noSensitiveInformationWasRecognisedIn.
  ///
  /// In en, this message translates to:
  /// **'No sensitive information was recognised in {messages, plural, =1{1 message} other{{messages} messages}}.'**
  String noSensitiveInformationWasRecognisedIn(num messages);

  /// No description provided for @hiddenInOfMessages.
  ///
  /// In en, this message translates to:
  /// **'Hidden in {changed} of {messages} messages.'**
  String hiddenInOfMessages(Object changed, Object messages);

  /// No description provided for @sensitiveInformationInOfMessagesWill.
  ///
  /// In en, this message translates to:
  /// **'Sensitive information in {changed} of {messages} messages will be readable.'**
  String sensitiveInformationInOfMessagesWill(Object changed, Object messages);

  /// No description provided for @before.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get before;

  /// No description provided for @after.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get after;

  /// No description provided for @holdTheClockToLeaveKiosk.
  ///
  /// In en, this message translates to:
  /// **'Hold the clock to leave kiosk mode'**
  String get holdTheClockToLeaveKiosk;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @withAPositionLooksForLat.
  ///
  /// In en, this message translates to:
  /// **'{count} with a position · looks for lat/lon (lng, latitude…) and GeoJSON points'**
  String withAPositionLooksForLat(Object count);

  /// No description provided for @mapWithPositions.
  ///
  /// In en, this message translates to:
  /// **'Map with {count} positions'**
  String mapWithPositions(Object count);

  /// No description provided for @openstreetmapContributors.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap contributors'**
  String get openstreetmapContributors;

  /// No description provided for @showStreets.
  ///
  /// In en, this message translates to:
  /// **'Show streets?'**
  String get showStreets;

  /// No description provided for @theImagesComeFromOpenstreetmapOrg.
  ///
  /// In en, this message translates to:
  /// **'The images come from openstreetmap.org, which then sees which area you look at. Topics and values are not sent.'**
  String get theImagesComeFromOpenstreetmapOrg;

  /// No description provided for @showLabel.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showLabel;

  /// No description provided for @noTopicsWithCoordinatesYet.
  ///
  /// In en, this message translates to:
  /// **'No topics with coordinates yet'**
  String get noTopicsWithCoordinatesYet;

  /// No description provided for @trackOfPoints.
  ///
  /// In en, this message translates to:
  /// **' · track of {count} points'**
  String trackOfPoints(Object count);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @copyTopic.
  ///
  /// In en, this message translates to:
  /// **'Copy topic'**
  String get copyTopic;

  /// No description provided for @topicCopied.
  ///
  /// In en, this message translates to:
  /// **'Topic copied'**
  String get topicCopied;

  /// No description provided for @openTopic.
  ///
  /// In en, this message translates to:
  /// **'Open topic'**
  String get openTopic;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @showInTopics.
  ///
  /// In en, this message translates to:
  /// **'Show in Topics'**
  String get showInTopics;

  /// No description provided for @editAndPublish.
  ///
  /// In en, this message translates to:
  /// **'Edit and publish'**
  String get editAndPublish;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @checkTheMarkedFields.
  ///
  /// In en, this message translates to:
  /// **'Check the marked fields'**
  String get checkTheMarkedFields;

  /// No description provided for @passwordNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Password not saved'**
  String get passwordNotSaved;

  /// No description provided for @theSecureStorageOfThisDevice.
  ///
  /// In en, this message translates to:
  /// **'The secure storage of this device refused the password or keys. The connection works for now, but you will have to enter them again after closing the app.'**
  String get theSecureStorageOfThisDevice;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChanges;

  /// No description provided for @whatYouEnteredHereIsNot.
  ///
  /// In en, this message translates to:
  /// **'What you entered here is not saved.'**
  String get whatYouEnteredHereIsNot;

  /// No description provided for @discard2.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard2;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get signIn;

  /// No description provided for @safety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get safety;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get readOnly;

  /// No description provided for @neverPublishOnThisConnectionFrom.
  ///
  /// In en, this message translates to:
  /// **'Never publish on this connection, from any screen'**
  String get neverPublishOnThisConnectionFrom;

  /// No description provided for @productionBroker.
  ///
  /// In en, this message translates to:
  /// **'Production broker'**
  String get productionBroker;

  /// No description provided for @markedInRedAndPublishingAsks.
  ///
  /// In en, this message translates to:
  /// **'Marked in red, and publishing asks for confirmation'**
  String get markedInRedAndPublishingAsks;

  /// No description provided for @certificates.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificates;

  /// No description provided for @noneNothingWillBeReceived.
  ///
  /// In en, this message translates to:
  /// **'None: nothing will be received'**
  String get noneNothingWillBeReceived;

  /// No description provided for @protocolAndSession.
  ///
  /// In en, this message translates to:
  /// **'Protocol and session'**
  String get protocolAndSession;

  /// No description provided for @mqttClientId.
  ///
  /// In en, this message translates to:
  /// **'MQTT {label}, client ID {value}'**
  String mqttClientId(Object label, Object value);

  /// No description provided for @lastWill.
  ///
  /// In en, this message translates to:
  /// **'Last will'**
  String get lastWill;

  /// No description provided for @colour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get colour;

  /// No description provided for @shownInTheList.
  ///
  /// In en, this message translates to:
  /// **'Shown in the list'**
  String get shownInTheList;

  /// No description provided for @mqttNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'MQTT, not encrypted'**
  String get mqttNotEncrypted;

  /// No description provided for @mqttWithTls.
  ///
  /// In en, this message translates to:
  /// **'MQTT with TLS'**
  String get mqttWithTls;

  /// No description provided for @websocketNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'WebSocket, not encrypted'**
  String get websocketNotEncrypted;

  /// No description provided for @websocketWithTls.
  ///
  /// In en, this message translates to:
  /// **'WebSocket with TLS'**
  String get websocketWithTls;

  /// No description provided for @broker.
  ///
  /// In en, this message translates to:
  /// **'Broker'**
  String get broker;

  /// No description provided for @hostOrUrl.
  ///
  /// In en, this message translates to:
  /// **'Host or URL'**
  String get hostOrUrl;

  /// No description provided for @enterTheNameOrIpAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter the name or IP address of the broker'**
  String get enterTheNameOrIpAddress;

  /// No description provided for @thisAddressWasNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'This address was not understood'**
  String get thisAddressWasNotUnderstood;

  /// No description provided for @onlyTheHostNameOrIp.
  ///
  /// In en, this message translates to:
  /// **'Only the host name or IP address'**
  String get onlyTheHostNameOrIp;

  /// No description provided for @transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transport;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @to65535.
  ///
  /// In en, this message translates to:
  /// **'1 to 65535'**
  String get to65535;

  /// No description provided for @websocketPath.
  ///
  /// In en, this message translates to:
  /// **'WebSocket path'**
  String get websocketPath;

  /// No description provided for @sameAsTheHost.
  ///
  /// In en, this message translates to:
  /// **'Same as the host'**
  String get sameAsTheHost;

  /// No description provided for @thePasswordTravelsUnencryptedToThis.
  ///
  /// In en, this message translates to:
  /// **'The password travels unencrypted to this host. Use TLS if the broker offers it.'**
  String get thePasswordTravelsUnencryptedToThis;

  /// No description provided for @hideLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideLabel;

  /// No description provided for @usernameOptional.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get usernameOptional;

  /// No description provided for @passwordOptional.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get passwordOptional;

  /// No description provided for @keptInThisDevicesSecureStorage.
  ///
  /// In en, this message translates to:
  /// **'Kept in this device\'s secure storage'**
  String get keptInThisDevicesSecureStorage;

  /// No description provided for @azureIotHubToken.
  ///
  /// In en, this message translates to:
  /// **'Azure IoT Hub token'**
  String get azureIotHubToken;

  /// No description provided for @signInWithADeviceKey.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a device key instead'**
  String get signInWithADeviceKey;

  /// No description provided for @mqttVersion.
  ///
  /// In en, this message translates to:
  /// **'MQTT version'**
  String get mqttVersion;

  /// No description provided for @deviceId.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get deviceId;

  /// No description provided for @clientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get clientId;

  /// No description provided for @generate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get generate;

  /// No description provided for @addARandomEnding.
  ///
  /// In en, this message translates to:
  /// **'Add a random ending'**
  String get addARandomEnding;

  /// No description provided for @aBrokerAllowsEachClientId.
  ///
  /// In en, this message translates to:
  /// **'A broker allows each client ID only once. Turn this on if another device may use this ID; leave it off if the broker expects an exact ID.'**
  String get aBrokerAllowsEachClientId;

  /// No description provided for @cleanStart.
  ///
  /// In en, this message translates to:
  /// **'Clean start'**
  String get cleanStart;

  /// No description provided for @cleanSession.
  ///
  /// In en, this message translates to:
  /// **'Clean session'**
  String get cleanSession;

  /// No description provided for @offTheBrokerKeepsMessagesFor.
  ///
  /// In en, this message translates to:
  /// **'Off: the broker keeps messages for this client ID while it is away'**
  String get offTheBrokerKeepsMessagesFor;

  /// No description provided for @reconnectAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Reconnect automatically'**
  String get reconnectAutomatically;

  /// No description provided for @keepAliveInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Keep alive in seconds'**
  String get keepAliveInSeconds;

  /// No description provided for @giveUpConnectingAfterSeconds.
  ///
  /// In en, this message translates to:
  /// **'Give up connecting after seconds'**
  String get giveUpConnectingAfterSeconds;

  /// No description provided for @sessionExpiryInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Session expiry in seconds'**
  String get sessionExpiryInSeconds;

  /// No description provided for @registerALastWill.
  ///
  /// In en, this message translates to:
  /// **'Register a last will'**
  String get registerALastWill;

  /// No description provided for @notUsedWhileTheConnectionIs.
  ///
  /// In en, this message translates to:
  /// **'Not used while the connection is read-only'**
  String get notUsedWhileTheConnectionIs;

  /// No description provided for @theBrokerPublishesThisIfThe.
  ///
  /// In en, this message translates to:
  /// **'The broker publishes this if the connection is lost'**
  String get theBrokerPublishesThisIfThe;

  /// No description provided for @willTopic.
  ///
  /// In en, this message translates to:
  /// **'Will topic'**
  String get willTopic;

  /// No description provided for @willPayload.
  ///
  /// In en, this message translates to:
  /// **'Will payload'**
  String get willPayload;

  /// No description provided for @retainTheWill.
  ///
  /// In en, this message translates to:
  /// **'Retain the will'**
  String get retainTheWill;

  /// No description provided for @addSubscription.
  ///
  /// In en, this message translates to:
  /// **'Add subscription'**
  String get addSubscription;

  /// No description provided for @colour2.
  ///
  /// In en, this message translates to:
  /// **'Colour {i}'**
  String colour2(Object i);

  /// No description provided for @notChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get notChecked;

  /// No description provided for @checked.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get checked;

  /// No description provided for @ownCa.
  ///
  /// In en, this message translates to:
  /// **'own CA'**
  String get ownCa;

  /// No description provided for @loadedPkcs12Bundle.
  ///
  /// In en, this message translates to:
  /// **'Loaded PKCS#12 bundle {name}'**
  String loadedPkcs12Bundle(Object name);

  /// No description provided for @loaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded {name}'**
  String loaded(Object name);

  /// No description provided for @anyMqttBroker.
  ///
  /// In en, this message translates to:
  /// **'Any MQTT broker'**
  String get anyMqttBroker;

  /// No description provided for @pickAServiceToFillIn.
  ///
  /// In en, this message translates to:
  /// **'Pick a service to fill in its usual settings'**
  String get pickAServiceToFillIn;

  /// No description provided for @devicePrimaryKey.
  ///
  /// In en, this message translates to:
  /// **'Device primary key'**
  String get devicePrimaryKey;

  /// No description provided for @base64KeyFromIotHubDevices.
  ///
  /// In en, this message translates to:
  /// **'Base64 key from IoT Hub, Devices. Kept in this device\'s secure storage'**
  String get base64KeyFromIotHubDevices;

  /// No description provided for @requiredForSasAuthentication.
  ///
  /// In en, this message translates to:
  /// **'Required for SAS authentication'**
  String get requiredForSasAuthentication;

  /// No description provided for @notValidBase64.
  ///
  /// In en, this message translates to:
  /// **'Not valid Base64'**
  String get notValidBase64;

  /// No description provided for @tokenLifetimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'Token lifetime (minutes)'**
  String get tokenLifetimeMinutes;

  /// No description provided for @usernameIsGeneratedAsHostDevice.
  ///
  /// In en, this message translates to:
  /// **'Username is generated as <host>/<device ID>/?api-version=… and a new SAS token is created on every connect.'**
  String get usernameIsGeneratedAsHostDevice;

  /// No description provided for @acceptAnyCertificate.
  ///
  /// In en, this message translates to:
  /// **'Accept any certificate'**
  String get acceptAnyCertificate;

  /// No description provided for @skipsTheCheckThatThisIs.
  ///
  /// In en, this message translates to:
  /// **'Skips the check that this is really your broker. For a self-signed broker, adding its CA certificate below is safer.'**
  String get skipsTheCheckThatThisIs;

  /// No description provided for @alpnProtocolsOptional.
  ///
  /// In en, this message translates to:
  /// **'ALPN protocols (optional)'**
  String get alpnProtocolsOptional;

  /// No description provided for @commaSeparatedAwsIotCoreOn.
  ///
  /// In en, this message translates to:
  /// **'Comma separated. AWS IoT Core on port 443 needs x-amzn-mqtt-ca'**
  String get commaSeparatedAwsIotCoreOn;

  /// No description provided for @forBrokersWithAPrivateOr.
  ///
  /// In en, this message translates to:
  /// **'For brokers with a private or self-signed certificate'**
  String get forBrokersWithAPrivateOr;

  /// No description provided for @clientCertificate2.
  ///
  /// In en, this message translates to:
  /// **'Client certificate'**
  String get clientCertificate2;

  /// No description provided for @ifTheBrokerAsksClientsFor.
  ///
  /// In en, this message translates to:
  /// **'If the broker asks clients for one. Also reads .p12 and .pfx'**
  String get ifTheBrokerAsksClientsFor;

  /// No description provided for @clientPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Client private key'**
  String get clientPrivateKey;

  /// No description provided for @pkcs12ClientCertificate.
  ///
  /// In en, this message translates to:
  /// **'PKCS#12 client certificate'**
  String get pkcs12ClientCertificate;

  /// No description provided for @kbKeptInSecureStorage.
  ///
  /// In en, this message translates to:
  /// **'{count} KB · kept in secure storage'**
  String kbKeptInSecureStorage(Object count);

  /// No description provided for @pkcs12KeyPassword.
  ///
  /// In en, this message translates to:
  /// **'PKCS#12 / key password'**
  String get pkcs12KeyPassword;

  /// No description provided for @privateKeyPassword.
  ///
  /// In en, this message translates to:
  /// **'Private key password'**
  String get privateKeyPassword;

  /// No description provided for @pastePemOrLoadAFile.
  ///
  /// In en, this message translates to:
  /// **'Paste PEM or load a file'**
  String get pastePemOrLoadAFile;

  /// No description provided for @loadFromFile.
  ///
  /// In en, this message translates to:
  /// **'Load from file'**
  String get loadFromFile;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String to(Object min, Object max);

  /// No description provided for @thisIsARecording.
  ///
  /// In en, this message translates to:
  /// **'This is a recording'**
  String get thisIsARecording;

  /// No description provided for @toPublishItsMessagesOpenRecordings.
  ///
  /// In en, this message translates to:
  /// **'To publish its messages, open Recordings from the list of connections and choose \"Replay to a broker\".'**
  String get toPublishItsMessagesOpenRecordings;

  /// No description provided for @readOnlyConnection.
  ///
  /// In en, this message translates to:
  /// **'Read-only connection'**
  String get readOnlyConnection;

  /// No description provided for @mqtteyePublishesNothingHereFromAny.
  ///
  /// In en, this message translates to:
  /// **'MqttEye publishes nothing here, from any screen. You can change this under Edit connection.'**
  String get mqtteyePublishesNothingHereFromAny;

  /// No description provided for @deleteTheRetainedMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete the retained message?'**
  String get deleteTheRetainedMessage;

  /// No description provided for @publishToAProductionBroker.
  ///
  /// In en, this message translates to:
  /// **'Publish to a production broker?'**
  String get publishToAProductionBroker;

  /// No description provided for @nothingWasSent.
  ///
  /// In en, this message translates to:
  /// **'Nothing was sent: {e}'**
  String nothingWasSent(Object e);

  /// No description provided for @noReplyOnWithin10S.
  ///
  /// In en, this message translates to:
  /// **'No reply on {responseTopic} within 10 s. Is a responder listening on {topic}?'**
  String noReplyOnWithin10S(Object responseTopic, Object topic);

  /// No description provided for @waitingForReply.
  ///
  /// In en, this message translates to:
  /// **'Waiting for reply…'**
  String get waitingForReply;

  /// No description provided for @replyInMs.
  ///
  /// In en, this message translates to:
  /// **'Reply in {replyAfter} ms · {size}'**
  String replyInMs(Object replyAfter, Object size);

  /// No description provided for @theIntervalMustBeAtLeast.
  ///
  /// In en, this message translates to:
  /// **'The interval must be at least 0.05 s'**
  String get theIntervalMustBeAtLeast;

  /// No description provided for @saveMessage.
  ///
  /// In en, this message translates to:
  /// **'Save message'**
  String get saveMessage;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace \"{label}\"?'**
  String replace(Object label);

  /// No description provided for @anotherSavedMessageHasThisName.
  ///
  /// In en, this message translates to:
  /// **'Another saved message has this name.'**
  String get anotherSavedMessageHasThisName;

  /// No description provided for @replace2.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace2;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{label}\"'**
  String saved(Object label);

  /// No description provided for @millisecondsSince1970.
  ///
  /// In en, this message translates to:
  /// **'Milliseconds since 1970'**
  String get millisecondsSince1970;

  /// No description provided for @secondsSince1970.
  ///
  /// In en, this message translates to:
  /// **'Seconds since 1970'**
  String get secondsSince1970;

  /// No description provided for @dateAndTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get dateAndTime;

  /// No description provided for @countsUpWithEveryMessage.
  ///
  /// In en, this message translates to:
  /// **'Counts up with every message'**
  String get countsUpWithEveryMessage;

  /// No description provided for @randomId.
  ///
  /// In en, this message translates to:
  /// **'Random ID'**
  String get randomId;

  /// No description provided for @randomNumberBetweenAnd10.
  ///
  /// In en, this message translates to:
  /// **'Random number between 0 and 10'**
  String get randomNumberBetweenAnd10;

  /// No description provided for @randomWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Random whole number'**
  String get randomWholeNumber;

  /// No description provided for @oneOfTheseWords.
  ///
  /// In en, this message translates to:
  /// **'One of these words'**
  String get oneOfTheseWords;

  /// No description provided for @trueOrFalse.
  ///
  /// In en, this message translates to:
  /// **'true or false'**
  String get trueOrFalse;

  /// No description provided for @waveBetween18And25Every.
  ///
  /// In en, this message translates to:
  /// **'Wave between 18 and 25 every 60 s'**
  String get waveBetween18And25Every;

  /// No description provided for @climbsFromTo100Every30.
  ///
  /// In en, this message translates to:
  /// **'Climbs from 0 to 100 every 30 s'**
  String get climbsFromTo100Every30;

  /// No description provided for @wandersFrom50InStepsUp.
  ///
  /// In en, this message translates to:
  /// **'Wanders from 50 in steps up to 1'**
  String get wandersFrom50InStepsUp;

  /// No description provided for @filledInAnewForEveryMessage.
  ///
  /// In en, this message translates to:
  /// **'Filled in anew for every message sent, handy with Repeat.'**
  String get filledInAnewForEveryMessage;

  /// No description provided for @publishTo.
  ///
  /// In en, this message translates to:
  /// **'Publish to {name}'**
  String publishTo(Object name);

  /// No description provided for @isNotConnected.
  ///
  /// In en, this message translates to:
  /// **'{name} is not connected'**
  String isNotConnected(Object name);

  /// No description provided for @yourUnsentTextFromBefore.
  ///
  /// In en, this message translates to:
  /// **'Your unsent text from before.'**
  String get yourUnsentTextFromBefore;

  /// No description provided for @useLatestValue.
  ///
  /// In en, this message translates to:
  /// **'Use latest value'**
  String get useLatestValue;

  /// No description provided for @payload.
  ///
  /// In en, this message translates to:
  /// **'Payload'**
  String get payload;

  /// No description provided for @writeAs.
  ///
  /// In en, this message translates to:
  /// **'Write as {label}'**
  String writeAs(Object label);

  /// No description provided for @formatJson.
  ///
  /// In en, this message translates to:
  /// **'Format JSON'**
  String get formatJson;

  /// No description provided for @prettyPrint.
  ///
  /// In en, this message translates to:
  /// **'Pretty print'**
  String get prettyPrint;

  /// No description provided for @minify.
  ///
  /// In en, this message translates to:
  /// **'Minify'**
  String get minify;

  /// No description provided for @insertPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Insert placeholder'**
  String get insertPlaceholder;

  /// No description provided for @retain.
  ///
  /// In en, this message translates to:
  /// **'Retain'**
  String get retain;

  /// No description provided for @qosSentOnceNeverConfirmed.
  ///
  /// In en, this message translates to:
  /// **'QoS 0: sent once, never confirmed.'**
  String get qosSentOnceNeverConfirmed;

  /// No description provided for @qosTheBrokerConfirmsMayArrive.
  ///
  /// In en, this message translates to:
  /// **'QoS 1: the broker confirms; may arrive twice.'**
  String get qosTheBrokerConfirmsMayArrive;

  /// No description provided for @qosTheBrokerConfirmsArrivesOnce.
  ///
  /// In en, this message translates to:
  /// **'QoS 2: the broker confirms; arrives once.'**
  String get qosTheBrokerConfirmsArrivesOnce;

  /// No description provided for @retainTheBrokerKeepsItFor.
  ///
  /// In en, this message translates to:
  /// **' Retain: the broker keeps it for new subscribers.'**
  String get retainTheBrokerKeepsItFor;

  /// No description provided for @propertiesResponseTopicAndRequestsNeed.
  ///
  /// In en, this message translates to:
  /// **'Properties, response topic and requests need MQTT 5. This connection uses MQTT 3.1.1; the version is in its settings.'**
  String get propertiesResponseTopicAndRequestsNeed;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @saveThisMessage.
  ///
  /// In en, this message translates to:
  /// **'Save this message'**
  String get saveThisMessage;

  /// No description provided for @repeatingEverySent.
  ///
  /// In en, this message translates to:
  /// **'Repeating every {every}, {sent} sent'**
  String repeatingEverySent(Object every, Object sent);

  /// No description provided for @editsAboveAreNotPickedUp.
  ///
  /// In en, this message translates to:
  /// **'{topic}. Edits above are not picked up.'**
  String editsAboveAreNotPickedUp(Object topic);

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @repeatEvery.
  ///
  /// In en, this message translates to:
  /// **'Repeat every'**
  String get repeatEvery;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @topic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get topic;

  /// No description provided for @mqttProperties.
  ///
  /// In en, this message translates to:
  /// **'MQTT 5 properties'**
  String get mqttProperties;

  /// No description provided for @contentType.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get contentType;

  /// No description provided for @expiryInSeconds.
  ///
  /// In en, this message translates to:
  /// **'Expiry in seconds'**
  String get expiryInSeconds;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @responseTopic2.
  ///
  /// In en, this message translates to:
  /// **'Response topic'**
  String get responseTopic2;

  /// No description provided for @correlationData.
  ///
  /// In en, this message translates to:
  /// **'Correlation data'**
  String get correlationData;

  /// No description provided for @sendAndWaitForReply.
  ///
  /// In en, this message translates to:
  /// **'Send and wait for reply'**
  String get sendAndWaitForReply;

  /// No description provided for @key.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get key;

  /// No description provided for @removeProperty.
  ///
  /// In en, this message translates to:
  /// **'Remove property'**
  String get removeProperty;

  /// No description provided for @userProperty.
  ///
  /// In en, this message translates to:
  /// **'User property'**
  String get userProperty;

  /// No description provided for @savedMessages2.
  ///
  /// In en, this message translates to:
  /// **'Saved messages'**
  String get savedMessages2;

  /// No description provided for @saveAMessageWithTheBookmark.
  ///
  /// In en, this message translates to:
  /// **'Save a message with the bookmark button to send it again later.'**
  String get saveAMessageWithTheBookmark;

  /// No description provided for @retained.
  ///
  /// In en, this message translates to:
  /// **' · retained'**
  String get retained;

  /// No description provided for @sendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sendNow;

  /// No description provided for @openInTheForm.
  ///
  /// In en, this message translates to:
  /// **'Open in the form'**
  String get openInTheForm;

  /// No description provided for @playing.
  ///
  /// In en, this message translates to:
  /// **'Playing \"{name}\"'**
  String playing(Object name);

  /// No description provided for @publishSeveralMessagesWithPausesIn.
  ///
  /// In en, this message translates to:
  /// **'Publish several messages with pauses in between'**
  String get publishSeveralMessagesWithPausesIn;

  /// No description provided for @saved2.
  ///
  /// In en, this message translates to:
  /// **'{count} saved'**
  String saved2(Object count);

  /// No description provided for @publishedThisSession.
  ///
  /// In en, this message translates to:
  /// **'Published this session'**
  String get publishedThisSession;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String deleted(Object name);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @tooMuchDataForAQr.
  ///
  /// In en, this message translates to:
  /// **'Too much data for a QR code'**
  String get tooMuchDataForAQr;

  /// No description provided for @scanWithMqtteyeMoreThenScan.
  ///
  /// In en, this message translates to:
  /// **'Scan with MqttEye (More, then Scan QR code). Passwords and private keys are not included.'**
  String get scanWithMqtteyeMoreThenScan;

  /// No description provided for @leftOutToFitUseCopy.
  ///
  /// In en, this message translates to:
  /// **'Left out to fit: {join}. Use \"Copy as JSON\" to share everything.'**
  String leftOutToFitUseCopy(Object join);

  /// No description provided for @jsonCopied.
  ///
  /// In en, this message translates to:
  /// **'JSON copied'**
  String get jsonCopied;

  /// No description provided for @copyJson.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get copyJson;

  /// No description provided for @notAnMqtteyeConnectionQrCode.
  ///
  /// In en, this message translates to:
  /// **'Not an MqttEye connection QR code'**
  String get notAnMqtteyeConnectionQrCode;

  /// No description provided for @couldNotImport.
  ///
  /// In en, this message translates to:
  /// **'Could not import: {e}'**
  String couldNotImport(Object e);

  /// No description provided for @scanConnectionQrCode.
  ///
  /// In en, this message translates to:
  /// **'Scan connection QR code'**
  String get scanConnectionQrCode;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get cameraUnavailable;

  /// No description provided for @allowCameraAccessInSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in system settings to scan QR codes.'**
  String get allowCameraAccessInSystemSettings;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @quietMin.
  ///
  /// In en, this message translates to:
  /// **'Quiet > 5 min'**
  String get quietMin;

  /// No description provided for @quietH.
  ///
  /// In en, this message translates to:
  /// **'Quiet > 1 h'**
  String get quietH;

  /// No description provided for @notSelectSinceNothingCanArrive.
  ///
  /// In en, this message translates to:
  /// **'Not connected{offlineSince, select, none{} other{ since {offlineSince}}}. Nothing can arrive, so nothing counts as overdue.'**
  String notSelectSinceNothingCanArrive(String offlineSince);

  /// No description provided for @topicsSilentForMoreThanTheir.
  ///
  /// In en, this message translates to:
  /// **'Topics silent for more than {overdueFactor}× their usual interval, and values only known from the last session.'**
  String topicsSilentForMoreThanTheir(Object overdueFactor);

  /// No description provided for @longestSilentFirst.
  ///
  /// In en, this message translates to:
  /// **'Longest silent first.'**
  String get longestSilentFirst;

  /// No description provided for @staticRetained.
  ///
  /// In en, this message translates to:
  /// **'Static retained'**
  String get staticRetained;

  /// No description provided for @includeRetainedTopicsThatWereOnly.
  ///
  /// In en, this message translates to:
  /// **'Include retained topics that were only sent once, such as configuration'**
  String get includeRetainedTopicsThatWereOnly;

  /// No description provided for @noTopicsYet.
  ///
  /// In en, this message translates to:
  /// **'No topics yet'**
  String get noTopicsYet;

  /// No description provided for @nothingOverdue.
  ///
  /// In en, this message translates to:
  /// **'Nothing overdue'**
  String get nothingOverdue;

  /// No description provided for @noTopicsThisQuiet.
  ///
  /// In en, this message translates to:
  /// **'No topics this quiet'**
  String get noTopicsThisQuiet;

  /// No description provided for @everyTopicWithARegularRhythm.
  ///
  /// In en, this message translates to:
  /// **'Every topic with a regular rhythm has reported on time.'**
  String get everyTopicWithARegularRhythm;

  /// No description provided for @notSeenSinceTheLastSession.
  ///
  /// In en, this message translates to:
  /// **'not seen since the last session'**
  String get notSeenSinceTheLastSession;

  /// No description provided for @usuallyEvery.
  ///
  /// In en, this message translates to:
  /// **'usually every {usual}'**
  String usuallyEvery(Object usual);

  /// No description provided for @retainedSentOnce.
  ///
  /// In en, this message translates to:
  /// **'retained, sent once'**
  String get retainedSentOnce;

  /// No description provided for @notEnoughMessagesToKnowIts.
  ///
  /// In en, this message translates to:
  /// **'not enough messages to know its rhythm'**
  String get notEnoughMessagesToKnowIts;

  /// No description provided for @noRecordingsYet.
  ///
  /// In en, this message translates to:
  /// **'No recordings yet'**
  String get noRecordingsYet;

  /// No description provided for @openAConnectionAndChooseTools.
  ///
  /// In en, this message translates to:
  /// **'Open a connection and choose Tools, Record messages. The traffic is saved to a file that you can look through, share or replay to a broker later.'**
  String get openAConnectionAndChooseTools;

  /// No description provided for @msgs.
  ///
  /// In en, this message translates to:
  /// **'{started} · {value}{messages} msgs · {bytes}'**
  String msgs(Object started, Object value, Object messages, Object bytes);

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Replay · {connection}'**
  String replay(Object connection);

  /// No description provided for @replayMessageMessages.
  ///
  /// In en, this message translates to:
  /// **'Replay {n, plural, =1{1 message} other{{n} messages}}?'**
  String replayMessageMessages(num n);

  /// No description provided for @theyArePublishedToOnTheir.
  ///
  /// In en, this message translates to:
  /// **'They are published to {uri} on their original topics, including retained ones. Devices listening there may react.'**
  String theyArePublishedToOnTheir(Object uri);

  /// No description provided for @replay2.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replay2;

  /// No description provided for @sentMessageMessagesTo.
  ///
  /// In en, this message translates to:
  /// **'Sent {sent, plural, =1{1 message} other{{sent} messages}} to {name}'**
  String sentMessageMessagesTo(num sent, Object name);

  /// No description provided for @deleteRecording.
  ///
  /// In en, this message translates to:
  /// **'Delete recording?'**
  String get deleteRecording;

  /// No description provided for @theFileWithMessageMessagesIs.
  ///
  /// In en, this message translates to:
  /// **'The file with {messages, plural, =1{1 message} other{{messages} messages}} is removed for good.'**
  String theFileWithMessageMessagesIs(num messages);

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recording;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @openInExplorer.
  ///
  /// In en, this message translates to:
  /// **'Open in explorer'**
  String get openInExplorer;

  /// No description provided for @replayToABroker.
  ///
  /// In en, this message translates to:
  /// **'Replay to a broker'**
  String get replayToABroker;

  /// No description provided for @rePublishesTheReceivedMessagesWith.
  ///
  /// In en, this message translates to:
  /// **'Re-publishes the received messages with their original timing to a connected broker (topics, QoS and retain flags are kept). Stops when you leave this screen.'**
  String get rePublishesTheReceivedMessagesWith;

  /// No description provided for @sent2.
  ///
  /// In en, this message translates to:
  /// **'{sent} / {total} sent'**
  String sent2(Object sent, Object total);

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @connectToABrokerFirstTo.
  ///
  /// In en, this message translates to:
  /// **'Connect to a broker first to replay into it.'**
  String get connectToABrokerFirstTo;

  /// No description provided for @replayTo.
  ///
  /// In en, this message translates to:
  /// **'Replay to {name}'**
  String replayTo(Object name);

  /// No description provided for @newResponder.
  ///
  /// In en, this message translates to:
  /// **'New responder'**
  String get newResponder;

  /// No description provided for @noAutoResponders.
  ///
  /// In en, this message translates to:
  /// **'No auto-responders'**
  String get noAutoResponders;

  /// No description provided for @letTheAppPlayADevice.
  ///
  /// In en, this message translates to:
  /// **'Let the app play a device or service while you test: when a matching message arrives, it publishes a reply. For example, answer \"devices/+/get\" with the device\'s state, acknowledge commands, or reply to MQTT 5 requests.'**
  String get letTheAppPlayADevice;

  /// No description provided for @sendReplies.
  ///
  /// In en, this message translates to:
  /// **'Send replies'**
  String get sendReplies;

  /// No description provided for @thisConnectionIsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'This connection is read-only.'**
  String get thisConnectionIsReadOnly;

  /// No description provided for @onlyWhileThisConnectionIsOpen.
  ///
  /// In en, this message translates to:
  /// **'Only while this connection is open.{production, select, yes{ On a production broker this starts out off.} other{}}'**
  String onlyWhileThisConnectionIsOpen(String production);

  /// No description provided for @sendAutomaticReplies.
  ///
  /// In en, this message translates to:
  /// **'Send automatic replies?'**
  String get sendAutomaticReplies;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @repliesOnSent.
  ///
  /// In en, this message translates to:
  /// **'{describe}\nReplies on {replyTopic}{id, plural, =0{} other{ · {id} sent}}'**
  String repliesOnSent(Object describe, Object replyTopic, num id);

  /// No description provided for @theMqtt5ResponseTopic.
  ///
  /// In en, this message translates to:
  /// **'the MQTT 5 response topic'**
  String get theMqtt5ResponseTopic;

  /// No description provided for @editResponder.
  ///
  /// In en, this message translates to:
  /// **'Edit responder'**
  String get editResponder;

  /// No description provided for @eGFakeThermostat.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fake thermostat'**
  String get eGFakeThermostat;

  /// No description provided for @eGCmd.
  ///
  /// In en, this message translates to:
  /// **'e.g. cmd'**
  String get eGCmd;

  /// No description provided for @condition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get condition;

  /// No description provided for @oldStateReplayedWhenSubscribing.
  ///
  /// In en, this message translates to:
  /// **'Old state replayed when subscribing'**
  String get oldStateReplayedWhenSubscribing;

  /// No description provided for @replyTopic.
  ///
  /// In en, this message translates to:
  /// **'Reply topic'**
  String get replyTopic;

  /// No description provided for @emptyTheRequestsMqttResponseTopic.
  ///
  /// In en, this message translates to:
  /// **'Empty: the request\'s MQTT 5 response topic. {value} and {value2} (level N, -1 = last) work here.'**
  String emptyTheRequestsMqttResponseTopic(Object value, Object value2);

  /// No description provided for @replyPayload.
  ///
  /// In en, this message translates to:
  /// **'Reply payload'**
  String get replyPayload;

  /// No description provided for @retainReplies.
  ///
  /// In en, this message translates to:
  /// **'Retain replies'**
  String get retainReplies;

  /// No description provided for @delayBeforeReplyingSeconds.
  ///
  /// In en, this message translates to:
  /// **'Delay before replying (seconds)'**
  String get delayBeforeReplyingSeconds;

  /// No description provided for @to3600.
  ///
  /// In en, this message translates to:
  /// **'0 to 3600'**
  String get to3600;

  /// No description provided for @repliesToTheAppsOwnReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies to the app\'s own replies are ignored, and a rule that fires more than {responderBurstLimit} times a second is paused to stop loops.'**
  String repliesToTheAppsOwnReplies(Object responderBurstLimit);

  /// No description provided for @repeatsUntilStopped.
  ///
  /// In en, this message translates to:
  /// **'repeats until stopped'**
  String get repeatsUntilStopped;

  /// No description provided for @runsOnce.
  ///
  /// In en, this message translates to:
  /// **'runs once'**
  String get runsOnce;

  /// No description provided for @runs.
  ///
  /// In en, this message translates to:
  /// **'runs {n}×'**
  String runs(Object n);

  /// No description provided for @noSequencesYet.
  ///
  /// In en, this message translates to:
  /// **'No sequences yet'**
  String get noSequencesYet;

  /// No description provided for @aSequencePublishesSeveralMessagesWith.
  ///
  /// In en, this message translates to:
  /// **'A sequence publishes several messages with pauses in between, e.g. \"set mode, wait 2 s, trigger, wait 5 s, reset\", for repeatable device tests.'**
  String get aSequencePublishesSeveralMessagesWith;

  /// No description provided for @playing2.
  ///
  /// In en, this message translates to:
  /// **'Playing \"{name}\"'**
  String playing2(Object name);

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {sequenceStep} of {count}{sequenceRound}'**
  String stepOf(Object sequenceStep, Object count, Object sequenceRound);

  /// No description provided for @lastRunStopped.
  ///
  /// In en, this message translates to:
  /// **'Last run stopped'**
  String get lastRunStopped;

  /// No description provided for @stepSteps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}} · {duration} · {s}'**
  String stepSteps(num count, Object duration, Object s);

  /// No description provided for @run.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// No description provided for @run2.
  ///
  /// In en, this message translates to:
  /// **'Run \"{name}\"?'**
  String run2(Object name);

  /// No description provided for @editSequence.
  ///
  /// In en, this message translates to:
  /// **'Edit sequence'**
  String get editSequence;

  /// No description provided for @delete3.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String delete3(Object name);

  /// No description provided for @sequence2.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get sequence2;

  /// No description provided for @untilStopped.
  ///
  /// In en, this message translates to:
  /// **'until stopped'**
  String get untilStopped;

  /// No description provided for @addStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get addStep;

  /// No description provided for @step.
  ///
  /// In en, this message translates to:
  /// **'Step {index}'**
  String step(Object index);

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @thenWaitSeconds.
  ///
  /// In en, this message translates to:
  /// **'Then wait (seconds)'**
  String get thenWaitSeconds;

  /// No description provided for @secondsOrMore.
  ///
  /// In en, this message translates to:
  /// **'Seconds, 0 or more'**
  String get secondsOrMore;

  /// No description provided for @pausedMessagesAreStillBeingReceived.
  ///
  /// In en, this message translates to:
  /// **'Paused. Messages are still being received.'**
  String get pausedMessagesAreStillBeingReceived;

  /// No description provided for @production.
  ///
  /// In en, this message translates to:
  /// **'Production'**
  String get production;

  /// No description provided for @simulated.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get simulated;

  /// No description provided for @newAlertNewAlerts.
  ///
  /// In en, this message translates to:
  /// **'{unseen, plural, =1{1 new alert} other{{unseen} new alerts}}'**
  String newAlertNewAlerts(num unseen);

  /// No description provided for @clearAllData2.
  ///
  /// In en, this message translates to:
  /// **'Clear all data?'**
  String get clearAllData2;

  /// No description provided for @removesTheTopicsMessagesAndStatistics.
  ///
  /// In en, this message translates to:
  /// **'Removes the topics, messages and statistics shown here. Nothing is deleted on the broker. Values it stores come back when you reconnect, others with their next message.'**
  String get removesTheTopicsMessagesAndStatistics;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @savedMessageMessagesFindThemUnder.
  ///
  /// In en, this message translates to:
  /// **'Saved {messages, plural, =1{1 message} other{{messages} messages}}. Find them under Tools, Recordings.'**
  String savedMessageMessagesFindThemUnder(num messages);

  /// No description provided for @writesEveryMessageToAFile.
  ///
  /// In en, this message translates to:
  /// **'Writes every message to a file on this device until you stop (200 MB at most). Payloads are stored as they are, without encryption.'**
  String get writesEveryMessageToAFile;

  /// No description provided for @onlyTopicsMatching.
  ///
  /// In en, this message translates to:
  /// **'Only topics matching'**
  String get onlyTopicsMatching;

  /// No description provided for @couldNotStartRecording.
  ///
  /// In en, this message translates to:
  /// **'Could not start recording: {e}'**
  String couldNotStartRecording(Object e);

  /// No description provided for @recordingMessageMessages.
  ///
  /// In en, this message translates to:
  /// **'Recording {filter}· {messages, plural, =1{1 message} other{{messages} messages}} · {bytes}'**
  String recordingMessageMessages(Object filter, num messages, Object bytes);

  /// No description provided for @recordingWithMessageMessagesNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Recording with {streamLength, plural, =1{1 message} other{{streamLength} messages}}. Not connected.'**
  String recordingWithMessageMessagesNotConnected(num streamLength);

  /// No description provided for @theChangedConnectionSettingsApplyAfter.
  ///
  /// In en, this message translates to:
  /// **'The changed connection settings apply after reconnecting.'**
  String get theChangedConnectionSettingsApplyAfter;

  /// No description provided for @reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnect;

  /// No description provided for @moreMessagesArriveThanThisDevice.
  ///
  /// In en, this message translates to:
  /// **'More messages arrive than this device can process. Values are shown late; fewer subscriptions would help.'**
  String get moreMessagesArriveThanThisDevice;

  /// No description provided for @anotherClientConnectedWithTheClient.
  ///
  /// In en, this message translates to:
  /// **'Another client connected with the client ID \"{connectedClientId}\", so the broker closed this connection.'**
  String anotherClientConnectedWithTheClient(Object connectedClientId);

  /// No description provided for @theBrokerKeepsClosingThisConnection.
  ///
  /// In en, this message translates to:
  /// **'The broker keeps closing this connection right after accepting it. Often another client is using the same client ID, \"{connectedClientId}\".'**
  String theBrokerKeepsClosingThisConnection(Object connectedClientId);

  /// No description provided for @useANewId.
  ///
  /// In en, this message translates to:
  /// **'Use a new ID'**
  String get useANewId;

  /// No description provided for @reconnecting2.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting2;

  /// No description provided for @connectionLostCouldNotConnectTrying.
  ///
  /// In en, this message translates to:
  /// **'{value, select, yes{Connection lost} other{Could not connect}}. Trying again in {secs} s.'**
  String connectionLostCouldNotConnectTrying(String value, Object secs);

  /// No description provided for @couldNotConnect.
  ///
  /// In en, this message translates to:
  /// **'Could not connect'**
  String get couldNotConnect;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @diagnose.
  ///
  /// In en, this message translates to:
  /// **'Diagnose'**
  String get diagnose;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @notConnected2.
  ///
  /// In en, this message translates to:
  /// **'Not connected.'**
  String get notConnected2;

  /// No description provided for @notConnectedShowingTheLastValues.
  ///
  /// In en, this message translates to:
  /// **'Not connected. Showing the last values received.'**
  String get notConnectedShowingTheLastValues;

  /// No description provided for @checkTheUsernameAndPasswordSome.
  ///
  /// In en, this message translates to:
  /// **'. Check the username and password; some brokers also limit which client IDs may connect.'**
  String get checkTheUsernameAndPasswordSome;

  /// No description provided for @tryAnotherClientId.
  ///
  /// In en, this message translates to:
  /// **'. Try another client ID.'**
  String get tryAnotherClientId;

  /// No description provided for @tryTheOtherMqttVersion.
  ///
  /// In en, this message translates to:
  /// **'. Try the other MQTT version.'**
  String get tryTheOtherMqttVersion;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @highlightUpdates.
  ///
  /// In en, this message translates to:
  /// **'Highlight updates'**
  String get highlightUpdates;

  /// No description provided for @flashTopicsInTheTreeWhen.
  ///
  /// In en, this message translates to:
  /// **'Flash topics in the tree when they change'**
  String get flashTopicsInTheTreeWhen;

  /// No description provided for @readableTimestamps.
  ///
  /// In en, this message translates to:
  /// **'Readable timestamps'**
  String get readableTimestamps;

  /// No description provided for @showTheDateNextToNumbers.
  ///
  /// In en, this message translates to:
  /// **'Show the date next to numbers that look like Unix timestamps'**
  String get showTheDateNextToNumbers;

  /// No description provided for @showSysTopics.
  ///
  /// In en, this message translates to:
  /// **'Show \$SYS topics'**
  String get showSysTopics;

  /// No description provided for @brokerStatisticsTopicsInTheTree.
  ///
  /// In en, this message translates to:
  /// **'Broker statistics topics in the tree'**
  String get brokerStatisticsTopicsInTheTree;

  /// No description provided for @defaultPayloadView.
  ///
  /// In en, this message translates to:
  /// **'Default payload view'**
  String get defaultPayloadView;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on'**
  String get keepScreenOn;

  /// No description provided for @whileABrokerSessionIsOpen.
  ///
  /// In en, this message translates to:
  /// **'While a broker session is open'**
  String get whileABrokerSessionIsOpen;

  /// No description provided for @stayConnectedInBackground.
  ///
  /// In en, this message translates to:
  /// **'Stay connected in background'**
  String get stayConnectedInBackground;

  /// No description provided for @keepsReceivingWhileTheAppIs.
  ///
  /// In en, this message translates to:
  /// **'Keeps receiving while the app is in the background, with an ongoing notification. Uses more battery. From Android 15 on, at most 6 hours a day. Ends when you swipe the app away.'**
  String get keepsReceivingWhileTheAppIs;

  /// No description provided for @iosPausesAppsInTheBackground.
  ///
  /// In en, this message translates to:
  /// **'iOS pauses apps in the background, so connections close and reconnect automatically when you return.'**
  String get iosPausesAppsInTheBackground;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @askForFingerprintFaceOrScreen.
  ///
  /// In en, this message translates to:
  /// **'Ask for fingerprint, face or screen lock to open MqttEye. Off by default.'**
  String get askForFingerprintFaceOrScreen;

  /// No description provided for @lockAgainAfter.
  ///
  /// In en, this message translates to:
  /// **'Lock again after'**
  String get lockAgainAfter;

  /// No description provided for @timeInTheBackgroundBeforeIt.
  ///
  /// In en, this message translates to:
  /// **'Time in the background before it locks'**
  String get timeInTheBackgroundBeforeIt;

  /// No description provided for @immediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get immediately;

  /// No description provided for @min3.
  ///
  /// In en, this message translates to:
  /// **'1 min'**
  String get min3;

  /// No description provided for @hideContentInTheAppSwitcher.
  ///
  /// In en, this message translates to:
  /// **'Hide content in the app switcher'**
  String get hideContentInTheAppSwitcher;

  /// No description provided for @showsABlankPageThereScreenshots.
  ///
  /// In en, this message translates to:
  /// **'Shows a blank page there. Screenshots stay possible.'**
  String get showsABlankPageThereScreenshots;

  /// No description provided for @alsoBlocksScreenshotsAndScreenSharing.
  ///
  /// In en, this message translates to:
  /// **'Also blocks screenshots and screen sharing.'**
  String get alsoBlocksScreenshotsAndScreenSharing;

  /// No description provided for @streetImagesInTheMap.
  ///
  /// In en, this message translates to:
  /// **'Street images in the map'**
  String get streetImagesInTheMap;

  /// No description provided for @fromOpenstreetmapOrgWhichSeesThe.
  ///
  /// In en, this message translates to:
  /// **'From openstreetmap.org, which sees the area you look at'**
  String get fromOpenstreetmapOrgWhichSeesThe;

  /// No description provided for @rememberLastValues.
  ///
  /// In en, this message translates to:
  /// **'Remember last values'**
  String get rememberLastValues;

  /// No description provided for @keepsTheLatestValueOfEvery.
  ///
  /// In en, this message translates to:
  /// **'Keeps the latest value of every topic on this device, to show it right after opening the app. Turning this off deletes them.'**
  String get keepsTheLatestValueOfEvery;

  /// No description provided for @memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @historyPerTopic.
  ///
  /// In en, this message translates to:
  /// **'History per topic'**
  String get historyPerTopic;

  /// No description provided for @messagesKeptForHistoryChartsDiffs.
  ///
  /// In en, this message translates to:
  /// **'Messages kept for history, charts & diffs'**
  String get messagesKeptForHistoryChartsDiffs;

  /// No description provided for @dashboardHistory.
  ///
  /// In en, this message translates to:
  /// **'Dashboard history'**
  String get dashboardHistory;

  /// No description provided for @howFarBackValueGaugeAnd.
  ///
  /// In en, this message translates to:
  /// **'How far back value, gauge and chart tiles remember (up to 10,000 points per topic), kept across restarts'**
  String get howFarBackValueGaugeAnd;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'3 days'**
  String get days;

  /// No description provided for @streamBuffer.
  ///
  /// In en, this message translates to:
  /// **'Stream buffer'**
  String get streamBuffer;

  /// No description provided for @messagesKeptInTheLiveStream.
  ///
  /// In en, this message translates to:
  /// **'Messages kept in the live stream'**
  String get messagesKeptInTheLiveStream;

  /// No description provided for @confirmDestructiveActions.
  ///
  /// In en, this message translates to:
  /// **'Confirm destructive actions'**
  String get confirmDestructiveActions;

  /// No description provided for @askBeforeDeletingRetainedMessagesOr.
  ///
  /// In en, this message translates to:
  /// **'Ask before deleting retained messages or clearing data'**
  String get askBeforeDeletingRetainedMessagesOr;

  /// No description provided for @backupAndExport.
  ///
  /// In en, this message translates to:
  /// **'Backup and export'**
  String get backupAndExport;

  /// No description provided for @connectionsDashboardsRulesAndSettingsIn.
  ///
  /// In en, this message translates to:
  /// **'Connections, dashboards, rules and settings in one file; passwords only encrypted with a passphrase'**
  String get connectionsDashboardsRulesAndSettingsIn;

  /// No description provided for @restoreFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreFromBackup;

  /// No description provided for @forExampleOnANewPhone.
  ///
  /// In en, this message translates to:
  /// **'For example on a new phone'**
  String get forExampleOnANewPhone;

  /// No description provided for @exportAllConnections.
  ///
  /// In en, this message translates to:
  /// **'Export all connections'**
  String get exportAllConnections;

  /// No description provided for @copiesJsonToTheClipboardNo.
  ///
  /// In en, this message translates to:
  /// **'Copies JSON to the clipboard (no passwords)'**
  String get copiesJsonToTheClipboardNo;

  /// No description provided for @connectionConnectionsCopied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 connection} other{{count} connections}} copied'**
  String connectionConnectionsCopied(num count);

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @mqttAndOverTcpTlsAnd.
  ///
  /// In en, this message translates to:
  /// **'MQTT 3.1.1 and 5.0 over TCP, TLS and WebSockets. No account, no analytics: the app talks only to the brokers you add, and to openstreetmap.org if you allow map images.'**
  String get mqttAndOverTcpTlsAnd;

  /// No description provided for @nothingStored.
  ///
  /// In en, this message translates to:
  /// **'Nothing stored'**
  String get nothingStored;

  /// No description provided for @onThisDevice.
  ///
  /// In en, this message translates to:
  /// **'{bytes} on this device'**
  String onThisDevice(Object bytes);

  /// No description provided for @delete4.
  ///
  /// In en, this message translates to:
  /// **'Delete {toLowerCase}?'**
  String delete4(Object toLowerCase);

  /// No description provided for @forAllConnectionsThisCannotBe.
  ///
  /// In en, this message translates to:
  /// **'For all connections. This cannot be undone.'**
  String get forAllConnectionsThisCannotBe;

  /// No description provided for @lastValues.
  ///
  /// In en, this message translates to:
  /// **'Last values'**
  String get lastValues;

  /// No description provided for @protocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get protocol;

  /// No description provided for @pingLatency.
  ///
  /// In en, this message translates to:
  /// **'Ping latency'**
  String get pingLatency;

  /// No description provided for @reconnects.
  ///
  /// In en, this message translates to:
  /// **'Reconnects'**
  String get reconnects;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @published.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get published;

  /// No description provided for @retained2.
  ///
  /// In en, this message translates to:
  /// **'Retained'**
  String get retained2;

  /// No description provided for @historyInMemoryOfAtMost.
  ///
  /// In en, this message translates to:
  /// **'History in memory: {historyCost} of at most {maxHistoryCost}.{memoryTrims, select, yes{ The limit was reached, so older messages were dropped. Every topic keeps its latest value.} other{}}'**
  String historyInMemoryOfAtMost(
    Object historyCost,
    Object maxHistoryCost,
    String memoryTrims,
  );

  /// No description provided for @messagesPerSecond.
  ///
  /// In en, this message translates to:
  /// **'Messages per second'**
  String get messagesPerSecond;

  /// No description provided for @sPeakMsgSInLast.
  ///
  /// In en, this message translates to:
  /// **'{round}/s · peak {round2} msg/s in last 60 s'**
  String sPeakMsgSInLast(Object round, Object round2);

  /// No description provided for @busiestTopics.
  ///
  /// In en, this message translates to:
  /// **'Busiest topics'**
  String get busiestTopics;

  /// No description provided for @connectionLog.
  ///
  /// In en, this message translates to:
  /// **'Connection log'**
  String get connectionLog;

  /// No description provided for @noEvents.
  ///
  /// In en, this message translates to:
  /// **'No events'**
  String get noEvents;

  /// No description provided for @seeTheBrokersOwnStatistics.
  ///
  /// In en, this message translates to:
  /// **'See the broker\'s own statistics'**
  String get seeTheBrokersOwnStatistics;

  /// No description provided for @manyBrokersMosquittoEmqxPublishVersion.
  ///
  /// In en, this message translates to:
  /// **'Many brokers (Mosquitto, EMQX…) publish version, uptime, clients and load under \$SYS, which \"#\" does not include.'**
  String get manyBrokersMosquittoEmqxPublishVersion;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @noMessagesMatchTheFilter.
  ///
  /// In en, this message translates to:
  /// **'No messages match the filter'**
  String get noMessagesMatchTheFilter;

  /// No description provided for @messagesAppearHereAsTheyArrive.
  ///
  /// In en, this message translates to:
  /// **'Messages appear here as they arrive, newest first.'**
  String get messagesAppearHereAsTheyArrive;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @newLabel3.
  ///
  /// In en, this message translates to:
  /// **'{newWhileHeld} new'**
  String newLabel3(Object newWhileHeld);

  /// No description provided for @selectAMessageToInspectIt.
  ///
  /// In en, this message translates to:
  /// **'Select a message to inspect it'**
  String get selectAMessageToInspectIt;

  /// No description provided for @olderMessageOlderMessagesLeftThe.
  ///
  /// In en, this message translates to:
  /// **'{dropped2, plural, =1{1 older message} other{{dropped} older messages}} left the stream, which holds {streamLimit} messages or {maxStreamCost}. To keep everything, record to a file.'**
  String olderMessageOlderMessagesLeftThe(
    Object dropped,
    Object streamLimit,
    Object maxStreamCost,
    num dropped2,
  );

  /// No description provided for @publishedOnly.
  ///
  /// In en, this message translates to:
  /// **'published only'**
  String get publishedOnly;

  /// No description provided for @receivedOnly.
  ///
  /// In en, this message translates to:
  /// **'received only'**
  String get receivedOnly;

  /// No description provided for @retainedOnly.
  ///
  /// In en, this message translates to:
  /// **'retained only'**
  String get retainedOnly;

  /// No description provided for @searchingPayloads.
  ///
  /// In en, this message translates to:
  /// **'searching payloads'**
  String get searchingPayloads;

  /// No description provided for @textOrWildcardEGHome.
  ///
  /// In en, this message translates to:
  /// **'Text or wildcard, e.g. home/#'**
  String get textOrWildcardEGHome;

  /// No description provided for @publishedHere.
  ///
  /// In en, this message translates to:
  /// **'Published here'**
  String get publishedHere;

  /// No description provided for @retainedOnly2.
  ///
  /// In en, this message translates to:
  /// **'Retained only'**
  String get retainedOnly2;

  /// No description provided for @searchInPayloads.
  ///
  /// In en, this message translates to:
  /// **'Search in payloads'**
  String get searchInPayloads;

  /// No description provided for @clearStream.
  ///
  /// In en, this message translates to:
  /// **'Clear stream'**
  String get clearStream;

  /// No description provided for @messageMessages.
  ///
  /// In en, this message translates to:
  /// **'{total2, plural, =1{1 message} other{{total} messages}}'**
  String messageMessages(Object total, num total2);

  /// No description provided for @ofMessages.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} messages'**
  String ofMessages(Object shown, Object total);

  /// No description provided for @emptyDeletesTheRetainedMessage.
  ///
  /// In en, this message translates to:
  /// **'(empty: deletes the retained message)'**
  String get emptyDeletesTheRetainedMessage;

  /// No description provided for @editSubscription.
  ///
  /// In en, this message translates to:
  /// **'Edit subscription'**
  String get editSubscription;

  /// No description provided for @matchesOneLevelMatchesAllRemaining.
  ///
  /// In en, this message translates to:
  /// **'+ matches one level, # matches all remaining levels'**
  String get matchesOneLevelMatchesAllRemaining;

  /// No description provided for @maxQos.
  ///
  /// In en, this message translates to:
  /// **'Max QoS'**
  String get maxQos;

  /// No description provided for @noLocal.
  ///
  /// In en, this message translates to:
  /// **'No local'**
  String get noLocal;

  /// No description provided for @dontReceiveMessagesYouPublish.
  ///
  /// In en, this message translates to:
  /// **'Don\'t receive messages you publish'**
  String get dontReceiveMessagesYouPublish;

  /// No description provided for @retainAsPublished.
  ///
  /// In en, this message translates to:
  /// **'Retain as published'**
  String get retainAsPublished;

  /// No description provided for @keepTheOriginalRetainFlag.
  ///
  /// In en, this message translates to:
  /// **'Keep the original retain flag'**
  String get keepTheOriginalRetainFlag;

  /// No description provided for @retainHandling.
  ///
  /// In en, this message translates to:
  /// **'Retain handling'**
  String get retainHandling;

  /// No description provided for @noSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions'**
  String get noSubscriptions;

  /// No description provided for @subscribeToATopicFilterSuch.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to a topic filter such as # to start receiving messages.'**
  String get subscribeToATopicFilterSuch;

  /// No description provided for @receive.
  ///
  /// In en, this message translates to:
  /// **'Receive {filter}'**
  String receive(Object filter);

  /// No description provided for @topicTopics2.
  ///
  /// In en, this message translates to:
  /// **'{matched, plural, =1{1 topic} other{{matched} topics}}'**
  String topicTopics2(num matched);

  /// No description provided for @unsubscribe.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe'**
  String get unsubscribe;

  /// No description provided for @unsubscribedFrom2.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribed from {filter}'**
  String unsubscribedFrom2(Object filter);

  /// No description provided for @receiving.
  ///
  /// In en, this message translates to:
  /// **'Receiving'**
  String get receiving;

  /// No description provided for @waitingForBroker.
  ///
  /// In en, this message translates to:
  /// **'Waiting for broker'**
  String get waitingForBroker;

  /// No description provided for @refusedByBroker.
  ///
  /// In en, this message translates to:
  /// **'Refused by broker'**
  String get refusedByBroker;

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get updated;

  /// No description provided for @matchesOneLevelEverythingBelow.
  ///
  /// In en, this message translates to:
  /// **'+ matches one level, # everything below'**
  String get matchesOneLevelEverythingBelow;

  /// No description provided for @jsonFieldsColumns.
  ///
  /// In en, this message translates to:
  /// **'JSON fields (columns)'**
  String get jsonFieldsColumns;

  /// No description provided for @emptyShowsTheWholePayload.
  ///
  /// In en, this message translates to:
  /// **'Empty shows the whole payload'**
  String get emptyShowsTheWholePayload;

  /// No description provided for @enterAFilterToCompareTopics.
  ///
  /// In en, this message translates to:
  /// **'Enter a filter to compare topics side by side.'**
  String get enterAFilterToCompareTopics;

  /// No description provided for @matchingTopicMatchingTopics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 matching topic} other{{count} matching topics}}'**
  String matchingTopicMatchingTopics(num count);

  /// No description provided for @noMatchingTopicsYet.
  ///
  /// In en, this message translates to:
  /// **'No matching topics yet'**
  String get noMatchingTopicsYet;

  /// No description provided for @editTile.
  ///
  /// In en, this message translates to:
  /// **'Edit tile'**
  String get editTile;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @stateTopic.
  ///
  /// In en, this message translates to:
  /// **'State topic'**
  String get stateTopic;

  /// No description provided for @whereTheCurrentValueIsRead.
  ///
  /// In en, this message translates to:
  /// **'Where the current value is read from'**
  String get whereTheCurrentValueIsRead;

  /// No description provided for @whereCommandsArePublished.
  ///
  /// In en, this message translates to:
  /// **'Where commands are published'**
  String get whereCommandsArePublished;

  /// No description provided for @eGStateOrSensorTemperature.
  ///
  /// In en, this message translates to:
  /// **'e.g. state or sensor.temperature'**
  String get eGStateOrSensorTemperature;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @step2.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get step2;

  /// No description provided for @onPayload.
  ///
  /// In en, this message translates to:
  /// **'On payload'**
  String get onPayload;

  /// No description provided for @offPayload.
  ///
  /// In en, this message translates to:
  /// **'Off payload'**
  String get offPayload;

  /// No description provided for @stateWhenOn.
  ///
  /// In en, this message translates to:
  /// **'State when on'**
  String get stateWhenOn;

  /// No description provided for @sameAsOnPayload.
  ///
  /// In en, this message translates to:
  /// **'Same as on payload'**
  String get sameAsOnPayload;

  /// No description provided for @stateWhenOff.
  ///
  /// In en, this message translates to:
  /// **'State when off'**
  String get stateWhenOff;

  /// No description provided for @sameAsOffPayload.
  ///
  /// In en, this message translates to:
  /// **'Same as off payload'**
  String get sameAsOffPayload;

  /// No description provided for @command.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get command;

  /// No description provided for @commandTopic.
  ///
  /// In en, this message translates to:
  /// **'Command topic'**
  String get commandTopic;

  /// No description provided for @leaveEmptyToPublishToThe.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to publish to the state topic'**
  String get leaveEmptyToPublishToThe;

  /// No description provided for @payloadTemplate.
  ///
  /// In en, this message translates to:
  /// **'Payload template'**
  String get payloadTemplate;

  /// No description provided for @isReplacedEmptySendsTheValue.
  ///
  /// In en, this message translates to:
  /// **'{value} is replaced; empty sends the value as is'**
  String isReplacedEmptySendsTheValue(Object value);

  /// No description provided for @askBeforeSending.
  ///
  /// In en, this message translates to:
  /// **'Ask before sending'**
  String get askBeforeSending;

  /// No description provided for @forThingsLikeDoorsLocksOr.
  ///
  /// In en, this message translates to:
  /// **'For things like doors, locks or pumps, where a mistaken tap matters'**
  String get forThingsLikeDoorsLocksOr;

  /// No description provided for @look.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get look;

  /// No description provided for @fullWidth.
  ///
  /// In en, this message translates to:
  /// **'Full width'**
  String get fullWidth;

  /// No description provided for @conversion.
  ///
  /// In en, this message translates to:
  /// **'Conversion'**
  String get conversion;

  /// No description provided for @shownValueReportedMultiplyAddFor.
  ///
  /// In en, this message translates to:
  /// **'Shown value = reported × multiply + add. For raw readings, other units or percentages.'**
  String get shownValueReportedMultiplyAddFor;

  /// No description provided for @multiply.
  ///
  /// In en, this message translates to:
  /// **'Multiply'**
  String get multiply;

  /// No description provided for @decimals.
  ///
  /// In en, this message translates to:
  /// **'Decimals'**
  String get decimals;

  /// No description provided for @cToF.
  ///
  /// In en, this message translates to:
  /// **'°C to °F'**
  String get cToF;

  /// No description provided for @fToC.
  ///
  /// In en, this message translates to:
  /// **'°F to °C'**
  String get fToC;

  /// No description provided for @to2.
  ///
  /// In en, this message translates to:
  /// **'0–1 to %'**
  String get to2;

  /// No description provided for @noConversion.
  ///
  /// In en, this message translates to:
  /// **'No conversion'**
  String get noConversion;

  /// No description provided for @newLabel4.
  ///
  /// In en, this message translates to:
  /// **'{unseenAlerts} new'**
  String newLabel4(Object unseenAlerts);

  /// No description provided for @topicTopicsFailing.
  ///
  /// In en, this message translates to:
  /// **'{failing, plural, =1{1 topic} other{{failing} topics}} failing'**
  String topicTopicsFailing(num failing);

  /// No description provided for @messageMessages2.
  ///
  /// In en, this message translates to:
  /// **'{messages, plural, =1{1 message} other{{messages} messages}}, {bytes}'**
  String messageMessages2(num messages, Object bytes);

  /// No description provided for @messagesJsonOrCsv.
  ///
  /// In en, this message translates to:
  /// **'{streamLength} messages, JSON or CSV'**
  String messagesJsonOrCsv(Object streamLength);

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running \"{name}\"'**
  String running(Object name);

  /// No description provided for @pausedReady.
  ///
  /// In en, this message translates to:
  /// **'Paused, {responders} ready'**
  String pausedReady(Object responders);

  /// No description provided for @refusedByTheBroker.
  ///
  /// In en, this message translates to:
  /// **'{refused} refused by the broker'**
  String refusedByTheBroker(Object refused);

  /// No description provided for @noMessagesToExport.
  ///
  /// In en, this message translates to:
  /// **'No messages to export'**
  String get noMessagesToExport;

  /// No description provided for @olderMessagesAreNoLongerIn.
  ///
  /// In en, this message translates to:
  /// **'{streamDropped} older messages are no longer in memory and are not included.'**
  String olderMessagesAreNoLongerIn(Object streamDropped);

  /// No description provided for @publishToThisTopic.
  ///
  /// In en, this message translates to:
  /// **'Publish to this topic'**
  String get publishToThisTopic;

  /// No description provided for @history2.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history2;

  /// No description provided for @diff.
  ///
  /// In en, this message translates to:
  /// **'Diff'**
  String get diff;

  /// No description provided for @notSelectSinceNoNewMessages.
  ///
  /// In en, this message translates to:
  /// **'Not connected{offlineSince, select, none{} other{ since {offlineSince}}}. No new messages can arrive.'**
  String notSelectSinceNoNewMessages(String offlineSince);

  /// No description provided for @pausedAtNewer.
  ///
  /// In en, this message translates to:
  /// **'Paused at {timestamp}{node, plural, =0{} other{, {node} newer}}'**
  String pausedAtNewer(Object timestamp, num node);

  /// No description provided for @fails.
  ///
  /// In en, this message translates to:
  /// **'Fails \"{displayName}\": {join}'**
  String fails(Object displayName, Object join);

  /// No description provided for @noValue.
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get noValue;

  /// No description provided for @theRetainedMessageWasDeletedFrom.
  ///
  /// In en, this message translates to:
  /// **'The retained message was deleted from the broker.'**
  String get theRetainedMessageWasDeletedFrom;

  /// No description provided for @theDataWasClearedInThis.
  ///
  /// In en, this message translates to:
  /// **'The data was cleared in this app. The topic shows again when a message arrives.'**
  String get theDataWasClearedInThis;

  /// No description provided for @nothingWasReceivedOnThisTopic.
  ///
  /// In en, this message translates to:
  /// **'Nothing was received on this topic itself, only below it.'**
  String get nothingWasReceivedOnThisTopic;

  /// No description provided for @showInStream.
  ///
  /// In en, this message translates to:
  /// **'Show in Stream'**
  String get showInStream;

  /// No description provided for @removeFromDashboard.
  ///
  /// In en, this message translates to:
  /// **'Remove from dashboard'**
  String get removeFromDashboard;

  /// No description provided for @designADashboardTile.
  ///
  /// In en, this message translates to:
  /// **'Design a dashboard tile…'**
  String get designADashboardTile;

  /// No description provided for @createAlert.
  ///
  /// In en, this message translates to:
  /// **'Create alert…'**
  String get createAlert;

  /// No description provided for @createDecoder.
  ///
  /// In en, this message translates to:
  /// **'Create decoder…'**
  String get createDecoder;

  /// No description provided for @friendlyName.
  ///
  /// In en, this message translates to:
  /// **'Friendly name…'**
  String get friendlyName;

  /// No description provided for @exportHistory.
  ///
  /// In en, this message translates to:
  /// **'Export history…'**
  String get exportHistory;

  /// No description provided for @requestSparkplugRebirth.
  ///
  /// In en, this message translates to:
  /// **'Request Sparkplug rebirth'**
  String get requestSparkplugRebirth;

  /// No description provided for @deleteRetainedMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete retained message'**
  String get deleteRetainedMessage;

  /// No description provided for @holdTwoMessagesToCompareThem.
  ///
  /// In en, this message translates to:
  /// **'Hold two messages to compare them.'**
  String get holdTwoMessagesToCompareThem;

  /// No description provided for @nowPickTheSecondOne.
  ///
  /// In en, this message translates to:
  /// **'Now pick the second one.'**
  String get nowPickTheSecondOne;

  /// No description provided for @twoPickedTheDiffTabCompares.
  ///
  /// In en, this message translates to:
  /// **'Two picked. The Diff tab compares them.'**
  String get twoPickedTheDiffTabCompares;

  /// No description provided for @olderMessagesAreNoLongerIn2.
  ///
  /// In en, this message translates to:
  /// **'{gone} older messages are no longer in memory. Settings has the limit per topic.'**
  String olderMessagesAreNoLongerIn2(Object gone);

  /// No description provided for @thatIsEverythingReceivedSinceConnecting.
  ///
  /// In en, this message translates to:
  /// **'That is everything received since connecting.'**
  String get thatIsEverythingReceivedSinceConnecting;

  /// No description provided for @fromAnEarlierSession.
  ///
  /// In en, this message translates to:
  /// **'From an earlier session'**
  String get fromAnEarlierSession;

  /// No description provided for @nothingToCompareYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing to compare yet'**
  String get nothingToCompareYet;

  /// No description provided for @theDiffAppearsOnceThisTopic.
  ///
  /// In en, this message translates to:
  /// **'The diff appears once this topic has received at least two messages.'**
  String get theDiffAppearsOnceThisTopic;

  /// No description provided for @toApart.
  ///
  /// In en, this message translates to:
  /// **'{timestamp} to {timestamp2}, {timestamp3} apart'**
  String toApart(Object timestamp, Object timestamp2, Object timestamp3);

  /// No description provided for @latestTwo.
  ///
  /// In en, this message translates to:
  /// **'Latest two'**
  String get latestTwo;

  /// No description provided for @sameAsBefore.
  ///
  /// In en, this message translates to:
  /// **'Same as before'**
  String get sameAsBefore;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'{path} removed'**
  String removed(Object path);

  /// No description provided for @wasNow.
  ///
  /// In en, this message translates to:
  /// **'{path} was {before}, now {after}'**
  String wasNow(Object path, Object before, Object after);

  /// No description provided for @more2.
  ///
  /// In en, this message translates to:
  /// **', {more} more'**
  String more2(Object more);

  /// No description provided for @chartThisField.
  ///
  /// In en, this message translates to:
  /// **'Chart this field'**
  String get chartThisField;

  /// No description provided for @sameAsTheMessageBefore.
  ///
  /// In en, this message translates to:
  /// **'Same as the message before.'**
  String get sameAsTheMessageBefore;

  /// No description provided for @before2.
  ///
  /// In en, this message translates to:
  /// **'Before: {maxLength}{changed}'**
  String before2(Object maxLength, Object changed);

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @timing.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get timing;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @ago3.
  ///
  /// In en, this message translates to:
  /// **'{age} ago'**
  String ago3(Object age);

  /// No description provided for @savedFromAnEarlierSessionNothing.
  ///
  /// In en, this message translates to:
  /// **'Saved from an earlier session, {ago}. Nothing received since.'**
  String savedFromAnEarlierSessionNothing(Object ago);

  /// No description provided for @publishedFromThisApp.
  ///
  /// In en, this message translates to:
  /// **'Published from this app {ago}'**
  String publishedFromThisApp(Object ago);

  /// No description provided for @storedByTheBrokerDeliveredWhen.
  ///
  /// In en, this message translates to:
  /// **'Stored by the broker, delivered {ago}. When it was published is not known.'**
  String storedByTheBrokerDeliveredWhen(Object ago);

  /// No description provided for @receivedMessagesUsuallyComeEverySo.
  ///
  /// In en, this message translates to:
  /// **'Received {ago}, longer ago than usual (every {usual}).'**
  String receivedMessagesUsuallyComeEverySo(Object ago, Object usual);

  /// No description provided for @receivedUsuallyEvery.
  ///
  /// In en, this message translates to:
  /// **'Received {ago}{usual, select, none{} other{, usually every {usual}}}'**
  String receivedUsuallyEvery(Object ago, String usual);

  /// No description provided for @usualInterval.
  ///
  /// In en, this message translates to:
  /// **'Usual interval'**
  String get usualInterval;

  /// No description provided for @shortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get shortest;

  /// No description provided for @longest.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get longest;

  /// No description provided for @basedOn.
  ///
  /// In en, this message translates to:
  /// **'Based on'**
  String get basedOn;

  /// No description provided for @theLastLiveMessages.
  ///
  /// In en, this message translates to:
  /// **'the last {count} live messages'**
  String theLastLiveMessages(Object count);

  /// No description provided for @nothingToChart.
  ///
  /// In en, this message translates to:
  /// **'Nothing to chart'**
  String get nothingToChart;

  /// No description provided for @numbersOnOffValuesAndNumeric.
  ///
  /// In en, this message translates to:
  /// **'Numbers, on/off values and numeric fields inside JSON can be charted. This topic has none.'**
  String get numbersOnOffValuesAndNumeric;

  /// No description provided for @field.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get field;

  /// No description provided for @latest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get latest;

  /// No description provided for @lowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get lowest;

  /// No description provided for @highest.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get highest;

  /// No description provided for @average.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get average;

  /// No description provided for @oneValueSoFar.
  ///
  /// In en, this message translates to:
  /// **'One value so far.'**
  String get oneValueSoFar;

  /// No description provided for @selectTheLineBreaksWhereNothing.
  ///
  /// In en, this message translates to:
  /// **'{count} values{gaps, select, yes{. The line breaks where nothing arrived for a while.} other{}}'**
  String selectTheLineBreaksWhereNothing(Object count, String gaps);

  /// No description provided for @holdEachValueUntilTheNext.
  ///
  /// In en, this message translates to:
  /// **'Hold each value until the next'**
  String get holdEachValueUntilTheNext;

  /// No description provided for @forTopicsThatOnlySendChanges.
  ///
  /// In en, this message translates to:
  /// **'For topics that only send changes'**
  String get forTopicsThatOnlySendChanges;

  /// No description provided for @compareWithOtherTopics.
  ///
  /// In en, this message translates to:
  /// **'Compare with other topics'**
  String get compareWithOtherTopics;

  /// No description provided for @selectATopicToSeeIts.
  ///
  /// In en, this message translates to:
  /// **'Select a topic to see its value, history and chart'**
  String get selectATopicToSeeIts;

  /// No description provided for @theBrokerRefusedTheSubscriptionTo.
  ///
  /// In en, this message translates to:
  /// **'The broker refused the subscription to {single}. Topics may be missing.'**
  String theBrokerRefusedTheSubscriptionTo(Object single);

  /// No description provided for @theBrokerRefusedSubscriptionsTopicsMay.
  ///
  /// In en, this message translates to:
  /// **'The broker refused {count} subscriptions. Topics may be missing.'**
  String theBrokerRefusedSubscriptionsTopicsMay(Object count);

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @findATopic.
  ///
  /// In en, this message translates to:
  /// **'Find a topic'**
  String get findATopic;

  /// No description provided for @sortAndExpand.
  ///
  /// In en, this message translates to:
  /// **'Sort and expand'**
  String get sortAndExpand;

  /// No description provided for @expandAll.
  ///
  /// In en, this message translates to:
  /// **'Expand all'**
  String get expandAll;

  /// No description provided for @collapseAll.
  ///
  /// In en, this message translates to:
  /// **'Collapse all'**
  String get collapseAll;

  /// No description provided for @topicLimitReachedMessagesOnOther.
  ///
  /// In en, this message translates to:
  /// **'Topic limit reached ({maxTopics}). {messagesOnIgnoredTopics} messages on other topics are only in the stream. Subscribe to fewer topics to see them here.'**
  String topicLimitReachedMessagesOnOther(
    Object maxTopics,
    Object messagesOnIgnoredTopics,
  );

  /// No description provided for @noTopicsMatch.
  ///
  /// In en, this message translates to:
  /// **'No topics match \"{query}\"'**
  String noTopicsMatch(Object query);

  /// No description provided for @onlyTopicsAndFriendlyNamesAre.
  ///
  /// In en, this message translates to:
  /// **'Only topics and friendly names are searched here.'**
  String get onlyTopicsAndFriendlyNamesAre;

  /// No description provided for @searchPayloadsInStream.
  ///
  /// In en, this message translates to:
  /// **'Search payloads in Stream'**
  String get searchPayloadsInStream;

  /// No description provided for @addASubscriptionToChooseWhich.
  ///
  /// In en, this message translates to:
  /// **'Add a subscription to choose which topics to receive.'**
  String get addASubscriptionToChooseWhich;

  /// No description provided for @subscribedToTopicsAppearAsSoon.
  ///
  /// In en, this message translates to:
  /// **'Subscribed to {filters}. Topics appear as soon as something is published to them.'**
  String subscribedToTopicsAppearAsSoon(Object filters);

  /// No description provided for @connectToTheBrokerToBuild.
  ///
  /// In en, this message translates to:
  /// **'Connect to the broker to build the topic tree.'**
  String get connectToTheBrokerToBuild;

  /// No description provided for @copyValue.
  ///
  /// In en, this message translates to:
  /// **'Copy value'**
  String get copyValue;

  /// No description provided for @valueCopied.
  ///
  /// In en, this message translates to:
  /// **'Value copied'**
  String get valueCopied;

  /// No description provided for @giveItAFriendlyName.
  ///
  /// In en, this message translates to:
  /// **'Give it a friendly name'**
  String get giveItAFriendlyName;

  /// No description provided for @rename2.
  ///
  /// In en, this message translates to:
  /// **'Rename \"{path}\"'**
  String rename2(Object path);

  /// No description provided for @showAsTable.
  ///
  /// In en, this message translates to:
  /// **'Show as table'**
  String get showAsTable;

  /// No description provided for @copyBranchAsJson.
  ///
  /// In en, this message translates to:
  /// **'Copy branch as JSON…'**
  String get copyBranchAsJson;

  /// No description provided for @expandEverythingBelow.
  ///
  /// In en, this message translates to:
  /// **'Expand everything below'**
  String get expandEverythingBelow;

  /// No description provided for @requestRebirthFrom.
  ///
  /// In en, this message translates to:
  /// **'Request rebirth from {e}'**
  String requestRebirthFrom(Object e);

  /// No description provided for @sparkplugNcmdToGroup.
  ///
  /// In en, this message translates to:
  /// **'Sparkplug NCMD to group {g}'**
  String sparkplugNcmdToGroup(Object g);

  /// No description provided for @deleteRetainedBelow.
  ///
  /// In en, this message translates to:
  /// **'Delete {retainedBelow} retained below'**
  String deleteRetainedBelow(Object retainedBelow);

  /// No description provided for @noLongerInMemory.
  ///
  /// In en, this message translates to:
  /// **'(no longer in memory)'**
  String get noLongerInMemory;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapse;

  /// No description provided for @expand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expand;

  /// No description provided for @onDashboard.
  ///
  /// In en, this message translates to:
  /// **'On dashboard'**
  String get onDashboard;

  /// No description provided for @ago4.
  ///
  /// In en, this message translates to:
  /// **'{value} ago'**
  String ago4(Object value);

  /// No description provided for @savedBeforeThisSessionNothingNewer.
  ///
  /// In en, this message translates to:
  /// **'Saved {ago}, before this session. Nothing newer received.'**
  String savedBeforeThisSessionNothingNewer(Object ago);

  /// No description provided for @retainedStoredByTheBrokerAnd.
  ///
  /// In en, this message translates to:
  /// **'Retained: stored by the broker and delivered {ago}. The broker does not say when it was published.'**
  String retainedStoredByTheBrokerAnd(Object ago);

  /// No description provided for @lastMessageTheyUsuallyComeEvery.
  ///
  /// In en, this message translates to:
  /// **'Last message {ago}; they usually come every {usual}.'**
  String lastMessageTheyUsuallyComeEvery(Object ago, Object usual);

  /// No description provided for @received2.
  ///
  /// In en, this message translates to:
  /// **'Received {ago}'**
  String received2(Object ago);

  /// No description provided for @topic2.
  ///
  /// In en, this message translates to:
  /// **'1 topic'**
  String get topic2;

  /// No description provided for @topics.
  ///
  /// In en, this message translates to:
  /// **'{n} topics'**
  String topics(Object n);

  /// No description provided for @mqtteyeIsLocked.
  ///
  /// In en, this message translates to:
  /// **'MqttEye is locked'**
  String get mqtteyeIsLocked;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @publishingAsksForConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Publishing asks for confirmation'**
  String get publishingAsksForConfirmation;

  /// No description provided for @thisAppNeverPublishesOnThis.
  ///
  /// In en, this message translates to:
  /// **'This app never publishes on this connection'**
  String get thisAppNeverPublishesOnThis;

  /// No description provided for @demo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demo;

  /// No description provided for @simulatedOnThisDeviceNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'Simulated on this device, no network'**
  String get simulatedOnThisDeviceNoNetwork;

  /// No description provided for @certificateNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Certificate not checked'**
  String get certificateNotChecked;

  /// No description provided for @anyoneOnTheNetworkCouldImpersonate.
  ///
  /// In en, this message translates to:
  /// **'Anyone on the network could impersonate this broker'**
  String get anyoneOnTheNetworkCouldImpersonate;

  /// No description provided for @qualityOfService.
  ///
  /// In en, this message translates to:
  /// **'Quality of service {qos}'**
  String qualityOfService(Object qos);

  /// No description provided for @deliveredAsARetainedMessageThe.
  ///
  /// In en, this message translates to:
  /// **'Delivered as a retained message: the broker had stored it, so it may be old'**
  String get deliveredAsARetainedMessageThe;

  /// No description provided for @removedFromDashboard.
  ///
  /// In en, this message translates to:
  /// **'Removed from dashboard'**
  String get removedFromDashboard;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @whatYouEnteredHereHasNot.
  ///
  /// In en, this message translates to:
  /// **'What you entered here has not been saved.'**
  String get whatYouEnteredHereHasNot;

  /// No description provided for @requestRebirthFrom2.
  ///
  /// In en, this message translates to:
  /// **'Request rebirth from {edge}?'**
  String requestRebirthFrom2(Object edge);

  /// No description provided for @thisIsACommandToThe.
  ///
  /// In en, this message translates to:
  /// **'This is a command to the device: \"Node Control/Rebirth = true\". It is expected to resend its birth certificates with all metric names and values.'**
  String get thisIsACommandToThe;

  /// No description provided for @sendCommand.
  ///
  /// In en, this message translates to:
  /// **'Send command'**
  String get sendCommand;

  /// No description provided for @rebirthRequestSentToWatchFor.
  ///
  /// In en, this message translates to:
  /// **'Rebirth request sent to {t}. Watch for a new NBIRTH message.'**
  String rebirthRequestSentToWatchFor(Object t);

  /// No description provided for @deleteRetainedMessages.
  ///
  /// In en, this message translates to:
  /// **'Delete {n} retained messages?'**
  String deleteRetainedMessages(Object n);

  /// No description provided for @ifTheBrokerHasStoredA.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{If the broker has stored a message for this topic, it} other{If the broker has stored messages for these topics, they}} will be gone for everyone, and new subscribers get nothing until something is published again.{subtree, select, yes{\n\nThese are the topics known to have one. There may be more: brokers do not mark live messages as stored.} other{}}'**
  String ifTheBrokerHasStoredA(num n, String subtree);

  /// No description provided for @deleteRequestSentTheTopicDisappears.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Delete request sent. The topic disappears} other{{n} delete requests sent. Topics disappear}} once the broker acknowledges.'**
  String deleteRequestSentTheTopicDisappears(num n);

  /// No description provided for @friendlyName2.
  ///
  /// In en, this message translates to:
  /// **'Friendly name'**
  String get friendlyName2;

  /// No description provided for @eGKitchenSensor.
  ///
  /// In en, this message translates to:
  /// **'e.g. Kitchen sensor'**
  String get eGKitchenSensor;

  /// No description provided for @shownInsteadOfInTheTree.
  ///
  /// In en, this message translates to:
  /// **'Shown instead of \"{topic}\" in the tree, stream, charts and alerts. Leave empty to remove.'**
  String shownInsteadOfInTheTree(Object topic);

  /// No description provided for @payloadsAreIdentical.
  ///
  /// In en, this message translates to:
  /// **'Payloads are identical'**
  String get payloadsAreIdentical;

  /// No description provided for @lines.
  ///
  /// In en, this message translates to:
  /// **'+{added}  −{removed} lines'**
  String lines(Object added, Object removed);

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @fold.
  ///
  /// In en, this message translates to:
  /// **'Fold'**
  String get fold;

  /// No description provided for @unfold.
  ///
  /// In en, this message translates to:
  /// **'Unfold'**
  String get unfold;

  /// No description provided for @newLabel5.
  ///
  /// In en, this message translates to:
  /// **'  new'**
  String get newLabel5;

  /// No description provided for @was.
  ///
  /// In en, this message translates to:
  /// **'  was {before}'**
  String was(Object before);

  /// No description provided for @changed4.
  ///
  /// In en, this message translates to:
  /// **'  changed'**
  String get changed4;

  /// No description provided for @wholePayload.
  ///
  /// In en, this message translates to:
  /// **'Whole payload'**
  String get wholePayload;

  /// No description provided for @copyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get copyPath;

  /// No description provided for @pathCopied.
  ///
  /// In en, this message translates to:
  /// **'Path copied'**
  String get pathCopied;

  /// No description provided for @emptyPayload.
  ///
  /// In en, this message translates to:
  /// **'(empty payload)'**
  String get emptyPayload;

  /// No description provided for @text2.
  ///
  /// In en, this message translates to:
  /// **'Decoded{d}'**
  String text2(Object d);

  /// No description provided for @asLabel.
  ///
  /// In en, this message translates to:
  /// **'As {label}'**
  String asLabel(Object label);

  /// No description provided for @doNotWrapLines.
  ///
  /// In en, this message translates to:
  /// **'Do not wrap lines'**
  String get doNotWrapLines;

  /// No description provided for @wrapLines.
  ///
  /// In en, this message translates to:
  /// **'Wrap lines'**
  String get wrapLines;

  /// No description provided for @copyPayload.
  ///
  /// In en, this message translates to:
  /// **'Copy payload'**
  String get copyPayload;

  /// No description provided for @copiedThePartShown.
  ///
  /// In en, this message translates to:
  /// **'Copied the part shown'**
  String get copiedThePartShown;

  /// No description provided for @payloadCopied.
  ///
  /// In en, this message translates to:
  /// **'Payload copied'**
  String get payloadCopied;

  /// No description provided for @asATimestamp.
  ///
  /// In en, this message translates to:
  /// **'As a timestamp: {plainDate} ({dateTime})'**
  String asATimestamp(Object plainDate, Object dateTime);

  /// No description provided for @showingTheFirstExportTheMessage.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {renderLimit}. Export the message to get all of it.'**
  String showingTheFirstExportTheMessage(Object renderLimit);

  /// No description provided for @direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get direction;

  /// No description provided for @publishedFromThisApp2.
  ///
  /// In en, this message translates to:
  /// **'Published from this app'**
  String get publishedFromThisApp2;

  /// No description provided for @delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get delivery;

  /// No description provided for @yesTheBrokerWasAskedTo.
  ///
  /// In en, this message translates to:
  /// **'Yes, the broker was asked to keep it'**
  String get yesTheBrokerWasAskedTo;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @yesItMayHaveBeenPublished.
  ///
  /// In en, this message translates to:
  /// **'Yes, it may have been published long before it arrived'**
  String get yesItMayHaveBeenPublished;

  /// No description provided for @notMarkedBrokersLeaveTheMark.
  ///
  /// In en, this message translates to:
  /// **'Not marked. Brokers leave the mark out for live messages.'**
  String get notMarkedBrokersLeaveTheMark;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @messageExpiry.
  ///
  /// In en, this message translates to:
  /// **'Message expiry'**
  String get messageExpiry;

  /// No description provided for @payloadFormat.
  ///
  /// In en, this message translates to:
  /// **'Payload format'**
  String get payloadFormat;

  /// No description provided for @couldNotDecodeThisImage.
  ///
  /// In en, this message translates to:
  /// **'Could not decode this {format} image'**
  String couldNotDecodeThisImage(Object format);

  /// No description provided for @imageSentAsBase64TapTo.
  ///
  /// In en, this message translates to:
  /// **'{format} image · {count}{base64, select, yes{ · sent as base64} other{}} · tap to zoom'**
  String imageSentAsBase64TapTo(Object format, Object count, String base64);

  /// No description provided for @thisIsARecordingNotA.
  ///
  /// In en, this message translates to:
  /// **'This is a recording, not a broker'**
  String get thisIsARecordingNotA;

  /// No description provided for @notConnectedNothingWasSent.
  ///
  /// In en, this message translates to:
  /// **'Not connected. Nothing was sent.'**
  String get notConnectedNothingWasSent;

  /// No description provided for @sentWith.
  ///
  /// In en, this message translates to:
  /// **'Sent with'**
  String get sentWith;

  /// No description provided for @qosRetainedTheBrokerKeepsIt.
  ///
  /// In en, this message translates to:
  /// **'QoS {qos}, {retain, select, yes{retained: the broker keeps it for new subscribers} other{not retained}}'**
  String qosRetainedTheBrokerKeepsIt(Object qos, String retain);

  /// No description provided for @keepsPublishingUntilYouStopIt.
  ///
  /// In en, this message translates to:
  /// **'Keeps publishing until you stop it.'**
  String get keepsPublishingUntilYouStopIt;

  /// No description provided for @dontAskForSingleMessagesFor.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask for single messages for 5 minutes'**
  String get dontAskForSingleMessagesFor;

  /// No description provided for @noDeliveryInformationWasRecordedFor.
  ///
  /// In en, this message translates to:
  /// **'No delivery information was recorded for this message.'**
  String get noDeliveryInformationWasRecordedFor;

  /// No description provided for @sent3.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent3;

  /// No description provided for @handedToTheConnectionMqttNever.
  ///
  /// In en, this message translates to:
  /// **'Handed to the connection. MQTT never confirms QoS 0, so whether the broker got it is not known. Use QoS 1 to find out.'**
  String get handedToTheConnectionMqttNever;

  /// No description provided for @sentWithQosTheBrokerHas.
  ///
  /// In en, this message translates to:
  /// **'Sent with QoS {qos}. The broker has not answered yet.'**
  String sentWithQosTheBrokerHas(Object qos);

  /// No description provided for @acknowledgedByBroker.
  ///
  /// In en, this message translates to:
  /// **'Acknowledged by broker'**
  String get acknowledgedByBroker;

  /// No description provided for @theBrokerTookTheSelectAfter.
  ///
  /// In en, this message translates to:
  /// **'The broker took the message{value, select, none{} other{ after {value} ms}}. {noSubscribers, select, yes{It reported that nobody is subscribed to this topic. } other{}}This does not tell whether a device received or acted on it, and brokers may acknowledge messages they then drop.'**
  String theBrokerTookTheSelectAfter(String value, String noSubscribers);

  /// No description provided for @reasonGiven.
  ///
  /// In en, this message translates to:
  /// **'Reason given: {reason}.'**
  String reasonGiven(Object reason);

  /// No description provided for @noAnswerFromBroker.
  ///
  /// In en, this message translates to:
  /// **'No answer from broker'**
  String get noAnswerFromBroker;

  /// No description provided for @noAcknowledgementWithinSTheMessage.
  ///
  /// In en, this message translates to:
  /// **'No acknowledgement within {inSeconds} s. The message may still have arrived.'**
  String noAcknowledgementWithinSTheMessage(Object inSeconds);

  /// No description provided for @outcomeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Outcome unknown'**
  String get outcomeUnknown;

  /// No description provided for @theConnectionEndedBeforeTheBroker.
  ///
  /// In en, this message translates to:
  /// **'The connection ended before the broker answered. The message may or may not have arrived. Check the topic before sending it again.'**
  String get theConnectionEndedBeforeTheBroker;

  /// No description provided for @publishingToProductionWithoutAskingLeft.
  ///
  /// In en, this message translates to:
  /// **'Publishing to production without asking, {value} left'**
  String publishingToProductionWithoutAskingLeft(Object value);

  /// No description provided for @askAgain.
  ///
  /// In en, this message translates to:
  /// **'Ask again'**
  String get askAgain;

  /// No description provided for @automationsArePublishing.
  ///
  /// In en, this message translates to:
  /// **'{count} automations are publishing'**
  String automationsArePublishing(Object count);

  /// No description provided for @stopAll.
  ///
  /// In en, this message translates to:
  /// **'Stop all'**
  String get stopAll;

  /// No description provided for @disconnectFrom.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from {name}?'**
  String disconnectFrom(Object name);

  /// No description provided for @automatedPublishingStops.
  ///
  /// In en, this message translates to:
  /// **'Automated publishing stops.'**
  String get automatedPublishingStops;

  /// No description provided for @messageIsStillWaitingForThe.
  ///
  /// In en, this message translates to:
  /// **'{waiting, plural, =1{1 message is still waiting for the broker; its} other{{waiting} messages are still waiting for the broker; their}} outcome will be unknown.'**
  String messageIsStillWaitingForThe(num waiting);

  /// No description provided for @theRecordingStaysOpenButReceives.
  ///
  /// In en, this message translates to:
  /// **'The recording stays open but receives nothing until you reconnect.'**
  String get theRecordingStaysOpenButReceives;

  /// No description provided for @chartFromToLatestLowestHighest.
  ///
  /// In en, this message translates to:
  /// **'Chart from {time} to {time2}, latest {value}, lowest {first}, highest {first2}'**
  String chartFromToLatestLowestHighest(
    Object time,
    Object time2,
    Object value,
    Object first,
    Object first2,
  );
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ms', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
