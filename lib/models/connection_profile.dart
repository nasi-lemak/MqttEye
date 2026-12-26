import 'dart:math';

import '../core/azure_sas.dart';
import 'alert_rule.dart';
import 'custom_decoder.dart';
import 'dashboard.dart';
import 'payload_check.dart';
import 'publish_sequence.dart';
import 'responder_rule.dart';
import '../l10n/l10n.dart';

/// Transport used to reach the broker.
enum MqttProtocol {
  tcp('mqtt://', 1883),
  tls('mqtts://', 8883),
  ws('ws://', 80),
  wss('wss://', 443);

  const MqttProtocol(this.scheme, this.defaultPort);
  final String scheme;
  String get label => switch (this) {
    tcp => 'TCP',
    tls => 'TLS',
    ws => 'WebSocket',
    wss => l10n.secureWebsocket,
  };
  final int defaultPort;

  bool get isWebSocket => this == ws || this == wss;
  bool get isSecure => this == tls || this == wss;
}

/// How the client authenticates.
enum AuthMode {
  password,
  azureSas;

  String get label => switch (this) {
    password => l10n.usernamePassword,
    azureSas => l10n.azureIotHubSasToken,
  };
}

enum MqttVersion {
  v311('3.1.1'),
  v5('5.0');

  const MqttVersion(this.label);
  final String label;
}

/// MQTT 5 "retain handling" subscription option.
enum RetainHandling {
  sendOnSubscribe,
  sendIfNew,
  doNotSend;

  String get label => switch (this) {
    sendOnSubscribe => l10n.sendRetainedOnSubscribe,
    sendIfNew => l10n.sendRetainedOnlyIfNewSubscription,
    doNotSend => l10n.neverSendRetained,
  };
}

/// A topic filter the client subscribes to.
class SubscriptionSpec {
  SubscriptionSpec({
    required this.filter,
    this.qos = 0,
    this.enabled = true,
    this.noLocal = false,
    this.retainAsPublished = true,
    this.retainHandling = RetainHandling.sendOnSubscribe,
  });

  String filter;
  int qos;
  bool enabled;

  // MQTT 5 only.
  bool noLocal;
  bool retainAsPublished;
  RetainHandling retainHandling;

  SubscriptionSpec copy() => SubscriptionSpec.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'filter': filter,
    'qos': qos,
    'enabled': enabled,
    'noLocal': noLocal,
    'retainAsPublished': retainAsPublished,
    'retainHandling': retainHandling.index,
  };

  factory SubscriptionSpec.fromJson(Map<String, dynamic> j) => SubscriptionSpec(
    filter: j['filter'] as String,
    qos: (j['qos'] as num?)?.toInt() ?? 0,
    enabled: j['enabled'] as bool? ?? true,
    noLocal: j['noLocal'] as bool? ?? false,
    retainAsPublished: j['retainAsPublished'] as bool? ?? true,
    retainHandling:
        RetainHandling.values[((j['retainHandling'] as num?)?.toInt() ?? 0)
            .clamp(0, RetainHandling.values.length - 1)],
  );
}

/// Last will & testament configuration.
class LastWill {
  LastWill({
    this.enabled = false,
    this.topic = '',
    this.payload = '',
    this.qos = 0,
    this.retain = false,
  });

  bool enabled;
  String topic;
  String payload;
  int qos;
  bool retain;

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'topic': topic,
    'payload': payload,
    'qos': qos,
    'retain': retain,
  };

  factory LastWill.fromJson(Map<String, dynamic>? j) => j == null
      ? LastWill()
      : LastWill(
          enabled: j['enabled'] as bool? ?? false,
          topic: j['topic'] as String? ?? '',
          payload: j['payload'] as String? ?? '',
          qos: (j['qos'] as num?)?.toInt() ?? 0,
          retain: j['retain'] as bool? ?? false,
        );
}

/// A saved message that can be re-published with one tap.
class PublishTemplate {
  PublishTemplate({
    required this.name,
    required this.topic,
    this.payload = '',
    this.encoding = 0,
    this.qos = 0,
    this.retain = false,
    this.contentType,
    this.responseTopic,
    Map<String, String>? userProperties,
  }) : userProperties = userProperties ?? {};

  String name;
  String topic;
  String payload;

  /// Index into `PayloadEncoding.values`.
  int encoding;
  int qos;
  bool retain;
  String? contentType;
  String? responseTopic;
  Map<String, String> userProperties;

  Map<String, dynamic> toJson() => {
    'name': name,
    'topic': topic,
    'payload': payload,
    'encoding': encoding,
    'qos': qos,
    'retain': retain,
    if (contentType != null) 'contentType': contentType,
    if (responseTopic != null) 'responseTopic': responseTopic,
    if (userProperties.isNotEmpty) 'userProperties': userProperties,
  };

  factory PublishTemplate.fromJson(Map<String, dynamic> j) => PublishTemplate(
    name: j['name'] as String? ?? '',
    topic: j['topic'] as String? ?? '',
    payload: j['payload'] as String? ?? '',
    encoding: (j['encoding'] as num?)?.toInt() ?? 0,
    qos: (j['qos'] as num?)?.toInt() ?? 0,
    retain: j['retain'] as bool? ?? false,
    contentType: j['contentType'] as String?,
    responseTopic: j['responseTopic'] as String?,
    userProperties: (j['userProperties'] as Map?)?.map(
      (k, v) => MapEntry('$k', '$v'),
    ),
  );
}

/// Everything needed to connect to a broker. Secrets (password, private key)
/// are kept in secure storage and merged in by the profile store.
class ConnectionProfile {
  /// The name until a better one is known.
  static String get newName => l10n.newConnection;

  ConnectionProfile({
    String? id,
    String? name,
    this.host = '',
    this.port = 1883,
    this.protocol = MqttProtocol.tcp,
    this.wsPath = '/mqtt',
    this.version = MqttVersion.v311,
    String? clientId,
    this.appendRandomSuffix = false,
    this.username = '',
    this.password = '',
    this.authMode = AuthMode.password,
    this.sasKey = '',
    this.sasTtlMinutes = 60,
    this.keepAlive = 60,
    this.cleanSession = true,
    this.sessionExpiry = 0,
    this.autoReconnect = true,
    this.connectTimeout = 10,
    this.allowUntrusted = false,
    this.alpn = '',
    this.caCertPem = '',
    this.clientCertPem = '',
    this.clientKeyPem = '',
    this.clientKeyPassword = '',
    this.clientP12 = '',
    LastWill? will,
    List<SubscriptionSpec>? subscriptions,
    List<DashboardTile>? dashboard,
    List<DashboardPage>? dashboardPages,
    List<AlertRule>? alerts,
    List<ResponderRule>? responders,
    List<PayloadCheck>? checks,
    List<CustomDecoder>? decoders,

    /// Legacy "watch list" (pre-dashboard); converted into value tiles.
    List<String>? pinnedTopics,
    List<PublishTemplate>? templates,
    Map<String, String>? topicNames,
    List<PublishSequence>? sequences,
    this.color = 0xFF3F7CF4,
    this.lastConnected,
    this.readOnly = false,
    this.production = false,
  }) : name = name ?? newName,
       id = id ?? _newId(),
       clientId = clientId ?? generateClientId(),
       will = will ?? LastWill(),
       subscriptions = subscriptions ?? [SubscriptionSpec(filter: '#')],
       alerts = alerts ?? [],
       responders = responders ?? [],
       checks = checks ?? [],
       decoders = decoders ?? [],
       dashboard =
           dashboard ??
           [
             for (final t in pinnedTopics ?? const <String>[])
               DashboardTile.value(t),
           ],
       templates = templates ?? [],
       dashboardPages = dashboardPages ?? [],
       topicNames = topicNames ?? {},
       sequences = sequences ?? [];

  final String id;
  String name;
  String host;
  int port;
  MqttProtocol protocol;
  String wsPath;
  MqttVersion version;
  String clientId;
  bool appendRandomSuffix;
  String username;
  String password;
  AuthMode authMode;

  /// Azure IoT Hub device key (Base64). Secret.
  String sasKey;

  /// Lifetime of generated SAS tokens.
  int sasTtlMinutes;
  int keepAlive;
  bool cleanSession;
  int sessionExpiry;
  bool autoReconnect;
  int connectTimeout;
  bool allowUntrusted;

  /// TLS ALPN protocols, comma separated (e.g. `x-amzn-mqtt-ca` for AWS IoT
  /// Core on port 443).
  String alpn;
  String caCertPem;
  String clientCertPem;
  String clientKeyPem;
  String clientKeyPassword;

  /// Base64 PKCS#12 (.p12/.pfx) client certificate + key. Secret.
  String clientP12;
  LastWill will;
  List<SubscriptionSpec> subscriptions;

  /// "Notify me when..." rules.
  List<AlertRule> alerts;

  /// Auto-responders: publish a reply when a matching message arrives.
  List<ResponderRule> responders;

  /// Payload checks (expected shape of payloads per topic filter).
  List<PayloadCheck> checks;

  /// User-defined payload decoders.
  List<CustomDecoder> decoders;

  /// Dashboard tiles (values, gauges, switches, buttons, sliders...).
  List<DashboardTile> dashboard;

  /// Dashboard pages; empty means a single unnamed page.
  List<DashboardPage> dashboardPages;
  List<PublishTemplate> templates;

  /// Friendly names for topics or branches, keyed by topic path.
  Map<String, String> topicNames;

  /// Saved publish sequences (step lists with delays).
  List<PublishSequence> sequences;
  int color;
  DateTime? lastConnected;

  /// Never publish anything on this connection. Enforced by the transport.
  bool readOnly;

  /// Marks a live system: shown everywhere, and publishing asks first.
  bool production;

  /// The simulated broker that runs inside the app (see `DemoTransport`).
  bool get isDemo => host == demoHost;
  static const demoHost = 'demo.mqtteye.invalid';

  /// The last will to register. A broker publishes it for us, so a read-only
  /// connection doesn't leave one.
  LastWill get effectiveWill => readOnly ? LastWill() : will;

  static final _rand = Random.secure();

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_rand.nextInt(1 << 30).toRadixString(36)}';

  static String generateClientId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return 'mqtteye-${List.generate(8, (_) => chars[_rand.nextInt(chars.length)]).join()}';
  }

  /// The client id actually sent to the broker.
  String effectiveClientId() {
    if (!appendRandomSuffix) return clientId;
    return '$clientId-${_rand.nextInt(0xFFFFFF).toRadixString(16)}';
  }

  /// Human readable broker address, e.g. `mqtts://broker.example:8883`.
  String get uri {
    if (isDemo) return l10n.simulatedOnThisDevice;
    final path = protocol.isWebSocket
        ? (wsPath.startsWith('/') ? wsPath : '/$wsPath')
        : '';
    return '${protocol.scheme}$host:$port$path';
  }

  /// Username and password to send, generating an Azure SAS token when
  /// needed. [clientIdUsed] is the client id of this connection attempt.
  (String?, String?) credentials({
    required String clientIdUsed,
    DateTime? now,
  }) {
    switch (authMode) {
      case AuthMode.password:
        return (
          username.isEmpty ? null : username,
          password.isEmpty ? null : password,
        );
      case AuthMode.azureSas:
        final host = this.host.trim();
        final expiry = (now ?? DateTime.now()).add(
          Duration(minutes: sasTtlMinutes.clamp(1, 60 * 24 * 365)),
        );
        return (
          AzureSas.username(host, clientIdUsed),
          AzureSas.token(
            hubHost: host,
            deviceId: clientIdUsed,
            keyBase64: sasKey,
            expiry: expiry,
          ),
        );
    }
  }

  List<String> get alpnProtocols => [
    for (final p in alpn.split(','))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  bool get hasTlsMaterial =>
      caCertPem.trim().isNotEmpty ||
      clientCertPem.trim().isNotEmpty ||
      clientKeyPem.trim().isNotEmpty ||
      clientP12.isNotEmpty ||
      alpn.trim().isNotEmpty;

  ConnectionProfile copy({bool newIdentity = false}) {
    final p = ConnectionProfile.fromJson(toJson(includeSecrets: true));
    if (!newIdentity) return p;
    return ConnectionProfile.fromJson({
      ...p.toJson(includeSecrets: true),
      'id': _newId(),
      'name': l10n.copyOf(p.name),
      'lastConnected': null,
      // Two connections with one client ID kick each other off the broker
      // forever; give copies of auto-generated IDs their own.
      if (RegExp(r'^mqtteye-[a-z0-9]{8}$').hasMatch(p.clientId))
        'clientId': generateClientId(),
    });
  }

  Map<String, dynamic> toJson({bool includeSecrets = false}) => {
    'id': id,
    'name': name,
    'host': host,
    'port': port,
    'protocol': protocol.name,
    'wsPath': wsPath,
    'version': version.name,
    'clientId': clientId,
    'appendRandomSuffix': appendRandomSuffix,
    'username': username,
    'authMode': authMode.name,
    'sasTtlMinutes': sasTtlMinutes,
    'keepAlive': keepAlive,
    'cleanSession': cleanSession,
    'sessionExpiry': sessionExpiry,
    'autoReconnect': autoReconnect,
    'connectTimeout': connectTimeout,
    'allowUntrusted': allowUntrusted,
    if (alpn.isNotEmpty) 'alpn': alpn,
    'caCertPem': caCertPem,
    'clientCertPem': clientCertPem,
    'will': will.toJson(),
    'subscriptions': subscriptions.map((s) => s.toJson()).toList(),
    'dashboard': dashboard.map((t) => t.toJson()).toList(),
    if (dashboardPages.isNotEmpty)
      'dashboardPages': dashboardPages.map((p) => p.toJson()).toList(),
    'alerts': alerts.map((a) => a.toJson()).toList(),
    if (responders.isNotEmpty)
      'responders': responders.map((r) => r.toJson()).toList(),
    if (checks.isNotEmpty) 'checks': checks.map((c) => c.toJson()).toList(),
    'decoders': decoders.map((d) => d.toJson()).toList(),
    'templates': templates.map((t) => t.toJson()).toList(),
    if (topicNames.isNotEmpty) 'topicNames': topicNames,
    if (sequences.isNotEmpty)
      'sequences': sequences.map((s) => s.toJson()).toList(),
    'color': color,
    if (readOnly) 'readOnly': true,
    if (production) 'production': true,
    'lastConnected': lastConnected?.toIso8601String(),
    if (includeSecrets) ...secretsJson(),
  };

  Map<String, String> secretsJson() => {
    'password': password,
    'sasKey': sasKey,
    'clientKeyPem': clientKeyPem,
    'clientKeyPassword': clientKeyPassword,
    'clientP12': clientP12,
  };

  void applySecrets(Map<String, dynamic> j) {
    password = j['password'] as String? ?? '';
    sasKey = j['sasKey'] as String? ?? '';
    clientKeyPem = j['clientKeyPem'] as String? ?? '';
    clientKeyPassword = j['clientKeyPassword'] as String? ?? '';
    clientP12 = j['clientP12'] as String? ?? '';
  }

  factory ConnectionProfile.fromJson(Map<String, dynamic> j) {
    T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.firstWhere((v) => v.name == name, orElse: () => fallback);

    final p = ConnectionProfile(
      id: j['id'] as String?,
      name: j['name'] as String? ?? l10n.connection,
      host: j['host'] as String? ?? '',
      port: (j['port'] as num?)?.toInt() ?? 1883,
      protocol: enumByName(
        MqttProtocol.values,
        j['protocol'],
        MqttProtocol.tcp,
      ),
      wsPath: j['wsPath'] as String? ?? '/mqtt',
      version: enumByName(MqttVersion.values, j['version'], MqttVersion.v311),
      clientId: j['clientId'] as String?,
      appendRandomSuffix: j['appendRandomSuffix'] as bool? ?? false,
      username: j['username'] as String? ?? '',
      authMode: enumByName(AuthMode.values, j['authMode'], AuthMode.password),
      sasTtlMinutes: (j['sasTtlMinutes'] as num?)?.toInt() ?? 60,
      keepAlive: (j['keepAlive'] as num?)?.toInt() ?? 60,
      cleanSession: j['cleanSession'] as bool? ?? true,
      sessionExpiry: (j['sessionExpiry'] as num?)?.toInt() ?? 0,
      autoReconnect: j['autoReconnect'] as bool? ?? true,
      connectTimeout: (j['connectTimeout'] as num?)?.toInt() ?? 10,
      allowUntrusted: j['allowUntrusted'] as bool? ?? false,
      alpn: j['alpn'] as String? ?? '',
      caCertPem: j['caCertPem'] as String? ?? '',
      clientCertPem: j['clientCertPem'] as String? ?? '',
      will: LastWill.fromJson(j['will'] as Map<String, dynamic>?),
      subscriptions: (j['subscriptions'] as List?)
          ?.map((e) => SubscriptionSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      decoders: (j['decoders'] as List?)
          ?.map((e) => CustomDecoder.fromJson(e as Map<String, dynamic>))
          .toList(),
      checks: (j['checks'] as List?)
          ?.map((e) => PayloadCheck.fromJson(e as Map<String, dynamic>))
          .toList(),
      responders: (j['responders'] as List?)
          ?.map((e) => ResponderRule.fromJson(e as Map<String, dynamic>))
          .toList(),
      alerts: (j['alerts'] as List?)
          ?.map((e) => AlertRule.fromJson(e as Map<String, dynamic>))
          .toList(),
      dashboardPages: (j['dashboardPages'] as List?)
          ?.map((e) => DashboardPage.fromJson(e as Map<String, dynamic>))
          .toList(),
      dashboard: (j['dashboard'] as List?)
          ?.map((e) => DashboardTile.fromJson(e as Map<String, dynamic>))
          .toList(),
      pinnedTopics: (j['pinnedTopics'] as List?)?.cast<String>().toList(),
      templates: (j['templates'] as List?)
          ?.map((e) => PublishTemplate.fromJson(e as Map<String, dynamic>))
          .toList(),
      sequences: (j['sequences'] as List?)
          ?.map((e) => PublishSequence.fromJson(e as Map<String, dynamic>))
          .toList(),
      topicNames: (j['topicNames'] as Map?)?.map(
        (k, v) => MapEntry('$k', '$v'),
      ),
      color: (j['color'] as num?)?.toInt() ?? 0xFF3F7CF4,
      readOnly: j['readOnly'] as bool? ?? false,
      production: j['production'] as bool? ?? false,
      lastConnected: j['lastConnected'] == null
          ? null
          : DateTime.tryParse(j['lastConnected'] as String),
    );
    p.applySecrets(j);
    return p;
  }

  /// A workspace with simulated traffic that needs no network.
  static ConnectionProfile demo() => ConnectionProfile(
    name: l10n.demoWorkspace,
    host: demoHost,
    port: 0,
    color: 0xFF7B61FF,
    dashboard: [
      DashboardTile(
        type: TileType.value,
        title: l10n.livingRoom,
        topic: 'home/livingroom/climate',
        field: 'temperature',
        unit: '°C',
      ),
      DashboardTile(
        type: TileType.toggle,
        title: l10n.lamp,
        topic: 'home/livingroom/lamp/state',
        field: 'state',
        commandTopic: 'home/livingroom/lamp/set',
      ),
      DashboardTile(
        type: TileType.chart,
        title: l10n.pumpPressure,
        topic: 'plant/hall-2/pump-07/pressure',
        unit: 'bar',
        wide: true,
      ),
    ],
  );

  /// Well known public brokers for quick testing.
  static List<ConnectionProfile> publicBrokers() => [
    ConnectionProfile(
      name: l10n.hivemqPublicBroker,
      host: 'broker.hivemq.com',
      port: 1883,
      color: 0xFFF5A623,
      subscriptions: [SubscriptionSpec(filter: 'mqtteye/#')],
    ),
    ConnectionProfile(
      name: l10n.eclipseMosquittoTest,
      host: 'test.mosquitto.org',
      port: 1883,
      color: 0xFF2BB673,
      subscriptions: [
        SubscriptionSpec(filter: r'$SYS/#'),
        SubscriptionSpec(filter: 'mqtteye/#'),
      ],
    ),
    ConnectionProfile(
      name: l10n.emqxPublicBroker,
      host: 'broker.emqx.io',
      port: 1883,
      version: MqttVersion.v5,
      color: 0xFF7B61FF,
      subscriptions: [SubscriptionSpec(filter: 'mqtteye/#')],
    ),
  ];
}
