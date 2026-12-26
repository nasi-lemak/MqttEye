import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/payload_codec.dart';
import '../core/topic_tree.dart';
import 'screen_privacy.dart';

/// User preferences, persisted with shared_preferences.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    _load();
  }

  /// Preferences carried over by a backup. App lock is left out: it has to
  /// be turned on (and verified) on each phone.
  static const backupKeys = {
    'themeMode',
    'historyPerTopic',
    'streamLimit',
    'highlightUpdates',
    'showDates',
    'chartHistoryHours',
    'confirmDestructive',
    'defaultFormat',
    'showSysTopics',
    'compact',
    'contrast',
    'rememberValues',
    'keepScreenOn',
    'backgroundConnection',
    'treeSort',
    'mapImages',
    'language',
  };

  Map<String, Object> toBackup() => {
    for (final k in backupKeys)
      if (_prefs.get(k) case final Object v) k: v,
  };

  Future<void> restoreBackup(Map<String, dynamic> values) async {
    for (final e in values.entries) {
      if (!backupKeys.contains(e.key)) continue;
      switch (e.value) {
        case bool v:
          await _prefs.setBool(e.key, v);
        case int v:
          await _prefs.setInt(e.key, v);
        case String v:
          await _prefs.setString(e.key, v);
      }
    }
    _load();
    notifyListeners();
  }

  void _load() {
    _themeMode =
        ThemeMode.values[(_prefs.getInt('themeMode') ?? 0).clamp(
          0,
          ThemeMode.values.length - 1,
        )];
    _compact = _prefs.getBool('compact') ?? false;
    _contrast = _prefs.getBool('contrast') ?? false;
    _language = _prefs.getString('language') ?? '';
    _historyPerTopic = _prefs.getInt('historyPerTopic') ?? 1000;
    _streamLimit = _prefs.getInt('streamLimit') ?? 5000;
    _highlightUpdates = _prefs.getBool('highlightUpdates') ?? true;
    _showDates = _prefs.getBool('showDates') ?? true;
    _chartHistoryHours = _prefs.getInt('chartHistoryHours') ?? 24;
    _appLock = _prefs.getBool('appLock') ?? false;
    _appLockGraceSeconds = _prefs.getInt('appLockGraceSeconds') ?? 60;
    _confirmDestructive = _prefs.getBool('confirmDestructive') ?? true;
    _defaultFormat =
        PayloadFormat.values[(_prefs.getInt('defaultFormat') ?? 0).clamp(
          0,
          PayloadFormat.values.length - 1,
        )];
    _showSysTopics = _prefs.getBool('showSysTopics') ?? true;
    _mapImages = _prefs.getBool('mapImages') ?? false;
    _hideContent = _prefs.getBool('hideContent') ?? false;
    _rememberValues = _prefs.getBool('rememberValues') ?? true;
    _keepScreenOn = _prefs.getBool('keepScreenOn') ?? false;
    _backgroundConnection = _prefs.getBool('backgroundConnection') ?? false;
    _treeSort =
        TopicSort.values[(_prefs.getInt('treeSort') ?? 0).clamp(
          0,
          TopicSort.values.length - 1,
        )];
  }

  static Future<AppSettings> load() async =>
      AppSettings(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  late ThemeMode _themeMode;
  late String _language;
  late int _historyPerTopic;
  late int _streamLimit;
  late bool _highlightUpdates;
  late bool _showDates;
  late int _chartHistoryHours;
  late bool _appLock;
  late int _appLockGraceSeconds;

  late bool _contrast;

  /// Lines around fields. Only iOS tells the app about its own setting.
  bool get contrast => _contrast;
  set contrast(bool v) {
    _contrast = v;
    _prefs.setBool('contrast', v);
    notifyListeners();
  }

  late bool _compact;

  /// Lists show one line per entry instead of two.
  bool get compact => _compact;
  set compact(bool v) {
    _compact = v;
    _prefs.setBool('compact', v);
    notifyListeners();
  }

  /// Language code of `appLanguages`; empty follows the system.
  String get language => _language;
  set language(String v) {
    _language = v;
    _prefs.setString('language', v);
    notifyListeners();
  }

  /// Ask for fingerprint/face/screen lock to open the app (off by default).
  bool get appLock => _appLock;
  set appLock(bool v) {
    _appLock = v;
    _prefs.setBool('appLock', v);
    notifyListeners();
  }

  /// How long the app may be in the background before it locks again.
  int get appLockGraceSeconds => _appLockGraceSeconds;
  set appLockGraceSeconds(int v) {
    _appLockGraceSeconds = v;
    _prefs.setInt('appLockGraceSeconds', v);
    notifyListeners();
  }

  /// Hours of history kept (and saved) for dashboard topics; 0 = off.
  int get chartHistoryHours => _chartHistoryHours;
  set chartHistoryHours(int v) {
    _chartHistoryHours = v;
    _prefs.setInt('chartHistoryHours', v);
    notifyListeners();
  }

  Duration get chartHistory => Duration(hours: _chartHistoryHours);

  /// Show the date next to numbers that look like Unix timestamps.
  bool get showDates => _showDates;
  set showDates(bool v) {
    _showDates = v;
    _prefs.setBool('showDates', v);
    notifyListeners();
  }

  late bool _confirmDestructive;
  late PayloadFormat _defaultFormat;
  late bool _showSysTopics;
  late bool _mapImages;
  late bool _hideContent;
  late bool _rememberValues;
  late bool _keepScreenOn;
  late bool _backgroundConnection;
  late TopicSort _treeSort;

  /// Order of topics in the tree.
  TopicSort get treeSort => _treeSort;
  set treeSort(TopicSort v) {
    _treeSort = v;
    _prefs.setInt('treeSort', v.index);
    notifyListeners();
  }

  /// Save the latest value of every topic and show them after a restart.
  bool get rememberValues => _rememberValues;
  set rememberValues(bool v) {
    _rememberValues = v;
    _prefs.setBool('rememberValues', v);
    notifyListeners();
  }

  /// Keep the display on while a session is open (wall-mounted dashboards).
  bool get keepScreenOn => _keepScreenOn;
  set keepScreenOn(bool v) {
    _keepScreenOn = v;
    _prefs.setBool('keepScreenOn', v);
    notifyListeners();
  }

  /// Android: keep connections alive in the background with a foreground
  /// service notification.
  bool get backgroundConnection => _backgroundConnection;
  set backgroundConnection(bool v) {
    _backgroundConnection = v;
    _prefs.setBool('backgroundConnection', v);
    notifyListeners();
  }

  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode v) {
    _themeMode = v;
    _prefs.setInt('themeMode', v.index);
    notifyListeners();
  }

  /// Messages kept per topic for history, charts and diffs.
  int get historyPerTopic => _historyPerTopic;
  set historyPerTopic(int v) {
    _historyPerTopic = v;
    _prefs.setInt('historyPerTopic', v);
    notifyListeners();
  }

  /// Messages kept in the live stream.
  int get streamLimit => _streamLimit;
  set streamLimit(int v) {
    _streamLimit = v;
    _prefs.setInt('streamLimit', v);
    notifyListeners();
  }

  /// Flash tree rows when their topic receives a message.
  bool get highlightUpdates => _highlightUpdates;
  set highlightUpdates(bool v) {
    _highlightUpdates = v;
    _prefs.setBool('highlightUpdates', v);
    notifyListeners();
  }

  /// Ask before deleting retained messages or clearing data.
  bool get confirmDestructive => _confirmDestructive;
  set confirmDestructive(bool v) {
    _confirmDestructive = v;
    _prefs.setBool('confirmDestructive', v);
    notifyListeners();
  }

  PayloadFormat get defaultFormat => _defaultFormat;
  set defaultFormat(PayloadFormat v) {
    _defaultFormat = v;
    _prefs.setInt('defaultFormat', v.index);
    notifyListeners();
  }

  /// Show `$SYS/...` topics in the tree.
  bool get showSysTopics => _showSysTopics;
  set showSysTopics(bool v) {
    _showSysTopics = v;
    _prefs.setBool('showSysTopics', v);
    notifyListeners();
  }

  /// Load street images from openstreetmap.org in the map. Off until the user
  /// agrees, because the server sees which area is looked at.
  bool get mapImages => _mapImages;
  set mapImages(bool v) {
    _mapImages = v;
    _prefs.setBool('mapImages', v);
    notifyListeners();
  }

  /// Hide the app's content in the app switcher (and, on Android, in
  /// screenshots). The native side reads this key as well.
  bool get hideContent => _hideContent;
  set hideContent(bool v) {
    _hideContent = v;
    _prefs.setBool('hideContent', v);
    ScreenPrivacy.apply(v);
    notifyListeners();
  }
}
