import 'dart:collection';
import 'dart:typed_data';

/// Cuts the bytes from the network into complete MQTT packets.
///
/// The client libraries keep everything received in one list, try to parse it
/// again on every arrival and move the rest of the list after every packet.
/// Once traffic arrives faster than that is done, the work grows with the
/// square of the backlog and the app stops responding: 5,000 messages a
/// second froze it for half a minute. Given one whole packet at a time, they
/// have nothing to retry and nothing to move.
class PacketFramer {
  final _later = ListQueue<Uint8List>();
  Uint8List _now = Uint8List(0);
  int _at = 0;
  int _pending = 0;

  /// Bytes received but not handed out yet.
  int get pending => _pending;

  void add(List<int> data) {
    if (data.isEmpty) return;
    _later.add(data is Uint8List ? data : Uint8List.fromList(data));
    _pending += data.length;
  }

  /// The next complete packet, or null until the rest of it has arrived.
  ///
  /// A length that breaks the protocol can't be cut into packets; everything
  /// pending is returned then, for the library to reject.
  Uint8List? next() {
    if (_pending < 2) return null;
    // The length takes up to four bytes after the first.
    _gather(5);
    var length = 0;
    var i = 1;
    while (true) {
      if (_at + i >= _now.length) return null;
      final b = _now[_at + i];
      length |= (b & 0x7f) << (7 * (i - 1));
      i++;
      if (b & 0x80 == 0) break;
      if (i > 4) return _take(_pending);
    }
    return _pending < i + length ? null : _take(i + length);
  }

  Uint8List _take(int n) {
    _gather(n);
    final out = Uint8List.sublistView(_now, _at, _at + n);
    _at += n;
    _pending -= n;
    return out;
  }

  /// Makes [_now] hold the next [n] bytes in one piece, as far as they are
  /// here. Copies only packets that arrived in several pieces.
  void _gather(int n) {
    final have = _now.length - _at;
    if (have >= n || _later.isEmpty) return;
    var size = have;
    final pieces = <Uint8List>[];
    while (size < n && _later.isNotEmpty) {
      final p = _later.removeFirst();
      pieces.add(p);
      size += p.length;
    }
    if (have == 0 && pieces.length == 1) {
      _now = pieces.single;
    } else {
      final joined = Uint8List(size)..setRange(0, have, _now, _at);
      var to = have;
      for (final p in pieces) {
        joined.setRange(to, to + p.length, p);
        to += p.length;
      }
      _now = joined;
    }
    _at = 0;
  }
}
