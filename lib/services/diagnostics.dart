import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/broker_address.dart';
import '../core/formatters.dart';
import '../models/connection_profile.dart';
import 'mqtt_transport.dart';
import 'broker_session.dart' show TransportFactory;
import '../l10n/l10n.dart';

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
  ConnectionDiagnostics(
    ConnectionProfile profile, {
    TransportFactory? transportFactory,
    this.clientIdInUse,
  }) : profile = _harmless(profile),
       _transportFactory = transportFactory ?? MqttTransport.forProfile;

  /// The connection as it is checked: without its last will, which the broker
  /// would publish if the check broke off.
  final ConnectionProfile profile;

  static ConnectionProfile _harmless(ConnectionProfile p) =>
      p.copy()..will = LastWill();

  /// Whether this app is connected with the client ID right now. The broker
  /// would end that connection and publish its last will, so the check then
  /// uses a client ID of its own. Asked at the start of each check.
  final bool Function()? clientIdInUse;
  final MqttTransport Function(ConnectionProfile) _transportFactory;

  final dns = DiagStep(l10n.dnsLookup);
  final tcp = DiagStep(l10n.tcpConnection);
  final tls = DiagStep(l10n.tlsHandshake);
  final ws = DiagStep(l10n.websocketUpgrade);
  final mqtt = DiagStep(l10n.mqttConnect);
  final roundTrip = DiagStep(l10n.publishSubscribeRoundTrip);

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

  /// The login could not be checked without disturbing the open connection.
  bool get inconclusive => mqtt.status == StepStatus.warning;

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
        _skip(tls, l10n.notUsedPlain(profile.protocol.label));
      }
      if (profile.protocol.isWebSocket) {
        final wsOk = await _step(ws, _websocket);
        if (wsOk != true) return _skipRest(ws);
      } else {
        _skip(ws, l10n.notUsed(profile.protocol.label));
      }
      final t = await _step(mqtt, _mqtt);
      if (t == null) return _skipRest(mqtt);
      if (profile.readOnly || profile.production) {
        // The test would publish a message; that is what these forbid.
        roundTrip
          ..status = StepStatus.skipped
          ..details.add(
            l10n.notRunTheConnectionIsMarked(
              profile.readOnly ? 'readOnly' : 'production',
            ),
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
      if (after && s.status == StepStatus.pending) _skip(s, l10n.skipped);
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
    if (host.isEmpty) throw FormatException(l10n.noHostConfigured);
    final parsed = InternetAddress.tryParse(host);
    if (parsed != null) {
      dns.details.add(l10n.isAnIpAddressNoLookup(host));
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
    tcp.details.add(l10n.connectedTo(address.address, profile.port));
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
      tls.details.add(l10n.handshakeFailed(e.message));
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
      tls.hint = l10n.theCertificateIsNotTrustedBut;
    } else if (cert != null) {
      final days = cert.endValidity.difference(DateTime.now()).inDays;
      if (days < 14) {
        tls.status = StepStatus.warning;
        tls.hint = l10n.theServerCertificateExpiresInDay(days);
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
      ..add(l10n.subject(c.subject))
      ..add(l10n.issuer(c.issuer))
      ..add(
        l10n.certificateValidity(
          Fmt.dateTime(c.startValidity).substring(0, 10),
          Fmt.dateTime(c.endValidity).substring(0, 10),
          days,
          days < 0 ? 'yes' : 'no',
        ),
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
      ws.details.add(l10n.upgradedProtocol(url, socket.protocol ?? '-'));
      await socket.close();
      return true;
    } on WebSocketException catch (e) {
      ws.details.add(e.message);
      ws.hint = l10n.theServerDidNotAcceptA(path);
      ws.status = StepStatus.failed;
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<MqttTransport?> _mqtt() async {
    // A stored session belongs to the client ID; the check would take the
    // messages waiting in it.
    final own =
        !profile.appendRandomSuffix &&
        ((clientIdInUse?.call() ?? false) || !profile.cleanSession);
    final checked = own ? (profile.copy()..cleanSession = true) : profile;
    if (own) checked.sessionExpiry = 0;
    final t = _transportFactory(checked);
    final id = _clientId = own
        ? ConnectionProfile.generateClientId()
        : profile.effectiveClientId();
    try {
      await t.connect(id);
    } on MqttConnectError catch (e) {
      if (!own ||
          e.kind != ConnectFailure.clientId &&
              e.kind != ConnectFailure.authentication) {
        rethrow;
      }
      t.dispose();
      mqtt
        ..status = StepStatus.warning
        ..details.add(e.message)
        ..hint = l10n.checkUsedOwnClientIdRefused;
      return null;
    }
    mqtt.details
      ..add(l10n.connackAcceptedMqtt(profile.version.label))
      ..add('Client ID: $id');
    if (own) mqtt.details.add(l10n.checkUsedOwnClientId);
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
        ..details.add(l10n.subscriptionToWasNotAcknowledged(topic))
        ..hint = l10n.theBrokerMayRestrictTopicsWith;
      return true;
    }
    final sw = Stopwatch()..start();
    t.publish(
      PublishRequest(topic: topic, payload: Uint8List.fromList([1]), qos: 1),
    );
    try {
      await got.timeout(const Duration(seconds: 5));
      roundTrip.details.add(l10n.echoReceivedInMs(sw.elapsedMilliseconds));
      t.unsubscribe(topic);
      return true;
    } on TimeoutException {
      roundTrip
        ..status = StepStatus.warning
        ..details.add(l10n.publishedButNoEchoWithinS)
        ..hint = l10n.publishingMayBeDeniedByThe(topic);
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
      ..writeln(l10n.mqtteyeConnectionCheck(Fmt.dateTime(DateTime.now())))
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
    if (e is MqttConnectError) {
      switch (e.kind) {
        case ConnectFailure.authentication:
          return _credentials;
        case ConnectFailure.clientId:
          return _clientIdAdvice;
        case ConnectFailure.protocol:
          return _protocol(p);
        case ConnectFailure.tls || ConnectFailure.other:
          if (e.cause case final cause?) return explain(cause, p);
          return l10n.seeTheErrorDetailsAbove;
      }
    }
    // Texts of the operating system and of BoringSSL, which are in English.
    final text = '$e'.toLowerCase();
    if (p.host.trim().isEmpty) {
      return l10n.enterTheBrokerHostNameOr;
    }
    if (text.contains('failed host lookup') ||
        text.contains('no address associated') ||
        text.contains('nodename nor servname') ||
        text.contains('no addresses')) {
      return l10n.theHostNameCouldNotBe;
    }
    if (text.contains('connection refused')) {
      return l10n.theHostIsReachableButNothing(p.port);
    }
    if (e is TimeoutException ||
        text.contains('timed out') ||
        text.contains('network is unreachable') ||
        text.contains('no route to host')) {
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          BrokerAddress.isLocal(p.host)) {
        return l10n.noResponseCheckInTheIos;
      }
      return l10n.noResponseAFirewallVpnOr(p.port);
    }
    if (text.contains('hostname mismatch') || text.contains('hostname')) {
      return l10n.theCertificateWasIssuedForA;
    }
    if (text.contains('certificate_verify_failed') ||
        text.contains('self signed') ||
        text.contains('unable to get local issuer') ||
        text.contains('certificate has expired')) {
      return text.contains('expired')
          ? l10n.theServerCertificateHasExpiredRenew
          : l10n.theServerCertificateIsNotTrusted;
    }
    if (text.contains('wrong_version_number') ||
        text.contains('wrong version number') ||
        text.contains('record_too_large') ||
        text.contains('unknown protocol')) {
      return l10n.theServerIsNotSpeakingTls;
    }
    if (text.contains('handshake') &&
        (text.contains('certificate') || text.contains('alert'))) {
      return l10n.theTlsHandshakeWasRejectedIf;
    }
    // Refusals as the MQTT libraries word them.
    if (text.contains('bad username or password') ||
        text.contains('not authorized') ||
        text.contains('bad user name')) {
      return _credentials;
    }
    if (text.contains('identifier rejected') ||
        text.contains('client identifier not valid')) {
      return _clientIdAdvice;
    }
    if (text.contains('unacceptable protocol') ||
        text.contains('unsupported protocol version')) {
      return _protocol(p);
    }
    if (text.contains('broken pipe') || text.contains('connection reset')) {
      return p.protocol.isSecure
          ? l10n.theBrokerClosedTheConnectionCommon
          : '${l10n.portMayExpectTls} ${l10n.theBrokerClosedTheConnectionCommon}';
    }
    return l10n.seeTheErrorDetailsAbove;
  }

  static String get _credentials => l10n.theBrokerRejectedTheCredentialsCheck;

  static String get _clientIdAdvice => l10n.theBrokerRejectedTheClientId;

  static String _protocol(ConnectionProfile p) =>
      l10n.theBrokerDoesNotSupportMqtt(p.version.label);
}
