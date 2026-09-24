import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/payload_codec.dart';

/// User preferences, persisted with shared_preferences.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    _themeMode =
        ThemeMode.values[(_prefs.getInt('themeMode') ?? 0).clamp(
          0,
          ThemeMode.values.length - 1,
        )];
    _historyPerTopic = _prefs.getInt('historyPerTopic') ?? 200;
    _streamLimit = _prefs.getInt('streamLimit') ?? 5000;
    _highlightUpdates = _prefs.getBool('highlightUpdates') ?? true;
    _confirmDestructive = _prefs.getBool('confirmDestructive') ?? true;
    _defaultFormat =
        PayloadFormat.values[(_prefs.getInt('defaultFormat') ?? 0).clamp(
          0,
          PayloadFormat.values.length - 1,
        )];
    _showSysTopics = _prefs.getBool('showSysTopics') ?? true;
  }

  static Future<AppSettings> load() async =>
      AppSettings(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  late ThemeMode _themeMode;
  late int _historyPerTopic;
  late int _streamLimit;
  late bool _highlightUpdates;
  late bool _confirmDestructive;
  late PayloadFormat _defaultFormat;
  late bool _showSysTopics;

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
}
