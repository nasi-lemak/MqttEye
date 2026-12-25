import 'dart:math';

import '../l10n/l10n.dart';

/// One step of a [PublishSequence]: publish a message, then wait.
class SequenceStep {
  SequenceStep({
    this.topic = '',
    this.payload = '',
    this.qos = 0,
    this.retain = false,
    this.waitMs = 1000,
  });

  String topic;

  /// Text payload; `{{placeholders}}` are expanded when sent.
  String payload;
  int qos;
  bool retain;

  /// Pause after this step before the next one.
  int waitMs;

  SequenceStep copy() => SequenceStep.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'topic': topic,
    'payload': payload,
    if (qos != 0) 'qos': qos,
    if (retain) 'retain': true,
    'waitMs': waitMs,
  };

  factory SequenceStep.fromJson(Map<String, dynamic> j) => SequenceStep(
    topic: j['topic'] as String? ?? '',
    payload: j['payload'] as String? ?? '',
    qos: (j['qos'] as num?)?.toInt() ?? 0,
    retain: j['retain'] as bool? ?? false,
    waitMs: (j['waitMs'] as num?)?.toInt() ?? 1000,
  );
}

/// A saved series of publishes with delays, for repeatable device tests
/// ("set mode, wait 2 s, trigger, wait 5 s, reset").
class PublishSequence {
  PublishSequence({
    String? id,
    String? name,
    List<SequenceStep>? steps,
    this.repeat = 1,
  }) : id = id ?? _newId(),
       name = name ?? l10n.newSequence,
       steps = steps ?? [];

  final String id;
  String name;
  List<SequenceStep> steps;

  /// How many times to run the steps; 0 repeats until stopped.
  int repeat;

  Duration get duration =>
      Duration(milliseconds: steps.fold(0, (sum, s) => sum + s.waitMs));

  static final _rand = Random();
  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  PublishSequence copy() => PublishSequence.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'repeat': repeat,
    'steps': steps.map((s) => s.toJson()).toList(),
  };

  factory PublishSequence.fromJson(Map<String, dynamic> j) => PublishSequence(
    id: j['id'] as String?,
    name: j['name'] as String? ?? '',
    repeat: max(0, (j['repeat'] as num?)?.toInt() ?? 1),
    steps: (j['steps'] as List?)
        ?.map((e) => SequenceStep.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
