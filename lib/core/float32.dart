import 'dart:typed_data';

final _single = Float32List(1);

/// The shortest number that is still the same 32-bit value: 60.0002 rather
/// than 60.000198364257812, digits the sender never had.
double shortFloat32(double v) {
  if (!v.isFinite) return v;
  for (var digits = 6; digits < 9; digits++) {
    final short = double.parse(v.toStringAsPrecision(digits));
    _single[0] = short;
    if (_single[0] == v) return short;
  }
  return v;
}
