import '../l10n/l10n.dart';

/// MQTT topic / topic-filter utilities.
///
/// Implements the matching rules from the MQTT 3.1.1 and 5.0 specs:
/// `+` matches exactly one level, `#` matches any number of trailing levels
/// (including the parent level), and topics starting with `$` are not matched
/// by filters whose first level is a wildcard.
class TopicMatcher {
  TopicMatcher._();

  /// Returns true when [topic] matches the subscription [filter].
  static bool matches(String filter, String topic) {
    if (filter.isEmpty || topic.isEmpty) return false;
    if (filter == topic) return true;

    final f = filter.split('/');
    final t = topic.split('/');

    // $SYS and other $-prefixed topics are not matched by leading wildcards.
    if (t.first.startsWith(r'$') && (f.first == '#' || f.first == '+')) {
      return false;
    }

    for (var i = 0; i < f.length; i++) {
      final level = f[i];
      if (level == '#') return true;
      if (i >= t.length) return false;
      if (level == '+') continue;
      if (level != t[i]) return false;
    }
    return f.length == t.length;
  }

  /// Returns a human readable error when [filter] is not a valid
  /// subscription filter, or null when it is valid.
  static String? validateFilter(String filter) {
    if (filter.isEmpty) return l10n.topicFilterCannotBeEmpty;
    if (filter.contains('\u0000')) return l10n.topicFilterCannotContainNul;
    final levels = filter.split('/');
    for (var i = 0; i < levels.length; i++) {
      final l = levels[i];
      if (l.contains('#')) {
        if (l != '#') return l10n.mustOccupyAnEntireLevel;
        if (i != levels.length - 1) return l10n.mustBeTheLastLevel;
      }
      if (l.contains('+') && l != '+') {
        return l10n.mustOccupyAnEntireLevel2;
      }
    }
    return null;
  }

  /// Returns a human readable error when [topic] is not a valid topic name
  /// for publishing, or null when it is valid.
  static String? validateTopic(String topic) {
    if (topic.isEmpty) return l10n.topicCannotBeEmpty;
    if (topic.contains('+') || topic.contains('#')) {
      return l10n.wildcardsAreNotAllowedWhenPublishing;
    }
    if (topic.contains('\u0000')) return l10n.topicCannotContainNul;
    return null;
  }

  /// True if [filter] contains a wildcard character.
  static bool isWildcard(String filter) =>
      filter.contains('+') || filter.contains('#');
}
