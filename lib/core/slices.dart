import 'dart:async';

/// Lets the screen draw between two pieces of long work that has to happen in
/// the main isolate.
class Slices {
  static const _length = Duration(milliseconds: 6);
  final _clock = Stopwatch()..start();

  bool get due => _clock.elapsed >= _length;

  /// Returns at once until a slice is used up.
  Future<void> pause() async {
    await Future<void>.delayed(Duration.zero);
    _clock.reset();
  }
}
