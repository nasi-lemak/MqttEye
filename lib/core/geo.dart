/// A position found in a payload.
class GeoPoint {
  const GeoPoint(this.lat, this.lon);
  final double lat;
  final double lon;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';
}

/// Finds coordinates in JSON payloads: `lat`/`lon` (also `lng`, `long`,
/// `latitude`/`longitude`) at any depth (OwnTracks, Traccar, TTN, most GPS
/// trackers) and GeoJSON points.
class GeoExtract {
  GeoExtract._();

  static const _latKeys = {'lat', 'latitude'};
  static const _lonKeys = {'lon', 'lng', 'long', 'longitude'};

  static GeoPoint? find(Object? json, {int depth = 0}) {
    if (depth > 4) return null;
    if (json is Map) {
      final p = _fromMap(json) ?? _fromGeoJson(json);
      if (p != null) return p;
      for (final v in json.values) {
        if (v is Map || v is List) {
          final q = find(v, depth: depth + 1);
          if (q != null) return q;
        }
      }
    } else if (json is List && json.length <= 16) {
      for (final v in json) {
        if (v is Map) {
          final q = find(v, depth: depth + 1);
          if (q != null) return q;
        }
      }
    }
    return null;
  }

  static GeoPoint? _fromMap(Map m) {
    double? lat, lon;
    for (final e in m.entries) {
      final k = '${e.key}'.toLowerCase();
      if (_latKeys.contains(k)) lat = _num(e.value);
      if (_lonKeys.contains(k)) lon = _num(e.value);
    }
    return _valid(lat, lon);
  }

  static GeoPoint? _fromGeoJson(Map m) {
    if (m['type'] != 'Point') return null;
    final c = m['coordinates'];
    if (c is! List || c.length < 2) return null;
    return _valid(_num(c[1]), _num(c[0]));
  }

  static double? _num(Object? v) => switch (v) {
    num n => n.toDouble(),
    String s => double.tryParse(s.trim()),
    _ => null,
  };

  static GeoPoint? _valid(double? lat, double? lon) {
    if (lat == null || lon == null) return null;
    if (lat.isNaN || lon.isNaN) return null;
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;
    // 0,0 is almost always "no fix yet".
    if (lat == 0 && lon == 0) return null;
    return GeoPoint(lat, lon);
  }
}
