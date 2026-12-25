import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/mqtt_message.dart';
import 'broker_session.dart';
import 'mqtt_transport.dart';
import 'recorder.dart';
import '../l10n/l10n.dart';

/// Re-publishes a recording to a connected broker, preserving the original
/// timing (scaled by [speed]).
class ReplayPlayer extends ChangeNotifier {
  ReplayPlayer({required this.file, required this.target});

  final File file;
  final BrokerSession target;

  /// 1 = real time, 10 = ten times faster, 0 = as fast as possible.
  double speed = 1;

  /// Gaps longer than this are shortened so long pauses don't stall replay.
  Duration maxGap = const Duration(seconds: 5);

  int sent = 0;
  int total = 0;
  bool running = false;
  bool paused = false;
  String? error;
  Completer<void>? _resume;
  bool _stop = false;
  bool _disposed = false;

  @override
  void notifyListeners() {
    // The screen may dispose the player while a replay is still unwinding.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// [confirmed]: the user agreed to publish to a production broker.
  Future<void> start({bool confirmed = false}) async {
    if (running) return;
    running = true;
    late final automation = Automation(
      kind: AutomationKind.replay,
      label: l10n.replayingARecording,
      stop: stop,
    );
    _stop = false;
    error = null;
    sent = 0;
    notifyListeners();
    target.addReplay(automation);
    // Agreed to for this connection, not for the next one.
    final connection = target.connection;
    bool gone() => !target.isConnected || target.connection != connection;
    try {
      final messages = await RecordingReader.messages(file)
          .where((m) => !m.outgoing)
          .toList();
      total = messages.length;
      notifyListeners();
      DateTime? prev;
      for (final m in messages) {
        if (paused) {
          _resume = Completer<void>();
          await _resume!.future;
        }
        if (prev != null && speed > 0) {
          var gap = m.timestamp.difference(prev);
          if (gap > maxGap) gap = maxGap;
          final wait = gap * (1 / speed);
          if (wait > Duration.zero) await Future<void>.delayed(wait);
        }
        prev = m.timestamp;
        if (gone()) {
          error = l10n.targetDisconnected;
          break;
        }
        if (_stop) break;
        target.publish(_request(m), confirmed: confirmed);
        sent++;
        if (sent % 20 == 0 || sent == total) notifyListeners();
        if (speed == 0 && sent % 200 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }
    } catch (e) {
      error = '$e';
    } finally {
      if (error != null) {
        target.showNotice(
          l10n.replayStoppedAfterOfMessages(sent, total, error!),
        );
      }
      target.removeReplay(automation);
      running = false;
      paused = false;
      notifyListeners();
    }
  }

  static PublishRequest _request(MqttMessageRecord m) => PublishRequest(
    topic: m.topic,
    payload: m.payload,
    qos: m.qos,
    retain: m.retain,
    userProperties: m.userProperties,
    contentType: m.contentType,
  );

  void pause() {
    paused = true;
    notifyListeners();
  }

  void resume() {
    paused = false;
    _resume?.complete();
    _resume = null;
    notifyListeners();
  }

  void stop() {
    _stop = true;
    if (paused) resume();
  }
}
