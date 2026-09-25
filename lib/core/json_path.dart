/// Tiny path extractor for dashboard tiles and alerts, e.g. `state`,
/// `sensor.temperature`, `values[2]` or `metrics.Line/Speed`.
///
/// Segments are separated by `.`; `[n]` indexes lists. A key that itself
/// contains dots can't be addressed (rare in MQTT payloads).
class JsonPath {
  JsonPath._();

  static final _segment = RegExp(r'([^.\[\]]+)|\[(\d+)\]');

  /// Returns the value at [path] inside [json], or null if absent. An empty
  /// path returns [json] itself.
  static Object? get(Object? json, String path) {
    final p = path.trim();
    if (p.isEmpty) return json;
    Object? cur = json;
    for (final m in _segment.allMatches(p)) {
      if (m.group(2) != null) {
        final i = int.tryParse(m.group(2)!);
        if (i != null && cur is List && i < cur.length) {
          cur = cur[i];
        } else {
          return null;
        }
      } else {
        final key = m.group(1)!;
        if (cur is Map && cur.containsKey(key)) {
          cur = cur[key];
        } else {
          return null;
        }
      }
    }
    return cur;
  }

  /// Paths of all scalar leaves in [json] (for picking a field in the UI).
  static List<String> scalarPaths(Object? json, {int limit = 60}) {
    final out = <String>[];
    void walk(Object? v, String path, int depth) {
      if (out.length >= limit || depth > 8) return;
      if (v is Map) {
        v.forEach(
          (k, val) => walk(val, path.isEmpty ? '$k' : '$path.$k', depth + 1),
        );
      } else if (v is List) {
        for (var i = 0; i < v.length && i < 16; i++) {
          walk(v[i], '$path[$i]', depth + 1);
        }
      } else if (path.isNotEmpty) {
        out.add(path);
      }
    }

    walk(json, '', 0);
    return out;
  }
}
