import 'package:flutter/material.dart';

import '../../core/discovery.dart';
import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Builds dashboard tiles and friendly names from Home Assistant discovery,
/// Zigbee2MQTT and Tasmota device descriptions.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  /// Entity keys the user unticked.
  final _off = <String>{};
  bool _names = true;

  BrokerSession get session => widget.session;

  bool _covered(String filter) => session.profile.subscriptions.any(
    (s) =>
        s.enabled &&
        (s.filter == filter || TopicMatcher.matches(s.filter, filter)),
  );

  void _subscribe() {
    for (final f in Discovery.filters) {
      if (!_covered(f)) session.addSubscription(SubscriptionSpec(filter: f));
    }
    showSnack(
      context,
      'Subscribed; devices appear as their descriptions arrive',
    );
  }

  void _apply(List<DiscoveredDevice> devices) {
    final tiles = [
      for (final d in devices)
        for (final e in d.entities)
          if (!_off.contains(e.key) && !session.hasSimilarTile(e.tile)) e.tile,
    ];
    final names = <String, String>{
      if (_names)
        for (final d in devices)
          if (d.entities.any((e) => !_off.contains(e.key))) ...d.topicNames,
    };
    session.addTilesAndNames(tiles, names);
    Navigator.pop(context);
    showSnack(
      context,
      'Added ${tiles.length} tile${tiles.length == 1 ? '' : 's'}'
      '${names.isEmpty ? '' : ' and ${names.length} name${names.length == 1 ? '' : 's'}'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Set up devices')),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final devices = Discovery.scan(session.tree);
          final missing = Discovery.filters.where((f) => !_covered(f)).toList();
          final selected = [
            for (final d in devices)
              for (final e in d.entities)
                if (!_off.contains(e.key) && !session.hasSimilarTile(e.tile)) e,
          ].length;

          final subscribeCard = missing.isEmpty
              ? null
              : Card(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: ListTile(
                    leading: const Icon(Icons.travel_explore),
                    title: const Text('Listen for device descriptions'),
                    subtitle: Text(
                      'Subscribes to ${missing.join(', ')}',
                      style: AppTheme.mono(context, size: 12),
                    ),
                    trailing: FilledButton(
                      onPressed: session.isConnected ? _subscribe : null,
                      child: const Text('Subscribe'),
                    ),
                  ),
                );

          if (devices.isEmpty) {
            return CenteredList(
              children: [
                ?subscribeCard,
                const SizedBox(
                  height: 360,
                  child: EmptyState(
                    icon: Icons.devices_other,
                    title: 'No device descriptions yet',
                    message:
                        'Home Assistant MQTT discovery (homeassistant/…), '
                        'Zigbee2MQTT (zigbee2mqtt/bridge/devices) and Tasmota '
                        '(tasmota/discovery/…) publish what each device can do. '
                        'Once they arrive, tiles and names for your devices '
                        'can be set up here in one go.',
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              Expanded(
                child: CenteredList(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    ?subscribeCard,
                    SwitchListTile(
                      title: const Text('Name topics after devices'),
                      subtitle: const Text(
                        'e.g. show zigbee2mqtt/0x00158d… as "Kitchen sensor". '
                        'Names you gave yourself are kept.',
                      ),
                      value: _names,
                      onChanged: (v) => setState(() => _names = v),
                    ),
                    for (final d in devices) _deviceCard(context, d),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: MaxWidth(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: selected == 0 && !_names
                          ? null
                          : () => _apply(devices),
                      icon: const Icon(Icons.dashboard_customize_outlined),
                      label: Text(
                        selected == 0
                            ? 'Apply names'
                            : 'Add $selected tile${selected == 1 ? '' : 's'}',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      backgroundColor: theme.colorScheme.surface,
    );
  }

  Widget _deviceCard(BuildContext context, DiscoveredDevice d) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(d.name, style: theme.textTheme.titleMedium),
            subtitle: Text(
              [d.source, if (d.model.isNotEmpty) d.model].join(' · '),
            ),
          ),
          for (final e in d.entities)
            Builder(
              builder: (context) {
                final exists = session.hasSimilarTile(e.tile);
                return CheckboxListTile(
                  dense: true,
                  value: exists || !_off.contains(e.key),
                  onChanged: exists
                      ? null
                      : (v) => setState(
                          () => v! ? _off.remove(e.key) : _off.add(e.key),
                        ),
                  title: Text(e.name),
                  subtitle: Text(
                    exists
                        ? 'Already on the dashboard'
                        : '${e.tile.type.label} · ${e.tile.topic.isEmpty ? e.tile.effectiveCommandTopic : e.tile.topic}'
                              '${e.tile.field.isEmpty ? '' : ' › ${e.tile.field}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
