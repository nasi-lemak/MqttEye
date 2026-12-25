import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/broker_address.dart';
import '../core/formatters.dart';
import '../models/connection_profile.dart';
import 'mqtt_transport.dart';
import 'broker_session.dart' show TransportFactory;

enum StepStatus { pending, running, ok, warning, failed, skipped }

/// One stage of a connection check.
class DiagStep {
  DiagStep(this.title);

  final String title;
  StepStatus status = StepStatus.pending;

  /// What was found (addresses, certificate details, timings...).
  final List<String> details = [];

  /// Plain-language advice when something is wrong.
  String? hint;
  Duration? elapsed;
}

/// Runs DNS → TCP → TLS → WebSocket → MQTT → round-trip checks for a
/// profile and explains what fails.
class ConnectionDiagnostics extends ChangeNotifier {
  ConnectionDiagnostics(this.profile, {TransportFactory? transportFactory})
    : _transportFactory = transportFactory ?? MqttTransport.forProfile;

  final ConnectionProfile profile;
  final MqttTransport Function(ConnectionProfile) _transportFactory;

  final dns = DiagStep('DNS lookup');
  final tcp = DiagStep('TCP connection');
  final tls = DiagStep('TLS handshake');
  final ws = DiagStep('WebSocket upgrade');
  final mqtt = DiagStep('MQTT connect');
  final roundTrip = DiagStep('Publish / subscribe round trip');

  List<DiagStep> get steps => [dns, tcp, tls, ws, mqtt, roundTrip];

  bool running = false;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool get finished =>
      !running && steps.any((s) => s.status != StepStatus.pending);
  bool get passed => steps.every(
    (s) =>
        s.status == StepStatus.ok ||
        s.status == StepStatus.skipped ||
        s.status == StepStatus.warning,
  );

  Duration get _timeout =>
      Duration(seconds: profile.connectTimeout.clamp(2, 60));

  Future<void> run() async {
    if (running) return;
    running = true;
    for (final s in steps) {
      s
        ..status = StepStatus.pending
        ..details.clear()
        ..hint = null
        ..elapsed = null;
    }
    notifyListeners();
    try {
      final address = await _step(dns, _dns);
      if (address == null) return _skipRest(dns);
      final ok = await _step(tcp, () => _tcp(address));
      if (ok != true) return _skipRest(tcp);
      if (profile.protocol.isSecure) {
        final tlsOk = await _step(tls, () => _tls(address));
        if (tlsOk != true) return _skipRest(tls);
      } else {
        _skip(tls, 'Not used (plain ${profile.protocol.label})');
      }
      if (profile.protocol.isWebSocket) {
        final wsOk = await _step(ws, _websocket);
        if (wsOk != true) return _skipRest(ws);
      } else {
        _skip(ws, 'Not used (${profile.protocol.label})');
      }
      final t = await _step(mqtt, _mqtt);
      if (t == null) return _skipRest(mqtt);
      if (profile.readOnly || profile.production) {
        // The test would publish a message; that is what these forbid.
        roundTrip
          ..status = StepStatus.skipped
          ..details.add(
            'Not run: the connection is marked '
            '${profile.readOnly ? 'read-only' : 'production'}, and this step '
            'publishes a test message',
          );
      } else {
        await _step(roundTrip, () => _roundTrip(t));
      }
      t.dispose();
    } finally {
      running = false;
      notifyListeners();
    }
  }

  void _skip(DiagStep s, String why) {
    s
      ..status = StepStatus.skipped
      ..details.add(why);
  }

  void _skipRest(DiagStep failed) {
    var after = false;
    for (final s in steps) {
      if (after && s.status == StepStatus.pending) _skip(s, 'Skipped');
      if (identical(s, failed)) after = true;
    }
  }

  /// Runs [body] as [s], recording timing and turning exceptions into a
  /// failed step with a hint. Returns the body's result (null on failure).
  Future<T?> _step<T>(DiagStep s, Future<T?> Function() body) async {
    s.status = StepStatus.running;
    notifyListeners();
    final sw = Stopwatch()..start();
    try {
      final r = await body();
      s.elapsed = sw.elapsed;
      if (s.status == StepStatus.running) {
        s.status = r == null || r == false ? StepStatus.failed : StepStatus.ok;
      }
      return s.status == StepStatus.failed ? null : r;
    } catch (e) {
      s
        ..elapsed = sw.elapsed
        ..status = StepStatus.failed
        ..details.add(MqttTransport.describeError(e));
      s.hint ??= explain(e, profile);
      return null;
    } finally {
      notifyListeners();
    }
  }

  Future<InternetAddress?> _dns() async {
    final host = profile.host.trim();
    if (host.isEmpty) throw const FormatException('No host configured');
    final parsed = InternetAddress.tryParse(host);
    if (parsed != null) {
      dns.details.add('$host is an IP address, no lookup needed');
      return parsed;
    }
    final addrs = await InternetAddress.lookup(host).timeout(_timeout);
    if (addrs.isEmpty) throw SocketException('No addresses for $host');
    dns.details.add(
      '$host → ${addrs.map((a) => a.address).take(4).join(', ')}',
    );
    return addrs.first;
  }

  Future<bool> _tcp(InternetAddress address) async {
    final s = await Socket.connect(address, profile.port, timeout: _timeout);
    tcp.details.add('Connected to ${address.address}:${profile.port}');
    s.destroy();
    return true;
  }

  Future<bool> _tls(InternetAddress address) async {
    final ctx = MqttTransport.buildSecurityContext(profile);
    X509Certificate? rejected;
    SecureSocket socket;
    try {
      socket = await SecureSocket.connect(
        profile.host.trim(),
        profile.port,
        context: ctx,
        timeout: _timeout,
        supportedProtocols: profile.alpnProtocols.isEmpty
            ? null
            : profile.alpnProtocols,
        onBadCertificate: (c) {
          rejected = c;
          return profile.allowUntrusted;
        },
      );
    } on HandshakeException catch (e) {
      tls.details.add('Handshake failed: ${e.message}');
      final cert = rejected ?? await _peekCertificate();
      if (cert != null) _describeCert(cert);
      tls.hint = explain(e, profile);
      tls.status = StepStatus.failed;
      return false;
    }
    final cert = socket.peerCertificate;
    if (cert != null) _describeCert(cert);
    if (socket.selectedProtocol != null) {
      tls.details.add('ALPN: ${socket.selectedProtocol}');
    }
    if (rejected != null) {
      tls.status = StepStatus.warning;
      tls.hint =
          'The certificate is not trusted, but "Allow untrusted certificates" '
          'is on. Load the CA certificate instead for a secure connection.';
    } else if (cert != null) {
      final days = cert.endValidity.difference(DateTime.now()).inDays;
      if (days < 14) {
        tls.status = StepStatus.warning;
        tls.hint = 'The server certificate expires in $days days.';
      }
    }
    socket.destroy();
    return true;
  }

  /// Connects accepting any certificate, only to show what the server sent.
  Future<X509Certificate?> _peekCertificate() async {
    try {
      final s = await SecureSocket.connect(
        profile.host.trim(),
        profile.port,
        timeout: _timeout,
        onBadCertificate: (_) => true,
      );
      final c = s.peerCertificate;
      s.destroy();
      return c;
    } catch (_) {
      return null;
    }
  }

  void _describeCert(X509Certificate c) {
    final days = c.endValidity.difference(DateTime.now()).inDays;
    tls.details
      ..add('Subject: ${c.subject}')
      ..add('Issuer: ${c.issuer}')
      ..add(
        'Valid ${Fmt.dateTime(c.startValidity).substring(0, 10)} → '
        '${Fmt.dateTime(c.endValidity).substring(0, 10)}'
        '${days < 0 ? ' (EXPIRED)' : ' ($days days left)'}',
      );
  }

  Future<bool> _websocket() async {
    final path = profile.wsPath.trim().isEmpty
        ? '/'
        : (profile.wsPath.startsWith('/')
              ? profile.wsPath
              : '/${profile.wsPath}');
    final scheme = profile.protocol == MqttProtocol.wss ? 'wss' : 'ws';
    final url = '$scheme://${profile.host.trim()}:${profile.port}$path';
    final client = HttpClient(
      context: profile.protocol == MqttProtocol.wss
          ? MqttTransport.buildSecurityContext(profile)
          : null,
    )..badCertificateCallback = (_, _, _) => profile.allowUntrusted;
    try {
      final socket = await WebSocket.connect(
        url,
        protocols: const ['mqtt'],
        customClient: client,
      ).timeout(_timeout);
      ws.details.add('Upgraded $url (protocol: ${socket.protocol ?? 'none'})');
      await socket.close();
      return true;
    } on WebSocketException catch (e) {
      ws.details.add(e.message);
      ws.hint =
          'The server did not accept a WebSocket upgrade at $path. Check the '
          'WebSocket path (often /mqtt or /) and that this port serves '
          'WebSockets rather than plain MQTT.';
      ws.status = StepStatus.failed;
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<MqttTransport?> _mqtt() async {
    final t = _transportFactory(profile);
    final id = _clientId = profile.effectiveClientId();
    await t.connect(id);
    mqtt.details
      ..add('CONNACK accepted (MQTT ${profile.version.label})')
      ..add('Client ID: $id');
    return t;
  }

  /// Client ID used for the check.
  String _clientId = '';

  Future<bool> _roundTrip(MqttTransport t) async {
    final topic = 'mqtteye/diagnostics/${Random().nextInt(1 << 30)}';
    final subscribed = Completer<bool>();
    t.onSubscribeResult = (f, ok) {
      if (f == topic && !subscribed.isCompleted) subscribed.complete(ok);
    };
    final got = t.messages.firstWhere((m) => m.topic == topic);
    // Not awaited on every path; closing the stream must not surface an
    // unhandled "No element" error.
    got.ignore();
    t.subscribe(SubscriptionSpec(filter: topic, qos: 1));
    final ok = await subscribed.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => false,
    );
    if (!ok) {
      roundTrip
        ..status = StepStatus.warning
        ..details.add('Subscription to $topic was not acknowledged')
        ..hint =
            'The broker may restrict topics with ACLs (common on AWS IoT, '
            'Azure IoT Hub and managed brokers). Connecting works; check which '
            'topics your credentials may use.';
      return true;
    }
    final sw = Stopwatch()..start();
    t.publish(
      PublishRequest(topic: topic, payload: Uint8List.fromList([1]), qos: 1),
    );
    try {
      await got.timeout(const Duration(seconds: 5));
      roundTrip.details.add('Echo received in ${sw.elapsedMilliseconds} ms');
      t.unsubscribe(topic);
      return true;
    } on TimeoutException {
      roundTrip
        ..status = StepStatus.warning
        ..details.add('Published but no echo within 5 s')
        ..hint = 'Publishing may be denied by the broker\'s ACL for $topic.';
      return true;
    }
  }

  /// Plain text report for sharing. Host names, addresses, the user name and
  /// the client ID are replaced unless [includeAddress] is set. Passwords and
  /// keys never appear.
  String report({bool includeAddress = false}) {
    final text = _report();
    if (includeAddress) return text;
    var out = text;
    for (final (secret, label) in [
      (profile.host, '<host>'),
      (_clientId, '<client id>'),
      (profile.clientId, '<client id>'),
      (profile.username, '<user>'),
    ]) {
      if (secret.length > 2) out = out.replaceAll(secret, label);
    }
    return out
        .replaceAll(RegExp(r'\?\S+'), '?<hidden>')
        .replaceAllMapped(
          _maybeAddress,
          (m) => InternetAddress.tryParse(m[0]!) == null ? m[0]! : '<address>',
        )
        .replaceAllMapped(
          RegExp(r'^(\s*(?:Subject|Issuer): ).*$', multiLine: true),
          (m) => '${m[1]}<hidden>',
        );
  }

  /// Anything built like an IP address; times look similar.
  static final _maybeAddress = RegExp(r'(?<!\w)[0-9a-fA-F:.]{3,}(?!\w)');

  String _report() {
    final sb = StringBuffer()
      ..writeln('MqttEye connection check · ${Fmt.dateTime(DateTime.now())}')
      ..writeln('${profile.uri} · MQTT ${profile.version.label}')
      ..writeln();
    for (final s in steps) {
      sb.writeln(
        '[${s.status.name.toUpperCase()}] ${s.title}'
        '${s.elapsed == null ? '' : ' (${s.elapsed!.inMilliseconds} ms)'}',
      );
      for (final d in s.details) {
        sb.writeln('    $d');
      }
      if (s.hint != null) sb.writeln('    → ${s.hint}');
    }
    return sb.toString();
  }

  /// Turns an error into advice.
  static String explain(Object e, ConnectionProfile p) {
    final text = '$e'.toLowerCase();
    if (e is FormatException && text.contains('no host')) {
      return 'Enter the broker host name or IP address.';
    }
    if (text.contains('failed host lookup') ||
        text.contains('no address associated') ||
        text.contains('nodename nor servname') ||
        text.contains('no addresses')) {
      return 'The host name could not be resolved. Check the spelling, your '
          'network connection, and whether the broker is only reachable on a '
          'local network or VPN.';
    }
    if (text.contains('connection refused')) {
      return 'The host is reachable but nothing accepts connections on port '
          '${p.port}. Check the port (1883 TCP, 8883 TLS, 8080/8083 WS, '
          '8084/443 WSS are common) and that the broker is running.';
    }
    if (e is TimeoutException ||
        text.contains('timed out') ||
        text.contains('network is unreachable') ||
        text.contains('no route to host')) {
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          BrokerAddress.isLocal(p.host)) {
        return 'No response. Check in the iOS settings that MqttEye may use '
            'the local network (Privacy & Security, Local Network), and that '
            'the phone is on the same Wi-Fi as the broker.';
      }
      return 'No response. A firewall, VPN or mobile network may block port '
          '${p.port}, or the host is down. Try another network, or port 443 '
          'with secure WebSockets.';
    }
    if (text.contains('hostname mismatch') || text.contains('hostname')) {
      return 'The certificate was issued for a different host name. Connect '
          'using the name in the certificate (see Subject), not an IP address.';
    }
    if (text.contains('certificate_verify_failed') ||
        text.contains('self signed') ||
        text.contains('unable to get local issuer') ||
        text.contains('certificate has expired')) {
      return text.contains('expired')
          ? 'The server certificate has expired. Renew it on the broker.'
          : 'The server certificate is not trusted. Load the CA certificate '
                'that signed it (TLS section of the connection), or enable '
                '"Allow untrusted certificates" for testing.';
    }
    if (text.contains('wrong_version_number') ||
        text.contains('wrong version number') ||
        text.contains('record_too_large') ||
        text.contains('unknown protocol')) {
      return 'The server is not speaking TLS on this port. Use plain TCP '
          '(usually port 1883) or the broker\'s TLS port (usually 8883).';
    }
    if (text.contains('handshake') &&
        (text.contains('certificate') || text.contains('alert'))) {
      return 'The TLS handshake was rejected. If the broker requires a client '
          'certificate (mutual TLS), load it with its private key.';
    }
    if (text.contains('bad username or password') ||
        text.contains('not authorized') ||
        text.contains('bad user name')) {
      return 'The broker rejected the credentials. Check username/password '
          '(or the SAS key / client certificate for cloud brokers).';
    }
    if (text.contains('identifier rejected') ||
        text.contains('client identifier not valid')) {
      return 'The broker rejected the client ID. Some brokers require a '
          'specific ID (e.g. the device/thing name) or limit its length.';
    }
    if (text.contains('unacceptable protocol') ||
        text.contains('unsupported protocol version')) {
      return 'The broker does not support MQTT ${p.version.label}. Try the '
          'other MQTT version in the connection settings.';
    }
    if (text.contains('broken pipe') || text.contains('connection reset')) {
      return 'The broker closed the connection. Common causes: a required '
          'client certificate is missing, the client ID is already in use, or '
          'the broker rejects the protocol version.';
    }
    return 'See the error details above.';
  }
}
