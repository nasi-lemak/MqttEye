import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:quick_actions/quick_actions.dart';

import '../models/connection_profile.dart';
import 'profile_store.dart';
import '../l10n/l10n.dart';

/// One home-screen shortcut.
class ShortcutEntry {
  const ShortcutEntry(this.type, this.title, {this.subtitle});
  final String type;
  final String title;
  final String? subtitle;

  @override
  bool operator ==(Object other) =>
      other is ShortcutEntry &&
      other.type == type &&
      other.title == title &&
      other.subtitle == subtitle;

  @override
  int get hashCode => Object.hash(type, title, subtitle);
}

/// The platform side of app shortcuts; replaced in tests.
abstract class ShortcutBackend {
  Future<void> initialize(void Function(String type) onTap);
  Future<void> setItems(List<ShortcutEntry> items);
}

/// Long-press shortcuts on the app icon (Android) / Home Screen quick
/// actions (iOS), backed by the quick_actions plugin.
class QuickActionsBackend implements ShortcutBackend {
  const QuickActionsBackend();

  static const _plugin = QuickActions();

  @override
  Future<void> initialize(void Function(String type) onTap) =>
      _plugin.initialize(onTap);

  @override
  Future<void> setItems(List<ShortcutEntry> items) => _plugin.setShortcutItems([
    for (final e in items)
      ShortcutItem(
        type: e.type,
        localizedTitle: e.title,
        localizedSubtitle: e.subtitle,
        // Android drawable; iOS falls back to its default glyph.
        icon: Platform.isAndroid ? 'ic_shortcut_connection' : null,
      ),
  ]);
}

/// Keeps the app icon shortcuts in sync with the most recently used
/// connections and opens a connection when one is tapped.
class AppShortcuts {
  AppShortcuts(
    this._store, {
    required this.onOpen,
    this.backend = const QuickActionsBackend(),
  });

  final ProfileStore _store;
  final ShortcutBackend backend;

  /// Called with a profile id when its shortcut is tapped.
  final void Function(String profileId) onOpen;

  /// Launchers show about four shortcuts.
  static const maxItems = 4;
  static const _prefix = 'connection:';

  List<ShortcutEntry>? _current;

  /// Most recently connected first; never-used ones keep their list order.
  static List<ConnectionProfile> pick(List<ConnectionProfile> profiles) {
    final indexed = profiles.indexed.toList()
      ..sort((a, b) {
        final ta = a.$2.lastConnected, tb = b.$2.lastConnected;
        if (ta != null && tb != null) return tb.compareTo(ta);
        if (ta != null) return -1;
        if (tb != null) return 1;
        return a.$1.compareTo(b.$1);
      });
    return [for (final (_, p) in indexed.take(maxItems)) p];
  }

  static List<ShortcutEntry> entriesFor(List<ConnectionProfile> profiles) => [
    for (final p in pick(profiles))
      ShortcutEntry(
        '$_prefix${p.id}',
        p.name.isEmpty ? p.host : p.name,
        subtitle: p.dashboard.isEmpty ? p.host : l10n.dashboard(p.host),
      ),
  ];

  Future<void> start() async {
    try {
      await backend.initialize(_handle);
    } catch (e) {
      // Not available on this platform (desktop, tests).
      debugPrint('App shortcuts unavailable: $e');
      return;
    }
    _store.addListener(_sync);
    await _sync();
  }

  void dispose() => _store.removeListener(_sync);

  Future<void> _sync() async {
    final entries = entriesFor(_store.profiles);
    if (listEquals(entries, _current)) return;
    _current = entries;
    try {
      await backend.setItems(entries);
    } catch (e) {
      debugPrint('Could not update app shortcuts: $e');
    }
  }

  void _handle(String type) {
    if (!type.startsWith(_prefix)) return;
    final id = type.substring(_prefix.length);
    if (_store.byId(id) != null) onOpen(id);
  }
}
