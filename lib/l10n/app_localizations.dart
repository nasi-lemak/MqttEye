import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
