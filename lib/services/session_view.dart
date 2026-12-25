import 'package:flutter/foundation.dart';

import '../models/mqtt_message.dart';

/// Unsent text in the Publish tab.
class PublishDraft {
  String topic = '';
  String payload = '';
  int encoding = 0;
  int qos = 0;
  bool retain = false;
  String contentType = '';
  String responseTopic = '';
  String correlation = '';
  String expiry = '';
  List<(String, String)> properties = [];

  bool get isEmpty => topic.isEmpty && payload.isEmpty;
}

/// What a workspace was showing, kept in memory with its session so leaving
/// and coming back (or switching brokers) doesn't lose anyone's place.
class SessionView extends ChangeNotifier {
  int _tab = 0;

  /// Selected workspace tab, see `WorkspaceTab`.
  int get tab => _tab;
  set tab(int v) {
    if (v == _tab) return;
    _tab = v;
    notifyListeners();
  }

  /// While set, Topics and Stream show things as they were at this moment.
  /// Messages are still received, recorded and checked.
  DateTime? get pausedAt => _pausedAt;
  DateTime? _pausedAt;

  /// The stream as it was when paused, oldest first.
  List<MqttMessageRecord> pausedStream = const [];

  void pause(Iterable<MqttMessageRecord> stream) {
    pausedStream = stream.toList();
    _pausedAt = DateTime.now();
    notifyListeners();
  }

  void resume() {
    _pausedAt = null;
    pausedStream = const [];
    notifyListeners();
  }

  /// Shows the stream filtered to [topic].
  void showInStream(String topic, int streamTab) {
    streamQuery = topic;
    _tab = streamTab;
    notifyListeners();
  }

  /// Shows stream messages containing [text] in topic or payload.
  void searchPayloads(String text, int streamTab) {
    streamPayloads = true;
    showInStream(text, streamTab);
  }

  /// Text typed into the publish sheet of a topic and not sent.
  final Map<String, PublishDraft> sheetDrafts = {};

  /// Opens the tree at [topic]. The Topics tab clears [reveal] once done.
  void showInTree(String topic, int topicsTab) {
    reveal = topic;
    topicQuery = '';
    _tab = topicsTab;
    notifyListeners();
  }

  String? reveal;

  String topicQuery = '';
  String? selectedTopic;
  double topicScroll = 0;

  String streamQuery = '';
  bool streamIncoming = true;
  bool streamOutgoing = true;
  bool streamRetainedOnly = false;
  bool streamPayloads = false;

  final PublishDraft draft = PublishDraft();
}
