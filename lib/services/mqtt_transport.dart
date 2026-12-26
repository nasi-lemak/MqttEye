import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show protected, visibleForTesting;
import 'package:mqtt5_client/mqtt5_client.dart' as m5;
import 'package:mqtt5_client/mqtt5_server_client.dart' as m5s;
import 'package:mqtt_client/mqtt_client.dart' as m3;
import 'package:mqtt_client/mqtt_server_client.dart' as m3s;
import 'package:typed_data/typed_buffers.dart';

import '../core/packet_framer.dart';
import '../models/connection_profile.dart';
import 'demo_transport.dart';
import '../l10n/l10n.dart';

/// A message as delivered by the transport, before it is stored.
class IncomingMessage {
  IncomingMessage({
    required this.topic,
    required this.payload,
    required this.qos,
    required this.retain,
    this.duplicate = false,
    this.userProperties = const {},
    this.contentType,
    this.responseTopic,
    this.correlationData,
    this.messageExpiryInterval,
    this.payloadFormatUtf8,
  });

  final String topic;
  final Uint8List payload;
  final int qos;
  final bool retain;
  final bool duplicate;
  final Map<String, String> userProperties;
  final String? contentType;
  final String? responseTopic;
  final Uint8List? correlationData;
  final int? messageExpiryInterval;
  final bool? payloadFormatUtf8;
}

/// Everything needed to publish a message.
class PublishRequest {
  PublishRequest({
    required this.topic,
    required this.payload,
    this.qos = 0,
    this.retain = false,
    this.userProperties = const {},
    this.contentType,
    this.responseTopic,
    this.correlationData,
    this.messageExpiryInterval,
  });

  final String topic;
  final Uint8List payload;
  final int qos;
  final bool retain;

  // MQTT 5 only; ignored for 3.1.1.
  final Map<String, String> userProperties;
  final String? contentType;
  final String? responseTopic;
  final Uint8List? correlationData;
  final int? messageExpiryInterval;
}

/// Why a connection attempt failed, as far as it can be told apart.
enum ConnectFailure { authentication, clientId, protocol, tls, other }

/// Thrown when a connection attempt fails, with a user facing message.
class MqttConnectError implements Exception {
  MqttConnectError(
    this.message, {
    this.kind = ConnectFailure.other,
    this.cause,
  });

  /// In the user's language. Never decide anything by its wording.
  final String message;
  final ConnectFailure kind;

  /// The error underneath, for [Diagnostics.explain].
  final Object? cause;

  @override
  String toString() => message;
}

/// Thrown when the app itself refuses to publish (nothing was sent).
class PublishBlocked implements Exception {
  const PublishBlocked(this.message);
  final String message;

  static PublishBlocked get readOnly =>
      PublishBlocked(l10n.thisConnectionIsReadOnlyNothing);

  @override
  String toString() => message;
}

/// The broker's answer to a QoS 1 or 2 publish.
class PublishAck {
  const PublishAck({
    required this.accepted,
    this.reason,
    this.noSubscribers = false,
  });

  /// False only when an MQTT 5 broker returned an error reason code. MQTT
  /// 3.1.1 has no way to say no: brokers acknowledge or stay silent.
  final bool accepted;
  final String? reason;

  /// MQTT 5: accepted, but the broker reports nobody is subscribed.
  final bool noSubscribers;
}

typedef SubscribeResultCallback = void Function(String filter, bool success);

/// Protocol-agnostic wrapper around the MQTT 3.1.1 and 5.0 clients.
abstract class MqttTransport {
  MqttTransport(this.profile);

  factory MqttTransport.forProfile(ConnectionProfile profile) => profile.isDemo
      ? DemoTransport(profile)
      : profile.version == MqttVersion.v5
      ? _Mqtt5Transport(profile)
      : _Mqtt3Transport(profile);

  final ConnectionProfile profile;

  final _messages = StreamController<IncomingMessage>.broadcast();

  /// Messages received from the broker.
  Stream<IncomingMessage> get messages => _messages.stream;

  /// Called when the connection drops without [disconnect] being called.
  void Function(String reason)? onConnectionLost;

  /// Called when the broker acknowledges (or rejects) a subscription.
  SubscribeResultCallback? onSubscribeResult;

  /// Called when the broker completes the QoS 1 or 2 handshake for the packet
  /// id returned by [publish].
  void Function(int packetId, PublishAck ack)? onPublishResult;

  /// Refuses every publish. Checked here, below every feature that can send,
  /// so no caller can get around it.
  late bool readOnly = profile.readOnly;

  /// Set when the broker said (MQTT 5) that another client took over the
  /// client ID.
  bool sessionTakenOver = false;

  /// Called when a keep-alive ping round trip completes.
  void Function(int latencyMs)? onPingLatency;

  /// Called for a packet that could not be read. It is skipped.
  void Function(String error)? onUnreadablePacket;

  _Inflow? _inflow;

  Timer? _probe;

  /// Finds out whether the broker can still be reached: asks it, and calls
  /// the connection lost when nothing at all arrives within [probeTimeout].
  /// Without this, a connection cut off by a network change looks alive for up
  /// to twice the keep-alive time.
  void checkAlive() {
    final inflow = _inflow;
    if (inflow == null || _closing || (_probe?.isActive ?? false)) return;
    final before = inflow.received;
    // The ping waits behind what is still being sent, and so does its answer.
    final queued = Duration(
      milliseconds: min((_sent - _delivered) * 1000 ~/ slowestUplink, 120000),
    );
    _ownPing = Stopwatch()..start();
    _pinged();
    try {
      sendPing();
    } catch (_) {
      // The timer decides.
    }
    bool silent() => !_closing && inflow.received == before;
    void wait() {
      final due = probeTimeout + queued;
      final clock = Stopwatch()..start();
      _probe = Timer(due, () {
        if (!silent()) return;
        // Paused by the system for a while: the answer gets its time again.
        if (clock.elapsed > due * 2) return wait();
        // While the app was busy, an answer may have arrived that nobody has
        // read: overdue timers come before network data.
        _probe = Timer(const Duration(milliseconds: 200), () {
          if (!silent()) return;
          connectionLost(l10n.brokerDoesNotAnswer);
          disconnect();
        });
      });
    }

    wait();
  }

  /// [checkAlive] when nothing was received for [quiet].
  void checkQuiet(Duration quiet) {
    if (_inflow case final i? when i.quietFor > quiet) checkAlive();
  }

  Stopwatch? _ownPing;

  /// Payload bytes handed to the connection, those before the oldest ping
  /// without an answer, and those a ping has proven to be out. The libraries
  /// don't say when something has really been sent.
  int _sent = 0;
  int? _sentAtPing;
  int _delivered = 0;

  void _pinged() => _sentAtPing ??= _sent;

  void _ponged() {
    _delivered = _sentAtPing ?? _delivered;
    _sentAtPing = null;
  }

  /// Bytes per second that a poor mobile connection still manages.
  @visibleForTesting
  static int slowestUplink = 8000;

  /// Long enough for a slow mobile connection.
  @visibleForTesting
  static Duration probeTimeout = const Duration(seconds: 10);

  @visibleForTesting
  static Duration quietBeforeProbe = const Duration(seconds: 10);

  /// Sends a PINGREQ.
  @protected
  void sendPing() {}

  /// Bytes received but not processed yet.
  int get backlog => _inflow?.framer.pending ?? 0;

  /// The connection is closed when the backlog gets larger than this.
  static const maxBacklog = 64 * 1024 * 1024;

  bool _closing = false;

  /// Connects to the broker.
  ///
  /// The client libraries sometimes raise socket errors asynchronously
  /// (e.g. "broken pipe" when a broker rejects a TLS client certificate),
  /// outside of the future they return. Running the connection inside a
  /// guarded zone turns those into a connect failure or a lost connection
  /// instead of an unhandled error.
  Future<void> connect(String clientId) {
    final done = Completer<void>();
    runZonedGuarded(
      () async {
        try {
          await doConnect(clientId);
          if (!done.isCompleted) done.complete();
        } catch (e, st) {
          if (!done.isCompleted) done.completeError(e, st);
        }
      },
      (e, st) {
        if (!done.isCompleted) {
          done.completeError(MqttConnectError(describeError(e), cause: e), st);
        } else if (!_closing) {
          connectionLost(describeError(e));
        }
      },
    );
    return done.future;
  }

  @protected
  Future<void> doConnect(String clientId);
  void subscribe(SubscriptionSpec spec);
  void unsubscribe(String filter);

  /// Hands [request] to the connection. Returns its packet id for QoS 1 and 2
  /// and null for QoS 0, which MQTT never acknowledges.
  ///
  /// Throws [PublishBlocked] when [readOnly], and a [StateError] when the
  /// connection is down (the client libraries would drop it silently).
  int? publish(PublishRequest request) {
    if (readOnly) throw PublishBlocked.readOnly;
    // Nothing heard for a while: don't let the user send into a dead line.
    // Asked first, so that the answer doesn't wait for a large message.
    if (_inflow case final i? when i.quietFor > quietBeforeProbe) checkAlive();
    final id = doPublish(request);
    _sent += request.payload.length;
    return id;
  }

  @protected
  int? doPublish(PublishRequest request);

  /// Closes the underlying client connection.
  @protected
  void disconnectClient();

  Future<void> disconnect() async {
    _closing = true;
    _probe?.cancel();
    try {
      disconnectClient();
    } catch (_) {
      // Already disconnected.
    }
  }

  void dispose() {
    disconnect();
    _messages.close();
  }

  @protected
  void emit(IncomingMessage m) {
    if (!_messages.isClosed) _messages.add(m);
  }

  @protected
  void connectionLost(String reason) {
    if (_closing) return;
    _closing = true;
    onConnectionLost?.call(reason);
  }

  /// Server string expected by the client libraries.
  String get _server {
    if (!profile.protocol.isWebSocket) return profile.host.trim();
    final path = profile.wsPath.trim().isEmpty
        ? ''
        : (profile.wsPath.startsWith('/')
              ? profile.wsPath
              : '/${profile.wsPath}');
    final scheme = profile.protocol == MqttProtocol.wss ? 'wss' : 'ws';
    return '$scheme://${profile.host.trim()}$path';
  }

  (String?, String?) _credentials(String clientId) {
    try {
      return profile.credentials(clientIdUsed: clientId);
    } on FormatException catch (e) {
      throw MqttConnectError(e.message);
    }
  }

  SecurityContext _securityContext() => buildSecurityContext(profile);

  /// TLS context for [profile]: system roots plus the profile's CA, client
  /// certificate/key or PKCS#12 bundle, and ALPN protocols.
  static SecurityContext buildSecurityContext(ConnectionProfile profile) {
    final ctx = SecurityContext(withTrustedRoots: true);
    if (profile.alpnProtocols.isNotEmpty) {
      ctx.setAlpnProtocols(profile.alpnProtocols, false);
    }
    try {
      if (profile.caCertPem.trim().isNotEmpty) {
        ctx.setTrustedCertificatesBytes(utf8.encode(profile.caCertPem.trim()));
      }
      if (profile.clientP12.isNotEmpty) {
        // PKCS#12 bundle: certificate chain and key in one file.
        final p12 = base64Decode(profile.clientP12);
        final pw = profile.clientKeyPassword.isEmpty
            ? null
            : profile.clientKeyPassword;
        ctx.useCertificateChainBytes(p12, password: pw);
        ctx.usePrivateKeyBytes(p12, password: pw);
      }
      if (profile.clientCertPem.trim().isNotEmpty) {
        ctx.useCertificateChainBytes(utf8.encode(profile.clientCertPem.trim()));
      }
      if (profile.clientKeyPem.trim().isNotEmpty) {
        ctx.usePrivateKeyBytes(
          utf8.encode(profile.clientKeyPem.trim()),
          password: profile.clientKeyPassword.isEmpty
              ? null
              : profile.clientKeyPassword,
        );
      }
    } on TlsException catch (e) {
      throw MqttConnectError(
        l10n.invalidTlsCertificateOrKey(e.message),
        kind: ConnectFailure.tls,
      );
    }
    return ctx;
  }

  Duration get _timeout =>
      Duration(seconds: profile.connectTimeout.clamp(2, 120));

  static String describeError(Object e) {
    if (e is MqttConnectError) return e.message;
    if (e is Error && e is! StateError && e is! ArgumentError) {
      // A bug in a library, not something the user can act on.
      return l10n.connectionLost;
    }
    if (e is TimeoutException) return l10n.connectionTimedOut;
    if (e is SocketException) {
      final os = e.osError?.message;
      final text = '$os ${e.message}'.toLowerCase();
      if (text.contains('host lookup') ||
          text.contains('no address associated') ||
          text.contains('not known')) {
        return l10n.hostNameNotFound;
      }
      if (text.contains('refused')) return l10n.nothingAnswersOnThisPort;
      if (text.contains('reset by peer') || text.contains('broken pipe')) {
        return l10n.brokerClosedTheConnection;
      }
      if (text.contains('unreachable') || text.contains('no route to host')) {
        return l10n.brokerCannotBeReached;
      }
      if (text.contains('timed out')) return l10n.connectionTimedOut;
      return l10n.networkError(os != null && os.isNotEmpty ? os : e.message);
    }
    if (e is HandshakeException) {
      final why = '${e.message} ${e.osError?.message ?? ''}';
      if (why.contains('CERTIFICATE_VERIFY_FAILED')) {
        return l10n.theCertificateOfTheBrokerIs;
      }
      if (why.contains('WRONG_VERSION_NUMBER')) {
        return l10n.thisPortDoesNotUseTls;
      }
      return l10n.theSecureConnectionCouldNotBe;
    }
    if (e is TlsException) return l10n.tlsError(e.message);
    if (e is WebSocketException) return l10n.websocketError(e.message);
    if (e is m3.NoConnectionException || e is m5.MqttNoConnectionException) {
      return l10n.brokerDoesNotAnswerLogin;
    }
    final s = e.toString();
    return s.replaceFirst(RegExp(r'^[A-Za-z]*Exception:?\s*'), '');
  }
}

// ---------------------------------------------------------------------------
// MQTT 3.1.1
// ---------------------------------------------------------------------------

/// Larger payloads go around the client libraries. They write out every byte of
/// a message as text for a log nobody reads, and copy it several times: that
/// stopped the app for over a second for 8 MB.
const _smallPayload = 4096;

/// A PUBLISH packet from [packet], which has no payload yet, and [payload].
Uint8List _withPayload(List<int> packet, Uint8List payload) {
  // The length of everything after it, in one to four bytes.
  var start = 1;
  while (packet[start] & 0x80 != 0) {
    start++;
  }
  start++;
  var rest = packet.length - start + payload.length;
  final length = <int>[];
  do {
    final digit = rest & 0x7F;
    rest >>= 7;
    length.add(rest > 0 ? digit | 0x80 : digit);
  } while (rest > 0);
  if (length.length > 4) throw ArgumentError(l10n.messageTooLarge);
  final out = Uint8List(
    1 + length.length + packet.length - start + payload.length,
  );
  out[0] = packet[0];
  out.setAll(1, length);
  out.setRange(1 + length.length, out.length - payload.length, packet, start);
  out.setAll(out.length - payload.length, payload);
  return out;
}

/// Stands in for the socket while one message is sent.
class _PayloadAdder {
  _PayloadAdder(this.socket, this.payload);
  final dynamic socket;
  final Uint8List payload;

  void add(List<int> packet) => socket.add(_withPayload(packet, payload));
}

/// Feeds received packets to a client library, a slice at a time.
///
/// See [PacketFramer] for why the library doesn't get the bytes directly. The
/// slices let the screen redraw and react while a backlog is worked off.
class _Inflow {
  _Inflow(this.transport, this.handle);

  final MqttTransport transport;

  /// Parses one packet and passes it on; throws when it can't be read.
  final void Function(Uint8Buffer packet) handle;
  final framer = PacketFramer();
  bool _scheduled = false;

  /// Bytes received so far.
  int received = 0;
  final _sinceLast = Stopwatch()..start();
  Duration get quietFor => _sinceLast.elapsed;

  static const _sliceMs = 8;
  static const _slicePackets = 250;

  void add(List<int> data) {
    received += data.length;
    // Something arrives: the line is alive.
    transport._probe?.cancel();
    _sinceLast.reset();
    framer.add(data);
    if (framer.pending > MqttTransport.maxBacklog) {
      transport
        ..connectionLost(l10n.moreArrivesThanThisDeviceCan)
        ..disconnectClient();
      return;
    }
    if (!_scheduled) _run();
  }

  void _run() {
    _scheduled = false;
    final clock = Stopwatch()..start();
    for (var n = 0; !transport._closing; n++) {
      if (n >= _slicePackets || clock.elapsedMilliseconds >= _sliceMs) {
        _scheduled = true;
        Timer.run(_run);
        return;
      }
      final packet = framer.next();
      if (packet == null) return;
      if (packet[0] >> 4 == 13) transport._ponged();
      try {
        handle(Uint8Buffer()..addAll(packet));
      } on Exception catch (e) {
        transport.onUnreadablePacket?.call('$e');
      }
    }
  }
}

/// Stands in for the libraries' receive buffer: takes the bytes, and never
/// has a message for the libraries' own loop.
class _InflowBuffer3 extends m3.MqttByteBuffer {
  _InflowBuffer3(this.inflow) : super(Uint8Buffer());
  final _Inflow inflow;

  @override
  void addAll(List<int> data) => inflow.add(data);

  @override
  bool isMessageAvailable() => false;
}

class _InflowBuffer5 extends m5.MqttByteBuffer {
  _InflowBuffer5(this.inflow) : super(Uint8Buffer());
  final _Inflow inflow;

  @override
  void addAll(List<int> data) => inflow.add(data);

  @override
  bool isMessageAvailable() => false;
}

class _Mqtt3Transport extends MqttTransport {
  // The buffer is only meant for the library's own subclasses; there is no
  // public way to replace it.
  // ignore_for_file: invalid_use_of_protected_member
  void _takeOverInput(m3s.MqttServerClient c) {
    final connection = c.connectionHandler?.connection;
    if (connection is! m3.MqttConnectionBase) return;
    final old = connection.messageStream;
    final inflow = _inflow = _Inflow(this, (packet) {
      final msg = m3.MqttMessage.createFrom(m3.MqttByteBuffer(packet));
      connection.clientEventBus?.fire(m3.MessageAvailable(msg));
    });
    connection.messageStream = _InflowBuffer3(inflow);
    if (old.availableBytes > 0) {
      inflow.add(old.buffer!.sublist(old.position));
    }
  }

  _Mqtt3Transport(super.profile);

  m3s.MqttServerClient? _client;
  StreamSubscription? _updatesSub;

  @override
  void sendPing() =>
      _client?.connectionHandler?.sendMessage(m3.MqttPingRequestMessage());

  @override
  Future<void> doConnect(String clientId) async {
    _closing = false;
    final p = profile;
    final c = m3s.MqttServerClient.withPort(
      _server,
      clientId,
      p.port,
      maxConnectionAttempts: 1,
    );
    _client = c;
    c.logging(on: false);
    c.setProtocolV311();
    c.keepAlivePeriod = p.keepAlive;
    // Drop half-open connections (network switch, NAT timeout) when a ping
    // gets no answer instead of showing "connected" for many minutes.
    if (p.keepAlive > 0) c.disconnectOnNoResponsePeriod = p.keepAlive;
    c.autoReconnect = false;
    // Time to wait for the CONNACK. Don't set socketTimeout here: in
    // mqtt_client 10.x it silently shortens this wait to 10ms, which breaks
    // TLS. The overall attempt is bounded by the timeout around connect().
    c.connectTimeoutPeriod = _timeout.inMilliseconds;

    if (p.protocol.isWebSocket) {
      c.useWebSocket = true;
      c.websocketProtocols = m3.MqttClientConstants.protocolsSingleDefault;
      if (p.protocol == MqttProtocol.wss && p.hasTlsMaterial) {
        c.useAlternateWebSocketImplementation = true;
        c.securityContext = _securityContext();
      }
    } else if (p.protocol == MqttProtocol.tls) {
      c.secure = true;
      c.securityContext = _securityContext();
    }
    // mqtt_client casts this to `bool Function(Object)`, so the parameter
    // must be typed Object.
    if (p.allowUntrusted) c.onBadCertificate = (Object _) => true;

    final msg = m3.MqttConnectMessage().withClientIdentifier(clientId);
    if (p.cleanSession) msg.startClean();
    final w = p.effectiveWill;
    if (w.enabled && w.topic.isNotEmpty) {
      msg
          .withWillTopic(w.topic)
          .withWillMessage(w.payload)
          .withWillQos(m3.MqttQos.values[w.qos.clamp(0, 2)]);
      if (w.retain) msg.withWillRetain();
    }
    c.connectionMessage = msg;

    c.onDisconnected = () {
      if (!_closing) connectionLost(_disconnectReason(c));
    };
    c.onSubscribed = (t) => onSubscribeResult?.call(t, true);
    c.onSubscribeFail = (t) => onSubscribeResult?.call(t, false);
    c.pongCallback = () {
      // The library measures from its own last ping.
      final own = _ownPing;
      _ownPing = null;
      final l = own?.elapsedMilliseconds ?? c.lastCycleLatency;
      if (l != null) onPingLatency?.call(l);
    };

    final (user, pass) = _credentials(clientId);
    try {
      await c
          .connect(user, pass)
          .timeout(_timeout + const Duration(seconds: 2));
    } catch (e) {
      _closing = true;
      final code = c.connectionStatus?.returnCode;
      try {
        c.disconnect();
      } catch (_) {}
      if (code != null &&
          code != m3.MqttConnectReturnCode.noneSpecified &&
          code != m3.MqttConnectReturnCode.connectionAccepted) {
        throw _refused(code);
      }
      throw MqttConnectError(MqttTransport.describeError(e), cause: e);
    }
    if (c.connectionStatus?.state != m3.MqttConnectionState.connected) {
      _closing = true;
      final code = c.connectionStatus?.returnCode;
      try {
        c.disconnect();
      } catch (_) {}
      throw code == null
          ? MqttConnectError(l10n.connectionRefused)
          : _refused(code);
    }

    _takeOverInput(c);
    c.published?.listen((m) {
      final id = m.variableHeader?.messageIdentifier;
      if (id != null) {
        onPublishResult?.call(id, const PublishAck(accepted: true));
      }
    });

    _updatesSub = c.updates?.listen((batch) {
      for (final r in batch) {
        final pub = r.payload;
        if (pub is! m3.MqttPublishMessage) continue;
        emit(
          IncomingMessage(
            topic: pub.variableHeader?.topicName ?? r.topic,
            payload: Uint8List.fromList(pub.payload.message),
            qos: pub.header?.qos.index.clamp(0, 2) ?? 0,
            retain: pub.header?.retain ?? false,
            duplicate: pub.header?.duplicate ?? false,
          ),
        );
      }
    });
  }

  String _disconnectReason(m3s.MqttServerClient c) {
    final origin = c.connectionStatus?.disconnectionOrigin;
    if (origin == m3.MqttDisconnectionOrigin.unsolicited) {
      return l10n.connectionLost;
    }
    return l10n.disconnected;
  }

  static MqttConnectError _refused(
    m3.MqttConnectReturnCode code,
  ) => MqttConnectError(
    _returnCodeText(code),
    kind: switch (code) {
      m3.MqttConnectReturnCode.badUsernameOrPassword ||
      m3.MqttConnectReturnCode.notAuthorized => ConnectFailure.authentication,
      m3.MqttConnectReturnCode.identifierRejected => ConnectFailure.clientId,
      m3.MqttConnectReturnCode.unacceptedProtocolVersion =>
        ConnectFailure.protocol,
      _ => ConnectFailure.other,
    },
  );

  static String _returnCodeText(m3.MqttConnectReturnCode code) {
    switch (code) {
      case m3.MqttConnectReturnCode.unacceptedProtocolVersion:
        return l10n.brokerRefusedConnectionUnacceptableProtocolVersion;
      case m3.MqttConnectReturnCode.identifierRejected:
        return l10n.brokerRefusedConnectionClientIdentifierRejected;
      case m3.MqttConnectReturnCode.brokerUnavailable:
        return l10n.brokerRefusedConnectionServerUnavailable;
      case m3.MqttConnectReturnCode.badUsernameOrPassword:
        return l10n.brokerRefusedConnectionBadUsernameOr;
      case m3.MqttConnectReturnCode.notAuthorized:
        return l10n.brokerRefusedConnectionNotAuthorized;
      default:
        return l10n.brokerRefusedConnection(code.name);
    }
  }

  @override
  void subscribe(SubscriptionSpec spec) {
    // The library sends nothing for a filter it knows, so a changed QoS would
    // be ignored. A second SUBSCRIBE replaces the first at the broker.
    final known = _client?.subscriptionsManager;
    known?.subscriptions.removeWhere((_, s) => s.topic.rawTopic == spec.filter);
    known?.pendingSubscriptions.removeWhere(
      (_, s) => s.topic.rawTopic == spec.filter,
    );
    _client?.subscribe(spec.filter, m3.MqttQos.values[spec.qos.clamp(0, 2)]);
  }

  @override
  void unsubscribe(String filter) {
    // The library only unsubscribes what the broker has confirmed.
    if (_client?.subscriptionsManager case final known?) {
      known.pendingSubscriptions.removeWhere((id, s) {
        if (s.topic.rawTopic != filter) return false;
        known.subscriptions[id] = s;
        return true;
      });
    }
    _client?.unsubscribe(filter);
  }

  @override
  int? doPublish(PublishRequest r) {
    final c = _client;
    // The library ignores messages sent while the socket is down.
    if (c?.connectionStatus?.state != m3.MqttConnectionState.connected) {
      throw StateError(l10n.notConnected);
    }
    final qos = m3.MqttQos.values[r.qos.clamp(0, 2)];
    if (r.payload.length <= _smallPayload) {
      final buf = Uint8Buffer()..addAll(r.payload);
      final id = c!.publishMessage(r.topic, qos, buf, retain: r.retain);
      return r.qos > 0 ? id : null;
    }
    // As the library does it, but with the payload added at the end.
    final manager = c!.publishingManager!;
    final id = manager.messageIdentifierDispenser.getNextMessageIdentifier();
    final msg = m3.MqttPublishMessage()
        .toTopic(m3.PublicationTopic(r.topic).toString())
        .withMessageIdentifier(id)
        .withQos(qos);
    msg.setRetain(state: r.retain);
    if (r.qos > 0) manager.publishedMessages[id] = msg;
    final head = Uint8Buffer();
    msg.writeTo(m3.MqttByteBuffer(head));
    final handler = c.connectionHandler!;
    (handler.connection.client as dynamic).add(_withPayload(head, r.payload));
    // Its keep-alive wants to know.
    for (final told in handler.sentMessageCallbacks) {
      told(msg);
    }
    return r.qos > 0 ? id : null;
  }

  @override
  void disconnectClient() {
    _updatesSub?.cancel();
    _updatesSub = null;
    _client?.disconnect();
  }
}

// ---------------------------------------------------------------------------
// MQTT 5.0
// ---------------------------------------------------------------------------

class _Mqtt5Transport extends MqttTransport {
  void _takeOverInput(_PatchedMqtt5Client c) {
    final connection = c.connectionHandler?.connection;
    if (connection is! m5.MqttConnectionBase) return;
    final old = connection.messageStream;
    final inflow = _inflow = _Inflow(this, (packet) {
      _readDisconnect(packet);
      final msg = m5.MqttMessage.createFrom(m5.MqttByteBuffer(packet));
      final bus = connection.clientEventBus;
      if (bus == null || bus.streamController.isClosed) return;
      bus.fire(m5.MqttMessageAvailable(msg));
    });
    connection.messageStream = _InflowBuffer5(inflow);
    if (old.availableBytes > 0) {
      inflow.add(old.buffer!.sublist(old.position));
    }
  }

  _Mqtt5Transport(super.profile);

  _PatchedMqtt5Client? _client;
  StreamSubscription? _updatesSub;

  @override
  void sendPing() =>
      _client?.connectionHandler?.sendMessage(m5.MqttPingRequestMessage());

  /// The library loses the reason of a DISCONNECT without properties, which is
  /// how Mosquitto says that another client took the client ID.
  void _readDisconnect(Uint8Buffer packet) {
    if (packet.length < 3 || packet[0] >> 4 != 14) return;
    final reason = m5
        .MqttDisconnectReasonCodeSupport
        .mqttDisconnectReasonCodeValues[packet[2]];
    if (reason == null) return;
    _brokerDisconnect = reason;
    sessionTakenOver = reason == m5.MqttDisconnectReasonCode.sessionTakenOver;
  }

  @override
  Future<void> doConnect(String clientId) async {
    _closing = false;
    final p = profile;
    final c = _PatchedMqtt5Client.withPort(
      _server,
      clientId,
      p.port,
      maxConnectionAttempts: 1,
    );
    _client = c;
    c.logging(on: false);
    c.loginTimeout = _timeout;
    c.keepAlivePeriod = p.keepAlive;
    // Drop half-open connections (network switch, NAT timeout) when a ping
    // gets no answer instead of showing "connected" for many minutes.
    if (p.keepAlive > 0) c.disconnectOnNoResponsePeriod = p.keepAlive;
    c.autoReconnect = false;
    if (!p.protocol.isWebSocket) c.socketTimeout = _timeout.inMilliseconds;

    if (p.protocol.isWebSocket) {
      c.useWebSocket = true;
      c.websocketProtocols = m5.MqttConstants.protocolsSingleDefault;
      if (p.protocol == MqttProtocol.wss && p.hasTlsMaterial) {
        c.useAlternateWebSocketImplementation = true;
        c.securityContext = _securityContext();
      }
    } else if (p.protocol == MqttProtocol.tls) {
      c.secure = true;
      c.securityContext = _securityContext();
    }
    if (p.allowUntrusted) c.onBadCertificate = (_) => true;

    final msg = m5.MqttConnectMessage()
        .withClientIdentifier(clientId)
        // Not taken from [keepAlivePeriod]: the broker would never notice that
        // this device is gone, and hold back its last will.
        .keepAliveFor(p.keepAlive);
    if (p.cleanSession) msg.startClean();
    if (p.sessionExpiry > 0) msg.withSessionExpiryInterval(p.sessionExpiry);
    msg.withRequestProblemInformation(true);
    final w = p.effectiveWill;
    if (w.enabled && w.topic.isNotEmpty) {
      msg
          .will()
          .withWillTopic(w.topic)
          .withWillPayload(Uint8Buffer()..addAll(utf8.encode(w.payload)))
          .withWillQos(m5.MqttQos.values[w.qos.clamp(0, 2)])
          .withWillProperties(m5.MqttWillProperties());
      if (w.retain) msg.withWillRetain();
    }
    c.connectionMessage = msg;

    c.onDisconnected = () {
      if (_closing) return;
      final reason = _brokerDisconnect;
      connectionLost(switch (reason) {
        null => l10n.connectionLost,
        m5.MqttDisconnectReasonCode.sessionTakenOver =>
          l10n.anotherClientConnectedWithTheSame,
        _ => l10n.brokerDisconnected(_humanize(reason.name)),
      });
    };
    c.onSubscribed = (s) =>
        onSubscribeResult?.call(s.topic.rawTopic ?? '', true);
    c.onSubscribeFail = (s) =>
        onSubscribeResult?.call(s.topic.rawTopic ?? '', false);

    final (user, pass) = _credentials(clientId);
    try {
      await c
          .connect(user, pass)
          .timeout(_timeout + const Duration(seconds: 2));
    } catch (e) {
      _closing = true;
      final status = c.connectionStatus;
      try {
        c.disconnect();
      } catch (_) {}
      throw _refused(status) ??
          MqttConnectError(MqttTransport.describeError(e), cause: e);
    }
    if (c.connectionStatus?.state != m5.MqttConnectionState.connected) {
      _closing = true;
      final refused = _refused(c.connectionStatus);
      try {
        c.disconnect();
      } catch (_) {}
      throw refused ?? MqttConnectError(l10n.connectionRefused);
    }
    _takeOverInput(c);
    _watchAcks(c);

    _updatesSub = c.updates?.listen((batch) {
      for (final r in batch) {
        final pub = r.payload;
        if (pub is! m5.MqttPublishMessage) continue;
        final vh = pub.variableHeader;
        final props = <String, String>{};
        for (final up in vh?.userProperty ?? const <m5.MqttUserProperty>[]) {
          props[up.pairName ?? ''] = up.pairValue ?? '';
        }
        final corr = vh?.correlationData;
        final expiry = vh?.messageExpiryInterval;
        emit(
          IncomingMessage(
            topic: vh?.topicName ?? r.topic ?? '',
            payload: Uint8List.fromList(pub.payload.message ?? const []),
            qos: pub.header?.qos.index.clamp(0, 2) ?? 0,
            retain: pub.header?.retain ?? false,
            duplicate: pub.header?.duplicate ?? false,
            userProperties: props,
            contentType: _nonEmpty(vh?.contentType),
            responseTopic: _nonEmpty(vh?.responseTopic),
            correlationData: corr == null || corr.isEmpty
                ? null
                : Uint8List.fromList(corr),
            // The client library defaults this to 65535 when absent.
            messageExpiryInterval: expiry == null || expiry == 65535
                ? null
                : expiry,
            payloadFormatUtf8: vh?.payloadFormatIndicator == true ? true : null,
          ),
        );
      }
    });
  }

  /// `notAuthorized` -> `not authorized`.
  static String _humanize(String camel) => camel
      .replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
      .trim();

  static String? _nonEmpty(String? s) => s == null || s.isEmpty ? null : s;

  /// Reason code of a DISCONNECT packet from the broker, if one arrived.
  m5.MqttDisconnectReasonCode? _brokerDisconnect;

  /// Reads PUBACK, PUBREC, PUBCOMP and DISCONNECT ourselves.
  ///
  /// mqtt5_client 5.0.0 reports a refused QoS 1 publish, but answers a refused
  /// QoS 2 publish (error in PUBREC) as if it had been accepted, and throws on
  /// a PUBCOMP it doesn't know.
  void _watchAcks(_PatchedMqtt5Client c) {
    final handler = c.connectionHandler;
    if (handler is! m5s.MqttServerConnectionHandler) return;
    final registry = handler.messageProcessorRegistry;

    void wrap(m5.MqttMessageType type, bool Function(m5.MqttMessage) before) {
      final original = registry[type];
      registry[type] = (m) {
        if (!before(m)) return true;
        return original == null ? true : original(m);
      };
    }

    PublishAck ack(m5.MqttPublishReasonCode? code, String? reason) {
      final ok =
          code == null ||
          code == m5.MqttPublishReasonCode.success ||
          code == m5.MqttPublishReasonCode.notSet ||
          code == m5.MqttPublishReasonCode.noMatchingSubscribers;
      return PublishAck(
        accepted: ok,
        noSubscribers: code == m5.MqttPublishReasonCode.noMatchingSubscribers,
        reason: ok
            ? null
            : _humanize(code.name) +
                  (reason == null || reason.isEmpty ? '' : ' ($reason)'),
      );
    }

    final noSubscribers = <int>{};
    wrap(m5.MqttMessageType.publishAck, (m) {
      final h = (m as m5.MqttPublishAckMessage).variableHeader!;
      onPublishResult?.call(
        h.messageIdentifier,
        ack(h.reasonCode, h.reasonString),
      );
      return true;
    });
    wrap(m5.MqttMessageType.publishReceived, (m) {
      final r = m as m5.MqttPublishReceivedMessage;
      final result = ack(r.reasonCode, r.reasonString);
      if (result.noSubscribers) noSubscribers.add(r.messageIdentifier);
      if (result.accepted) return true;
      // The exchange ends here: a refused message must not be released.
      c.unacknowledged.remove(r.messageIdentifier);
      onPublishResult?.call(r.messageIdentifier, result);
      return false;
    });
    wrap(m5.MqttMessageType.publishComplete, (m) {
      final id = (m as m5.MqttPublishCompleteMessage).messageIdentifier;
      final known = c.unacknowledged.containsKey(id);
      if (known) {
        onPublishResult?.call(
          id,
          PublishAck(accepted: true, noSubscribers: noSubscribers.remove(id)),
        );
      }
      return known;
    });
  }

  static MqttConnectError? _refused(m5.MqttConnectionStatus? status) {
    final text = _refusedText(status);
    if (text == null) return null;
    return MqttConnectError(
      text,
      kind: switch (status!.reasonCode) {
        m5.MqttConnectReasonCode.badUsernameOrPassword ||
        m5.MqttConnectReasonCode.notAuthorized ||
        m5.MqttConnectReasonCode.badAuthenticationMethod =>
          ConnectFailure.authentication,
        m5.MqttConnectReasonCode.clientIdentifierNotValid =>
          ConnectFailure.clientId,
        m5.MqttConnectReasonCode.unsupportedProtocolVersion =>
          ConnectFailure.protocol,
        _ => ConnectFailure.other,
      },
    );
  }

  static String? _refusedText(m5.MqttConnectionStatus? status) {
    final code = status?.reasonCode;
    if (code == null ||
        code == m5.MqttConnectReasonCode.notSet ||
        code == m5.MqttConnectReasonCode.success) {
      return null;
    }
    final reason = status?.reasonString;
    return l10n.brokerRefusedConnection2(
      '${_humanize(code.name)}${reason != null && reason.isNotEmpty ? ' ($reason)' : ''}',
    );
  }

  @override
  void subscribe(SubscriptionSpec spec) {
    _forget(spec.filter);
    final option = m5.MqttSubscriptionOption()
      ..maximumQos = m5.MqttQos.values[spec.qos.clamp(0, 2)]
      ..noLocal = spec.noLocal
      ..retainAsPublished = spec.retainAsPublished
      ..retainHandling =
          m5.MqttRetainHandling.values[spec.retainHandling.index];
    _client?.subscribeWithSubscription(
      m5.MqttSubscription(m5.MqttSubscriptionTopic(spec.filter), option),
    );
  }

  @override
  void unsubscribe(String filter) {
    _forget(filter);
    _client?.unsubscribeStringTopic(filter);
  }

  /// The library sends nothing for a filter it knows, so changed options would
  /// be ignored. A second SUBSCRIBE replaces the first at the broker.
  void _forget(String filter) {
    final known = _client?.subscriptionsManager;
    known?.subscriptions.remove(filter);
    known?.pendingSubscriptions.removeWhere(
      (_, list) => list.any((s) => s.topic.rawTopic == filter),
    );
  }

  @override
  int? doPublish(PublishRequest r) {
    final c = _client;
    // The library ignores messages sent while the socket is down.
    if (c?.connectionStatus?.state != m5.MqttConnectionState.connected) {
      throw StateError(l10n.notConnected);
    }
    final msg = m5.MqttPublishMessage()
        .toTopic(r.topic)
        .withQos(m5.MqttQos.values[r.qos.clamp(0, 2)]);
    msg.setRetain(state: r.retain);
    if (r.userProperties.isNotEmpty) {
      msg.withUserProperties(
        r.userProperties.entries
            .map(
              (e) => m5.MqttUserProperty()
                ..pairName = e.key
                ..pairValue = e.value,
            )
            .toList(),
      );
    }
    if (r.contentType != null && r.contentType!.isNotEmpty) {
      msg.withContentType(r.contentType!);
    }
    if (r.responseTopic != null && r.responseTopic!.isNotEmpty) {
      msg.withResponseTopic(r.responseTopic!);
    }
    if (r.correlationData != null && r.correlationData!.isNotEmpty) {
      msg.withResponseCorrelationdata(
        Uint8Buffer()..addAll(r.correlationData!),
      );
    }
    if (r.messageExpiryInterval != null && r.messageExpiryInterval! > 0) {
      msg.withMessageExpiryInterval(r.messageExpiryInterval!);
    }
    if (r.payload.length <= _smallPayload) {
      msg.publishData(Uint8Buffer()..addAll(r.payload));
      final id = c!.publishUserMessage(msg);
      return r.qos > 0 ? id : null;
    }
    // The library sends the message without its payload, which is added on the
    // way to the socket.
    final connection = c!.connectionHandler.connection;
    final socket = connection.client;
    connection.client = _PayloadAdder(socket, r.payload);
    try {
      final id = c.publishUserMessage(msg);
      return r.qos > 0 ? id : null;
    } finally {
      connection.client = socket;
    }
  }

  @override
  void disconnectClient() {
    _updatesSub?.cancel();
    _updatesSub = null;
    _client?.disconnect();
  }
}

/// Works around mqtt5_client 5.0.0 not forwarding [securityContext] to the
/// alternate WebSocket implementation, which is needed for `wss://` with a
/// private CA or client certificate.
class _PatchedMqtt5Client extends m5s.MqttServerClient {
  _PatchedMqtt5Client.withPort(
    super.server,
    super.clientIdentifier,
    super.port, {
    super.maxConnectionAttempts,
  }) : super.withPort();

  /// QoS 1 and 2 publishes still waiting for the broker, by packet id.
  Map<int, m5.MqttPublishMessage> get unacknowledged =>
      publishingManager?.publishedMessages ?? {};

  Duration loginTimeout = const Duration(seconds: 10);

  dynamic _handler;

  @override
  dynamic get connectionHandler => _handler;

  @override
  set connectionHandler(dynamic handler) {
    if (handler is m5s.MqttServerConnectionHandler &&
        useWebSocket &&
        useAlternateWebSocketImplementation) {
      handler.securityContext = securityContext;
    }
    if (handler is m5s.MqttServerConnectionHandler) {
      // The library waits one second for the answer to the login when
      // [socketTimeout] is set, and five when it is not.
      handler.connectTimer = m5.MqttCancellableAsyncSleep(
        loginTimeout.inMilliseconds,
      );
    }
    _handler = handler;
  }
}
