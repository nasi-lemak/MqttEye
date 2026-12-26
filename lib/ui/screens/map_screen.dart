import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/geo.dart';
import '../../core/topic_matcher.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../widgets/value_chart.dart';
import 'topic_detail_screen.dart';
import '../widgets/common.dart';
import '../../l10n/l10n.dart';

/// A topic whose latest payload has a position.
class _Located {
  _Located(this.topic, this.point, this.updated);
  final String topic;
  final GeoPoint point;
  final DateTime updated;
}

/// Plots every topic whose payload carries coordinates (GPS trackers,
/// OwnTracks, fleet telemetry) on an OpenStreetMap map, with the recent
/// track of the selected one.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.session, this.showTiles = true});
  final BrokerSession session;

  /// Off in tests (no network).
  final bool showTiles;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _filter = TextEditingController(text: '#');
  final _map = MapController();
  String? _selected;
  bool _fitted = false;
  Timer? _tick;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _filter.dispose();
    _map.dispose();
    super.dispose();
  }

  List<_Located> _located() {
    final f = _filter.text.trim().isEmpty ? '#' : _filter.text.trim();
    if (TopicMatcher.validateFilter(f) != null) return const [];
    return [
      for (final n in session.tree.allTopics)
        if (TopicMatcher.matches(f, n.path))
          if (n.last!.decoded case final d when d.isJson)
            if (GeoExtract.find(d.json) case final p?)
              _Located(n.path, p, n.last!.timestamp),
    ];
  }

  /// Positions in the selected topic's history, oldest first.
  List<LatLng> _track(String topic) {
    final n = session.tree.find(topic);
    if (n == null) return const [];
    return [
      for (final m in n.history)
        if (m.decoded.isJson)
          if (GeoExtract.find(m.decoded.json) case final p?)
            LatLng(p.lat, p.lon),
    ];
  }

  void _fit(List<_Located> items) {
    if (items.isEmpty) return;
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final i in items) LatLng(i.point.lat, i.point.lon)],
        padding: const EdgeInsets.all(56),
        maxZoom: 16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<AppSettings>();
    final tiles = widget.showTiles && settings.mapImages;
    return Scaffold(
      appBar: AppBar(
        title: BrokerPageTitle(l10n.mapView, session: session),
        actions: [
          IconButton(
            tooltip: l10n.showAll,
            icon: const Icon(Icons.fit_screen_outlined),
            onPressed: () => _fit(_located()),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final items = _located();
          if (!_fitted && items.isNotEmpty) {
            _fitted = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _fit(items);
            });
          }
          final selected = items.where((i) => i.topic == _selected).firstOrNull;
          final track = selected == null
              ? const <LatLng>[]
              : _track(selected.topic);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _filter,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.tabTopics,
                    helperText: l10n.withAPositionLooksForLat(items.length),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() => _fitted = false),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Semantics(
                      label: l10n.mapWithPositions(items.length),
                      child: FlutterMap(
                        mapController: _map,
                        options: MapOptions(
                          initialCenter: const LatLng(20, 0),
                          initialZoom: 2,
                          onTap: (_, _) => setState(() => _selected = null),
                        ),
                        children: [
                          if (tiles)
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'io.mqtteye.mqtteye',
                              tileBuilder: theme.brightness == Brightness.dark
                                  ? darkModeTileBuilder
                                  : null,
                            ),
                          if (track.length >= 2)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: track,
                                  strokeWidth: 3,
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: [
                              for (final (i, it) in items.indexed)
                                Marker(
                                  point: LatLng(it.point.lat, it.point.lon),
                                  width: 140,
                                  height: 52,
                                  alignment: Alignment.topCenter,
                                  child: _Pin(
                                    label:
                                        session.nameOf(it.topic) ??
                                        it.topic.split('/').last,
                                    color:
                                        seriesPalette[i % seriesPalette.length],
                                    selected: it.topic == _selected,
                                    onTap: () =>
                                        setState(() => _selected = it.topic),
                                  ),
                                ),
                            ],
                          ),
                          if (tiles)
                            SimpleAttributionWidget(
                              source: Text(l10n.openstreetmapContributors),
                            ),
                        ],
                      ),
                    ),
                    if (widget.showTiles && !settings.mapImages)
                      Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Card(
                            child: ListTile(
                              title: Text(l10n.showStreets),
                              subtitle: Text(
                                l10n.theImagesComeFromOpenstreetmapOrg,
                              ),
                              trailing: TextButton(
                                onPressed: () => settings.mapImages = true,
                                child: Text(l10n.showLabel),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (items.isEmpty)
                      Center(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(l10n.noTopicsWithCoordinatesYet),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (selected != null)
                Material(
                  elevation: 3,
                  child: SafeArea(
                    top: false,
                    child: ListTile(
                      title: Text(session.label(selected.topic)),
                      subtitle: Text(
                        '${selected.point} · ${Fmt.ago(selected.updated, DateTime.now())}'
                        '${track.length >= 2 ? l10n.trackOfPoints(track.length) : ''}',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TopicDetailScreen(
                              session: session,
                              topic: selected.topic,
                            ),
                          ),
                        ),
                        child: Text(l10n.open),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        // Fixed size on the map, whatever the font size.
        child: MediaQuery.withNoTextScaling(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? color : Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(blurRadius: 2, color: Colors.black26),
                  ],
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              Icon(Icons.location_on, color: color, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}
