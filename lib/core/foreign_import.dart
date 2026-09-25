import 'dart:convert';
import 'dart:typed_data';

import '../models/connection_profile.dart';
import 'cert_files.dart';

/// Connections read from another MQTT client's configuration.
class ForeignImport {
  ForeignImport(this.source, this.profiles, [List<String>? notes])
    : notes = notes ?? [];

  /// Human readable name of the tool the data came from.
  final String source;
  final List<ConnectionProfile> profiles;

  /// Things the user should know, e.g. certificates that could not be
  /// imported.
  final List<String> notes;

  /// Recognises MQTT Explorer settings and MQTTX exports in [decoded] JSON.
  /// Returns null when the data is in neither format.
  static ForeignImport? tryParse(Object? decoded) {
    // MQTT Explorer keeps its connections in settings.json under
    // "ConnectionManager_connections", as a map of id → options.
    if (decoded is Map && decoded['ConnectionManager_connections'] is Map) {
      return _mqttExplorer(
        (decoded['ConnectionManager_connections'] as Map).values,
      );
    }
    final items = switch (decoded) {
      List l => l,
      Map m when m['connections'] is List => m['connections'] as List,
      Map m when m['connections'] is Map => (m['connections'] as Map).values,
      Map m => [m],
      _ => const [],
    };
    final maps = items.whereType<Map>().toList();
    if (maps.isEmpty) return null;
    if (maps.every(_isMqttx)) return _mqttx(maps);
    if (maps.every(_isMqttExplorer)) return _mqttExplorer(maps);
    return null;
  }

  static bool _isMqttx(Map m) =>
      m.containsKey('host') &&
      (m.containsKey('mqttVersion') ||
          m.containsKey('clientIdWithTime') ||
          (m.containsKey('ssl') && m.containsKey('certType')));

  static bool _isMqttExplorer(Map m) =>
      m.containsKey('host') &&
      (m.containsKey('encryption') || m.containsKey('certValidation'));

  // MQTT Explorer ----------------------------------------------------------

  static ForeignImport _mqttExplorer(Iterable<Object?> items) {
    final notes = <String>[];
    final out = <ConnectionProfile>[];
    for (final item in items.whereType<Map>()) {
      final j = item.cast<String, Object?>();
      final ws = j['protocol'] == 'ws';
      final tls = j['encryption'] == true;
      final name = _str(j['name']).isEmpty ? _str(j['host']) : _str(j['name']);
      final p = ConnectionProfile(
        name: name,
        host: _str(j['host']),
        port: _int(j['port']) ?? (tls ? 8883 : 1883),
        protocol: ws
            ? (tls ? MqttProtocol.wss : MqttProtocol.ws)
            : (tls ? MqttProtocol.tls : MqttProtocol.tcp),
        wsPath: _path(j['basePath'], fallback: '/'),
        clientId: _str(j['clientId']).isEmpty ? null : _str(j['clientId']),
        username: _str(j['username']),
        password: _str(j['password']),
        allowUntrusted: tls && j['certValidation'] == false,
        subscriptions: [
          for (final s in (j['subscriptions'] as List?) ?? const [])
            if (s is String)
              SubscriptionSpec(filter: s)
            else if (s is Map && _str(s['topic']).isNotEmpty)
              SubscriptionSpec(
                filter: _str(s['topic']),
                qos: (_int(s['qos']) ?? 0).clamp(0, 2),
              ),
        ],
      );
      // Certificates are embedded as {name, data: base64}.
      final problems = <String>[];
      final ca = _embeddedCert(j['selfSignedCertificate'], problems);
      if (ca != null) p.caCertPem = ca.certificatesPem;
      final cert = _embeddedCert(j['clientCertificate'], problems);
      if (cert != null) {
        p.clientCertPem = cert.certificatesPem;
        if (cert.pkcs12 != null) p.clientP12 = base64Encode(cert.pkcs12!);
      }
      final key = _embeddedCert(j['clientKey'], problems);
      if (key != null) p.clientKeyPem = key.privateKeyPem;
      for (final what in problems) {
        notes.add('$name: could not read $what, load it again in the editor.');
      }
      if (p.subscriptions.isEmpty) {
        p.subscriptions.add(SubscriptionSpec(filter: '#'));
      }
      out.add(p);
    }
    return ForeignImport('MQTT Explorer', out, notes);
  }

  static CertFileContents? _embeddedCert(Object? v, List<String> problems) {
    if (v is! Map) return null;
    final name = _str(v['name']);
    try {
      final bytes = Uint8List.fromList(base64Decode(_str(v['data'])));
      return CertFiles.parse(name, bytes);
    } catch (_) {
      problems.add(name.isEmpty ? 'a certificate' : name);
      return null;
    }
  }

  // MQTTX ------------------------------------------------------------------

  static ForeignImport _mqttx(List<Map> items) {
    final notes = <String>[];
    final out = <ConnectionProfile>[];
    for (final item in items) {
      final j = item.cast<String, Object?>();
      final proto = _str(j['protocol']);
      final ssl = j['ssl'] == true || proto == 'mqtts' || proto == 'wss';
      final ws = proto == 'ws' || proto == 'wss';
      // MQTTX stores the host with a scheme prefix in some versions.
      final host = _str(j['host'])
          .replaceFirst(RegExp(r'^(mqtts?|wss?)://', caseSensitive: false), '');
      final name = _str(j['name']).isEmpty ? host : _str(j['name']);
      final will = j['will'] is Map ? (j['will'] as Map) : const {};
      final props = j['properties'] is Map
          ? (j['properties'] as Map)
          : const {};
      final version = _str(j['mqttVersion']);
      final p = ConnectionProfile(
        name: name,
        host: host,
        port: _int(j['port']) ?? (ssl ? 8883 : 1883),
        protocol: ws
            ? (ssl ? MqttProtocol.wss : MqttProtocol.ws)
            : (ssl ? MqttProtocol.tls : MqttProtocol.tcp),
        wsPath: _path(j['path']),
        version: version.startsWith('5') ? MqttVersion.v5 : MqttVersion.v311,
        clientId: _str(j['clientId']).isEmpty ? null : _str(j['clientId']),
        appendRandomSuffix: j['clientIdWithTime'] == true,
        username: _str(j['username']),
        password: _str(j['password']),
        keepAlive: _int(j['keepalive']) ?? 60,
        cleanSession: j['clean'] as bool? ?? true,
        sessionExpiry: _int(props['sessionExpiryInterval']) ?? 0,
        autoReconnect: j['reconnect'] as bool? ?? true,
        connectTimeout: (_int(j['connectTimeout']) ?? 10).clamp(1, 120),
        allowUntrusted: ssl && j['rejectUnauthorized'] == false,
        alpn: switch (j['ALPNProtocols']) {
          List l => l.join(','),
          String s => s,
          _ => '',
        },
        will: _str(will['lastWillTopic']).isEmpty
            ? null
            : LastWill(
                enabled: true,
                topic: _str(will['lastWillTopic']),
                payload: _str(will['lastWillPayload']),
                qos: (_int(will['lastWillQos']) ?? 0).clamp(0, 2),
                retain: will['lastWillRetain'] == true,
              ),
        subscriptions: [
          for (final s in (j['subscriptions'] as List?) ?? const [])
            if (s is Map && _str(s['topic']).isNotEmpty)
              SubscriptionSpec(
                filter: _str(s['topic']),
                qos: (_int(s['qos']) ?? 0).clamp(0, 2),
                enabled: s['disabled'] != true,
                noLocal: s['nl'] == true,
                retainAsPublished: s['rap'] != false,
              ),
        ],
      );
      if (version == '3.1') {
        notes.add('$name: MQTT 3.1 is not supported, using 3.1.1.');
      }
      // MQTTX stores certificates as paths on the computer that exported
      // them, unless the value is the certificate itself.
      for (final (key, label, assign) in [
        ('ca', 'CA certificate', (String v) => p.caCertPem = v),
        ('cert', 'client certificate', (String v) => p.clientCertPem = v),
        ('key', 'client key', (String v) => p.clientKeyPem = v),
      ]) {
        final v = _str(j[key]).trim();
        if (v.isEmpty) continue;
        if (v.contains('-----BEGIN')) {
          assign(v);
        } else {
          notes.add(
            '$name: the $label is a file on another computer ($v); load it again in the editor.',
          );
        }
      }
      if (p.subscriptions.isEmpty) {
        p.subscriptions.add(SubscriptionSpec(filter: '#'));
      }
      out.add(p);
    }
    return ForeignImport('MQTTX', out, notes);
  }

  // Helpers ----------------------------------------------------------------

  static String _str(Object? v) => v == null ? '' : '$v';

  static int? _int(Object? v) => switch (v) {
    num n => n.toInt(),
    String s => int.tryParse(s),
    _ => null,
  };

  static String _path(Object? v, {String fallback = '/mqtt'}) {
    final s = _str(v).trim();
    if (s.isEmpty) return fallback;
    return s.startsWith('/') ? s : '/$s';
  }
}
