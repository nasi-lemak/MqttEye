import 'dart:convert';

import '../models/dashboard.dart';
import 'topic_tree.dart';
import '../l10n/l10n.dart';

/// One thing a device offers (a sensor, switch, light...), ready to become a
/// dashboard tile.
class DiscoveredEntity {
  DiscoveredEntity({
    required this.key,
    required this.device,
    required this.name,
    required this.kind,
    required this.tile,
  });

  /// Stable identity, used to skip entities already on the dashboard.
  final String key;
  final String device;
  final String name;

  /// e.g. `sensor`, `switch`, `light`.
  final String kind;
  final DashboardTile tile;
}

/// A device and its entities.
class DiscoveredDevice {
  DiscoveredDevice(this.source, this.name, {this.model = ''});

  /// `Home Assistant`, `Zigbee2MQTT` or `Tasmota`.
  final String source;
  final String name;
  final String model;
  final List<DiscoveredEntity> entities = [];

  /// Friendly names this device suggests for its topics.
  final Map<String, String> topicNames = {};
}

/// Reads the device descriptions that Home Assistant MQTT discovery,
/// Zigbee2MQTT and Tasmota publish (usually retained) and turns them into
/// dashboard tiles and friendly topic names.
class Discovery {
  Discovery._();

  /// Subscriptions that bring in the discovery data.
  static const filters = [
    'homeassistant/#',
    'zigbee2mqtt/bridge/devices',
    'tasmota/discovery/#',
  ];

  static List<DiscoveredDevice> scan(TopicTree tree) {
    final devices = <String, DiscoveredDevice>{};
    for (final n in tree.allTopics) {
      final text = n.last?.decoded.text;
      if (text == null || text.isEmpty) continue;
      final path = n.path;
      final parts = path.split('/');
      try {
        if (parts.last == 'config' &&
            (parts.length == 4 || parts.length == 5) &&
            _haComponents.contains(parts[1]) &&
            parts[0] != 'tasmota') {
          _homeAssistant(parts, jsonDecode(text), devices);
        } else if (path.endsWith('/bridge/devices')) {
          _zigbee2mqtt(
            path.substring(0, path.length - '/bridge/devices'.length),
            jsonDecode(text),
            devices,
          );
        } else if (parts.length == 4 &&
            parts[0] == 'tasmota' &&
            parts[1] == 'discovery' &&
            parts[3] == 'config') {
          final sensors = tree
              .find('tasmota/discovery/${parts[2]}/sensors')
              ?.last
              ?.decoded
              .text;
          _tasmota(
            jsonDecode(text),
            sensors == null ? null : jsonDecode(sensors),
            devices,
          );
        }
      } on FormatException {
        // Not JSON; ignore.
      } on TypeError {
        // Unexpected shape; ignore.
      }
    }
    final list = devices.values.where((d) => d.entities.isNotEmpty).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  // Home Assistant ---------------------------------------------------------

  static const _haComponents = {
    'sensor',
    'binary_sensor',
    'switch',
    'light',
    'number',
    'button',
    'fan',
    'select',
    'text',
  };

  /// Long names for the abbreviations HA allows in discovery payloads.
  static const _abbr = {
    'stat_t': 'state_topic',
    'cmd_t': 'command_topic',
    'val_tpl': 'value_template',
    'stat_val_tpl': 'state_value_template',
    'unit_of_meas': 'unit_of_measurement',
    'pl_on': 'payload_on',
    'pl_off': 'payload_off',
    'pl_prs': 'payload_press',
    'stat_on': 'state_on',
    'stat_off': 'state_off',
    'dev': 'device',
    'uniq_id': 'unique_id',
    'obj_id': 'object_id',
    'dev_cla': 'device_class',
    'cmd_tpl': 'command_template',
    'ids': 'identifiers',
    'mf': 'manufacturer',
    'mdl': 'model',
  };

  static Map<String, dynamic> _expand(Map j) {
    final out = <String, dynamic>{};
    final base = j['~'] as String?;
    j.forEach((k, v) {
      final key = _abbr['$k'] ?? '$k';
      if (v is Map) {
        out[key] = _expand(v);
      } else if (v is String && base != null && key.endsWith('_topic')) {
        out[key] = v.startsWith('~')
            ? '$base${v.substring(1)}'
            : v.endsWith('~')
            ? '${v.substring(0, v.length - 1)}$base'
            : v;
      } else {
        out[key] = v;
      }
    });
    return out;
  }

  static void _homeAssistant(
    List<String> parts,
    Object? decoded,
    Map<String, DiscoveredDevice> devices,
  ) {
    if (decoded is! Map) return;
    final j = _expand(decoded);
    final component = parts[1];
    final state = j['state_topic'] as String? ?? '';
    final command = j['command_topic'] as String? ?? '';
    if (state.isEmpty && command.isEmpty) return;

    final dev = j['device'] as Map? ?? const {};
    final ids = dev['identifiers'];
    final deviceKey =
        'ha:${ids is List && ids.isNotEmpty ? ids.first : ids ?? dev['name'] ?? parts[parts.length - 2]}';
    final deviceName = '${dev['name'] ?? j['name'] ?? parts[parts.length - 2]}';
    final device = devices.putIfAbsent(
      deviceKey,
      () => DiscoveredDevice(
        'Home Assistant',
        deviceName,
        model: [
          dev['manufacturer'],
          dev['model'],
        ].whereType<Object>().join(' '),
      ),
    );

    // Entity name: HA uses null/absent to mean "the device itself".
    final rawName = j['name'];
    final name = rawName == null || '$rawName'.isEmpty
        ? _titleCase(parts[parts.length - 2].split('_').last)
        : '$rawName';
    final field = templateField(
      (j['value_template'] ?? j['state_value_template']) as String?,
    );
    final unit = '${j['unit_of_measurement'] ?? ''}';
    final title = name == deviceName || name.startsWith(deviceName)
        ? name
        : '$deviceName $name';

    DashboardTile? tile;
    switch (component) {
      case 'sensor':
      case 'binary_sensor':
      case 'select':
      case 'text':
        if (state.isEmpty) return;
        tile = DashboardTile(
          type: TileType.value,
          title: title,
          topic: state,
          field: field,
          unit: unit,
        );
      case 'switch':
      case 'fan':
        tile = DashboardTile(
          type: TileType.toggle,
          title: title,
          topic: state.isEmpty ? command : state,
          field: field,
          commandTopic: command,
          onPayload: '${j['payload_on'] ?? 'ON'}',
          offPayload: '${j['payload_off'] ?? 'OFF'}',
          stateOn: '${j['state_on'] ?? ''}',
          stateOff: '${j['state_off'] ?? ''}',
        );
      case 'light':
        final json = j['schema'] == 'json';
        tile = DashboardTile(
          type: TileType.toggle,
          title: title,
          topic: state.isEmpty ? command : state,
          field: json ? 'state' : field,
          commandTopic: command,
          onPayload: json ? '{"state": "ON"}' : '${j['payload_on'] ?? 'ON'}',
          offPayload: json
              ? '{"state": "OFF"}'
              : '${j['payload_off'] ?? 'OFF'}',
          stateOn: json ? 'ON' : '',
          stateOff: json ? 'OFF' : '',
        );
      case 'number':
        tile = DashboardTile(
          type: TileType.slider,
          title: title,
          topic: state.isEmpty ? command : state,
          field: field,
          commandTopic: command,
          unit: unit,
          min: (j['min'] as num?)?.toDouble() ?? 0,
          max: (j['max'] as num?)?.toDouble() ?? 100,
          step: (j['step'] as num?)?.toDouble() ?? 1,
        );
      case 'button':
        if (command.isEmpty) return;
        tile = DashboardTile(
          type: TileType.button,
          title: title,
          commandTopic: command,
          payload: '${j['payload_press'] ?? 'PRESS'}',
        );
    }
    if (tile == null) return;
    device.entities.add(
      DiscoveredEntity(
        key: 'ha:${j['unique_id'] ?? parts.join('/')}',
        device: deviceName,
        name: name,
        kind: component,
        tile: tile,
      ),
    );
    if (state.isNotEmpty && !_readable(state)) {
      device.topicNames.putIfAbsent(state, () => deviceName);
    }
  }

  /// JSON path from a HA value template such as `{{ value_json.temp }}`,
  /// `{{ value_json['a'].b | round(1) }}` or `{{ value_json.l[0] }}`.
  static String templateField(String? template) {
    if (template == null) return '';
    final m = RegExp(
      r'''value_json((?:\s*\.\s*[A-Za-z_][\w-]*|\s*\[\s*(?:'[^']*'|"[^"]*"|\d+)\s*\])+)''',
    ).firstMatch(template);
    if (m == null) return '';
    final out = <String>[];
    for (final seg in RegExp(
      r'''\.\s*([A-Za-z_][\w-]*)|\[\s*'([^']*)'\s*\]|\[\s*"([^"]*)"\s*\]|\[\s*(\d+)\s*\]''',
    ).allMatches(m.group(1)!)) {
      final key = seg.group(1) ?? seg.group(2) ?? seg.group(3);
      if (key != null) {
        out.add(out.isEmpty ? key : '.$key');
      } else {
        out.add('[${seg.group(4)}]');
      }
    }
    return out.join();
  }

  // Zigbee2MQTT ------------------------------------------------------------

  static void _zigbee2mqtt(
    String base,
    Object? decoded,
    Map<String, DiscoveredDevice> devices,
  ) {
    if (decoded is! List) return;
    for (final d in decoded.whereType<Map>()) {
      if (d['type'] == 'Coordinator') continue;
      final ieee = '${d['ieee_address'] ?? ''}';
      final friendly = '${d['friendly_name'] ?? ieee}';
      final def = d['definition'] as Map? ?? const {};
      final label = friendly == ieee
          ? '${def['description'] ?? def['model'] ?? l10n.zigbeeDevice}'
          : friendly;
      final device = devices.putIfAbsent(
        'z2m:$ieee',
        () => DiscoveredDevice(
          'Zigbee2MQTT',
          label,
          model: [def['vendor'], def['model']].whereType<Object>().join(' '),
        ),
      );
      final topic = '$base/$friendly';
      if (friendly == ieee) device.topicNames[topic] = label;
      void add(Map e) {
        final property = e['property'] as String?;
        if (property == null) return;
        final access = (e['access'] as num?)?.toInt() ?? 1;
        final settable = access & 2 != 0;
        final published = access & 1 != 0;
        final name = _titleCase('${e['label'] ?? e['name'] ?? property}');
        final title = '$label $name';
        DashboardTile? tile;
        switch (e['type']) {
          case 'binary' when settable:
            final on = e['value_on'];
            final off = e['value_off'];
            tile = DashboardTile(
              type: TileType.toggle,
              title: title,
              topic: topic,
              field: property,
              commandTopic: '$topic/set',
              onPayload: jsonEncode({property: on}),
              offPayload: jsonEncode({property: off}),
              stateOn: '$on',
              stateOff: '$off',
            );
          case 'numeric' when settable && e['value_min'] != null:
            tile = DashboardTile(
              type: TileType.slider,
              title: title,
              topic: topic,
              field: property,
              commandTopic: '$topic/set',
              payload: '{"$property": {{value}}}',
              unit: '${e['unit'] ?? ''}',
              min: (e['value_min'] as num).toDouble(),
              max: (e['value_max'] as num?)?.toDouble() ?? 100,
              step: (e['value_step'] as num?)?.toDouble() ?? 1,
            );
          case 'numeric' || 'binary' || 'enum' when published:
            tile = DashboardTile(
              type: TileType.value,
              title: title,
              topic: topic,
              field: property,
              unit: '${e['unit'] ?? ''}',
            );
        }
        if (tile == null) return;
        device.entities.add(
          DiscoveredEntity(
            key: 'z2m:$ieee:$property',
            device: label,
            name: name,
            kind: '${e['type']}',
            tile: tile,
          ),
        );
      }

      for (final e in (def['exposes'] as List? ?? const []).whereType<Map>()) {
        // Lights and switches group their features.
        final features = e['features'];
        if (features is List) {
          features.whereType<Map>().forEach(add);
        } else {
          add(e);
        }
      }
    }
  }

  // Tasmota ----------------------------------------------------------------

  static void _tasmota(
    Object? config,
    Object? sensors,
    Map<String, DiscoveredDevice> devices,
  ) {
    if (config is! Map) return;
    final t = '${config['t'] ?? ''}';
    if (t.isEmpty) return;
    final name = '${config['dn'] ?? config['hn'] ?? t}';
    final full = '${config['ft'] ?? '%prefix%/%topic%/'}';
    final prefixes = (config['tp'] as List?)?.cast<Object>() ?? const [];
    String topicFor(int prefixIndex, String suffix) {
      final prefix = prefixIndex < prefixes.length
          ? '${prefixes[prefixIndex]}'
          : const ['cmnd', 'stat', 'tele'][prefixIndex];
      return full.replaceAll('%prefix%', prefix).replaceAll('%topic%', t) +
          suffix;
    }

    final device = devices.putIfAbsent(
      'tasmota:${config['mac'] ?? t}',
      () => DiscoveredDevice('Tasmota', name, model: '${config['md'] ?? ''}'),
    );
    for (final p in [0, 1, 2]) {
      final branch = topicFor(p, '');
      device.topicNames[branch.endsWith('/')
              ? branch.substring(0, branch.length - 1)
              : branch] =
          name;
    }

    final relays = (config['rl'] as List?) ?? const [];
    final fn = (config['fn'] as List?) ?? const [];
    final relayCount = relays.where((r) => r == 1).length;
    for (var i = 0; i < relays.length; i++) {
      if (relays[i] != 1) continue;
      final suffix = relayCount == 1 && i == 0 ? 'POWER' : 'POWER${i + 1}';
      final label = i < fn.length && fn[i] != null && '${fn[i]}'.isNotEmpty
          ? '${fn[i]}'
          : relayCount == 1
          ? name
          : '$name ${i + 1}';
      device.entities.add(
        DiscoveredEntity(
          key: 'tasmota:${config['mac']}:$suffix',
          device: name,
          name: label,
          kind: 'relay',
          tile: DashboardTile(
            type: TileType.toggle,
            title: label,
            topic: topicFor(1, suffix),
            commandTopic: topicFor(0, suffix),
          ),
        ),
      );
    }

    final sn = sensors is Map ? sensors['sn'] : null;
    if (sn is Map) {
      sn.forEach((sensor, values) {
        if (values is! Map) return;
        values.forEach((k, v) {
          if (v is! num) return;
          device.entities.add(
            DiscoveredEntity(
              key: 'tasmota:${config['mac']}:$sensor.$k',
              device: name,
              name: '$sensor $k',
              kind: 'sensor',
              tile: DashboardTile(
                type: TileType.value,
                title: '$name $k',
                topic: topicFor(2, 'SENSOR'),
                field: '$sensor.$k',
                unit: _tasmotaUnit('$k', sensors as Map),
              ),
            ),
          );
        });
      });
    }
  }

  static String _tasmotaUnit(String key, Map sensors) {
    final sn = sensors['sn'] as Map;
    return switch (key) {
      'Temperature' => '°${sn['TempUnit'] ?? 'C'}',
      'Humidity' => '%',
      'DewPoint' => '°${sn['TempUnit'] ?? 'C'}',
      'Pressure' => '${sn['PressureUnit'] ?? 'hPa'}',
      'Power' => 'W',
      'Voltage' => 'V',
      'Current' => 'A',
      'Today' || 'Yesterday' || 'Total' => 'kWh',
      _ => '',
    };
  }

  // Helpers ----------------------------------------------------------------

  /// IEEE addresses and MAC-like ids are not readable names.
  static bool _readable(String topic) {
    final last = topic.split('/').last;
    return !RegExp(r'^(0x)?[0-9a-fA-F]{8,}$').hasMatch(last);
  }

  static String _titleCase(String s) => s.isEmpty
      ? s
      : s
            .replaceAll('_', ' ')
            .split(' ')
            .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
            .join(' ');
}
