import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/epoch.dart';
import '../../core/json_changes.dart';
import '../theme.dart';
import 'common.dart';
import '../../l10n/l10n.dart';

/// An action offered for one field of a JSON payload.
typedef JsonFieldAction = ({
  IconData icon,
  String label,

  /// Only for numbers and booleans.
  bool numeric,
  void Function(String path) run,
});

/// JSON as a foldable tree. Tapping an object or array folds it, tapping a
/// value offers to copy it or its path.
class JsonTree extends StatefulWidget {
  const JsonTree({
    super.key,
    required this.json,
    this.previous,
    this.dates = false,
    this.actions = const [],
  });

  final Object? json;

  /// The payload before this one; fields that differ show their old value.
  final Object? previous;

  /// Show the date next to numbers that look like Unix timestamps.
  final bool dates;
  final List<JsonFieldAction> actions;

  @override
  State<JsonTree> createState() => _JsonTreeState();
}

class _Row {
  _Row(this.path, this.key, this.value, this.depth);
  final String path;

  /// Object key or array index; null for the root.
  final Object? key;
  final Object? value;
  final int depth;

  bool get isContainer => value is Map || value is List;
  int get length => switch (value) {
    final Map m => m.length,
    final List l => l.length,
    _ => 0,
  };
}

class _JsonTreeState extends State<JsonTree> {
  /// Paths folded or unfolded by hand; survives new messages.
  final Map<String, bool> _open = {};
  int _limit = _page;
  static const _page = 300;

  bool _isOpen(_Row r, bool small) =>
      _open[r.path] ?? (small || r.depth < 1 || r.length <= 3 && r.depth < 4);

  static int _count(Object? v, int cap) {
    var n = 0;
    void walk(Object? x) {
      if (n > cap) return;
      n++;
      if (x is Map) x.values.forEach(walk);
      if (x is List) x.forEach(walk);
    }

    walk(v);
    return n;
  }

  List<_Row> _rows() {
    final small = _count(widget.json, 60) <= 60;
    final out = <_Row>[];
    void walk(Object? v, String path, Object? key, int depth) {
      if (out.length > _limit) return;
      final r = _Row(path, key, v, depth);
      out.add(r);
      if (!r.isContainer || !_isOpen(r, small)) return;
      if (v is Map) {
        for (final e in v.entries) {
          walk(e.value, JsonChanges.child(path, '${e.key}'), e.key, depth + 1);
        }
      } else if (v is List) {
        for (var i = 0; i < v.length; i++) {
          walk(v[i], JsonChanges.child(path, i), i, depth + 1);
        }
      }
    }

    walk(widget.json, '', null, 0);
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final changes = widget.previous == null
        ? const <String, JsonChange>{}
        : {
            for (final c in JsonChanges.between(widget.previous, widget.json))
              if (!c.removed) c.path: c,
          };
    final rows = _rows();
    final cut = rows.length > _limit;
    final small = _count(widget.json, 60) <= 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in cut ? rows.take(_limit) : rows)
          _rowView(context, r, _isOpen(r, small), changes),
        if (cut)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _limit += _page * 3),
              child: Text(l10n.showMore),
            ),
          ),
      ],
    );
  }

  Widget _rowView(
    BuildContext context,
    _Row r,
    bool open,
    Map<String, JsonChange> changes,
  ) {
    final theme = Theme.of(context);
    final c = AppTheme.jsonColors(context);
    final mono = AppTheme.mono(context, size: 13.5);
    final change = changes[r.path];
    final v = r.value;
    final date = widget.dates && v is num ? Epoch.tryParse(v) : null;
    final insideFolded =
        r.isContainer &&
        !open &&
        changes.keys.any((p) => p.length > r.path.length && _under(p, r.path));
    return InkWell(
      onTap: r.isContainer
          ? () => setState(() => _open[r.path] = !open)
          : () => _actions(r),
      onLongPress: () => _actions(r),
      child: Padding(
        padding: EdgeInsets.only(
          left: 14.0 * r.depth.clamp(0, 10),
          top: 4,
          bottom: 4,
          right: 4,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 18,
              child: r.isContainer
                  ? Icon(
                      open ? Icons.expand_more : Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                      semanticLabel: open ? l10n.fold : l10n.unfold,
                    )
                  : null,
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: mono,
                  children: [
                    if (r.key != null) ...[
                      TextSpan(
                        text: r.key is int ? '${r.key}' : '${r.key}',
                        style: TextStyle(
                          color: r.key is int ? c.punctuation : c.key,
                        ),
                      ),
                      TextSpan(
                        text: ': ',
                        style: TextStyle(color: c.punctuation),
                      ),
                    ],
                    if (r.isContainer)
                      TextSpan(
                        text: v is Map ? '{${r.length}}' : '[${r.length}]',
                        style: TextStyle(color: c.punctuation),
                      )
                    else
                      _scalar(v, c),
                    if (date != null)
                      TextSpan(
                        text: '  ${Epoch.format(date)}',
                        style: TextStyle(color: c.punctuation),
                      ),
                    if (change != null && !r.isContainer)
                      TextSpan(
                        text: change.before == null
                            ? l10n.newLabel5
                            : l10n.was(_short(change.before)),
                        style: TextStyle(
                          color: context.colors.warning,
                          fontSize: 12,
                        ),
                      )
                    else if (insideFolded)
                      TextSpan(
                        text: l10n.changed4,
                        style: TextStyle(
                          color: context.colors.warning,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _under(String path, String parent) =>
      parent.isEmpty ||
      path.startsWith('$parent.') ||
      path.startsWith('$parent[');

  static String _short(Object? v) {
    final s = v is Map || v is List ? jsonEncode(v) : '$v';
    return s.length > 40 ? '${s.substring(0, 40)}…' : s;
  }

  static TextSpan _scalar(Object? v, JsonColors c) => switch (v) {
    final String s => TextSpan(
      text: s.isEmpty ? '""' : s,
      style: TextStyle(color: c.string),
    ),
    final num n => TextSpan(
      text: '$n',
      style: TextStyle(color: c.number),
    ),
    _ => TextSpan(
      text: '$v',
      style: TextStyle(color: c.literal),
    ),
  };

  Future<void> _actions(_Row r) async {
    final v = r.value;
    final numeric =
        v is num || v is bool || v is String && double.tryParse(v) != null;
    final text = r.isContainer
        ? const JsonEncoder.withIndent('  ').convert(v)
        : '$v';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        ListTile item(IconData icon, String label, VoidCallback run) =>
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.pop(ctx);
                run();
              },
            );
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  r.path.isEmpty ? l10n.wholePayload : r.path,
                  style: AppTheme.mono(ctx, size: 14),
                ),
              ),
              item(
                Icons.copy,
                l10n.copyValue,
                () => copyToClipboard(context, text, what: l10n.valueCopied),
              ),
              if (r.path.isNotEmpty)
                item(
                  Icons.route_outlined,
                  l10n.copyPath,
                  () => copyToClipboard(context, r.path, what: l10n.pathCopied),
                ),
              if (!r.isContainer && JsonChanges.addressable(r.path))
                for (final a in widget.actions)
                  if (!a.numeric || numeric)
                    item(a.icon, a.label, () => a.run(r.path)),
            ],
          ),
        );
      },
    );
  }
}
