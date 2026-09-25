import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/json_path.dart';
import '../../core/topic_matcher.dart';
import '../../core/topic_table.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';
import 'topic_detail_screen.dart';

/// Every topic matching a wildcard filter side by side, e.g. all
/// `sensors/+/temperature` values in one sortable table.
class TableScreen extends StatefulWidget {
  const TableScreen({super.key, required this.session, this.filter = ''});
  final BrokerSession session;
  final String filter;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  late final _filter = TextEditingController(text: widget.filter);
  final _fields = TextEditingController();

  /// -1 key, -2 age, otherwise a field column.
  int _sortColumn = -1;
  bool _ascending = true;
  Timer? _tick;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    // Keeps the "age" column current.
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _filter.dispose();
    _fields.dispose();
    super.dispose();
  }

  void _addField(String f) {
    final current = TopicTable.parseFields(_fields.text);
    if (current.contains(f)) return;
    setState(() => _fields.text = [...current, f].join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filterError = _filter.text.trim().isEmpty
        ? null
        : TopicMatcher.validateFilter(_filter.text.trim());
    return Scaffold(
      appBar: AppBar(title: const Text('Table view')),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final fields = TopicTable.parseFields(_fields.text);
          final rows = TopicTable.build(session.tree, _filter.text, fields);
          final columnCount = fields.isEmpty ? 1 : fields.length;
          final sortCol = _sortColumn >= columnCount ? -1 : _sortColumn;
          TopicTable.sort(rows, sortCol, _ascending);
          final firstJson = rows
              .map((r) => r.last.decoded)
              .where((d) => d.isJson)
              .map((d) => d.json)
              .firstOrNull;
          final suggestions = firstJson == null
              ? const <String>[]
              : JsonPath.scalarPaths(
                  firstJson,
                  limit: 20,
                ).where((p) => !fields.contains(p)).toList();
          final now = DateTime.now();

          final columns = <DataColumn>[
            DataColumn(
              label: const Text('Topic'),
              onSort: (_, asc) => setState(() {
                _sortColumn = -1;
                _ascending = asc;
              }),
            ),
            for (var i = 0; i < (fields.isEmpty ? 1 : fields.length); i++)
              DataColumn(
                label: Text(fields.isEmpty ? 'Value' : fields[i]),
                numeric:
                    rows.isNotEmpty &&
                    rows.every(
                      (r) => r.values[i] == null || r.values[i] is num,
                    ),
                onSort: (_, asc) => setState(() {
                  _sortColumn = i;
                  _ascending = asc;
                }),
              ),
            DataColumn(
              label: const Text('Updated'),
              onSort: (_, asc) => setState(() {
                _sortColumn = -2;
                _ascending = asc;
              }),
            ),
          ];
          final sortIndex = switch (sortCol) {
            -1 => 0,
            -2 => columns.length - 1,
            final i => i + 1,
          };

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TopicField(
                  controller: _filter,
                  topics: () => session.tree.allTopicNames,
                  label: 'Topic filter',
                  hint: 'sensors/+/temperature',
                  helper:
                      filterError ?? '+ matches one level, # everything below',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _fields,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'JSON fields (columns)',
                    hintText: 'temperature, humidity, battery',
                    helperText: 'Empty shows the whole payload',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (suggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final s in suggestions)
                        ActionChip(
                          label: Text(s),
                          avatar: const Icon(Icons.add, size: 16),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _addField(s),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  _filter.text.trim().isEmpty
                      ? 'Enter a filter to compare topics side by side.'
                      : '${rows.length} matching topic${rows.length == 1 ? '' : 's'}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (rows.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    sortColumnIndex: sortIndex,
                    sortAscending: _ascending,
                    showCheckboxColumn: false,
                    columnSpacing: 20,
                    headingRowHeight: 40,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 56,
                    columns: columns,
                    rows: [
                      for (final r in rows)
                        DataRow(
                          onSelectChanged: (_) => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TopicDetailScreen(
                                session: session,
                                topic: r.topic,
                              ),
                            ),
                          ),
                          cells: [
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 220,
                                ),
                                child: Text(
                                  session.nameOf(r.topic) ?? r.key,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(
                                    context,
                                    size: 12.5,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            for (final v in r.values)
                              DataCell(
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 240,
                                  ),
                                  child: Text(
                                    _cell(v),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.mono(context, size: 12.5),
                                  ),
                                ),
                              ),
                            DataCell(
                              Text(
                                Fmt.ago(r.last.timestamp, now),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                )
              else if (_filter.text.trim().isNotEmpty && filterError == null)
                const SizedBox(
                  height: 240,
                  child: EmptyState(
                    icon: Icons.table_rows_outlined,
                    title: 'No matching topics yet',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _cell(Object? v) {
    if (v == null) return '—';
    if (v is double) return Fmt.number(v);
    if (v is Map || v is List) return jsonEncode(v);
    return '$v';
  }
}
