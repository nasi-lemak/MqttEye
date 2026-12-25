/// A leaf that differs between two JSON documents.
class JsonChange {
  const JsonChange(this.path, this.before, this.after, {this.removed = false});

  /// As in `JsonPath`: `sensor.temp`, `values[0]`.
  final String path;

  /// Null when the field is new (or was null).
  final Object? before;
  final Object? after;
  final bool removed;
}

/// Finds what changed between two decoded JSON payloads.
class JsonChanges {
  JsonChanges._();

  static String child(String path, Object key) {
    final k = '$key';
    if (key is int) return '$path[$key]';
    if (k.isEmpty || k.contains(_special)) return '$path["$k"]';
    return path.isEmpty ? k : '$path.$k';
  }

  static final _special = RegExp(r'[.\[\]"]');

  /// Whether `JsonPath.get` can resolve [path].
  static bool addressable(String path) => !path.contains('"');

  static List<JsonChange> between(Object? a, Object? b, {int limit = 200}) {
    final out = <JsonChange>[];
    void walk(Object? x, Object? y, String path, int depth) {
      if (out.length >= limit || depth > 20) return;
      if (x is Map && y is Map) {
        for (final k in y.keys) {
          walk(x[k], y[k], child(path, '$k'), depth + 1);
        }
        for (final k in x.keys) {
          if (!y.containsKey(k) && out.length < limit) {
            out.add(JsonChange(child(path, '$k'), x[k], null, removed: true));
          }
        }
      } else if (x is List && y is List) {
        for (var i = 0; i < y.length; i++) {
          walk(i < x.length ? x[i] : null, y[i], child(path, i), depth + 1);
        }
        for (var i = y.length; i < x.length && out.length < limit; i++) {
          out.add(JsonChange(child(path, i), x[i], null, removed: true));
        }
      } else if (x is Map || x is List || y is Map || y is List || x != y) {
        out.add(JsonChange(path, x, y));
      }
    }

    walk(a, b, '', 0);
    return out;
  }
}
