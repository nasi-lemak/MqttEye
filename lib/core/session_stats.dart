/// Rolling traffic statistics for a broker session.
class SessionStats {
  SessionStats({this.windowSeconds = 120})
    : _inBuckets = List<int>.filled(windowSeconds, 0),
      _outBuckets = List<int>.filled(windowSeconds, 0),
      _bytesBuckets = List<int>.filled(windowSeconds, 0);

  /// Number of one-second buckets kept for rate history.
  final int windowSeconds;

  int messagesIn = 0;
  int messagesOut = 0;
  int bytesIn = 0;
  int bytesOut = 0;
  int reconnects = 0;
  int? latencyMs;
  DateTime? connectedAt;
  DateTime? firstMessageAt;
  DateTime? lastMessageAt;

  final List<int> _inBuckets;
  final List<int> _outBuckets;
  final List<int> _bytesBuckets;
  int _lastSecond = 0;

  void recordIncoming(int bytes, DateTime at) {
    messagesIn++;
    bytesIn += bytes;
    firstMessageAt ??= at;
    lastMessageAt = at;
    final i = _advance(at);
    _inBuckets[i]++;
    _bytesBuckets[i] += bytes;
  }

  void recordOutgoing(int bytes, DateTime at) {
    messagesOut++;
    bytesOut += bytes;
    final i = _advance(at);
    _outBuckets[i]++;
  }

  /// Rotates the ring buffer up to [at] and returns the bucket index.
  int _advance(DateTime at) {
    final sec = at.millisecondsSinceEpoch ~/ 1000;
    if (_lastSecond == 0) _lastSecond = sec;
    if (sec > _lastSecond) {
      final gap = sec - _lastSecond;
      final clear = gap >= windowSeconds ? windowSeconds : gap;
      for (var k = 1; k <= clear; k++) {
        final idx = (_lastSecond + k) % windowSeconds;
        _inBuckets[idx] = 0;
        _outBuckets[idx] = 0;
        _bytesBuckets[idx] = 0;
      }
      _lastSecond = sec;
    }
    return sec % windowSeconds;
  }

  List<int> _history(List<int> buckets, int seconds, DateTime now) {
    _advance(now);
    final n = seconds > windowSeconds ? windowSeconds : seconds;
    final nowSec = now.millisecondsSinceEpoch ~/ 1000;
    return List<int>.generate(n, (k) {
      final sec = nowSec - (n - 1 - k);
      return buckets[sec % windowSeconds];
    });
  }

  /// Incoming messages per second for the last [seconds] seconds, oldest
  /// first. The last element is the (partial) current second.
  List<int> incomingHistory(int seconds, DateTime now) =>
      _history(_inBuckets, seconds, now);

  List<int> outgoingHistory(int seconds, DateTime now) =>
      _history(_outBuckets, seconds, now);

  List<int> bytesHistory(int seconds, DateTime now) =>
      _history(_bytesBuckets, seconds, now);

  /// Average incoming messages/second over the last 5 complete seconds.
  double incomingRate(DateTime now) {
    final h = incomingHistory(6, now);
    return h.take(5).fold<int>(0, (a, b) => a + b) / 5.0;
  }

  double bytesRate(DateTime now) {
    final h = bytesHistory(6, now);
    return h.take(5).fold<int>(0, (a, b) => a + b) / 5.0;
  }

  Duration? uptime(DateTime now) =>
      connectedAt == null ? null : now.difference(connectedAt!);

  void reset() {
    messagesIn = 0;
    messagesOut = 0;
    bytesIn = 0;
    bytesOut = 0;
    firstMessageAt = null;
    lastMessageAt = null;
    _inBuckets.fillRange(0, windowSeconds, 0);
    _outBuckets.fillRange(0, windowSeconds, 0);
    _bytesBuckets.fillRange(0, windowSeconds, 0);
  }
}
