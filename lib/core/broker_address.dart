import '../models/connection_profile.dart';

/// A broker address as people paste it: `mqtts://user:pw@host:8883/path`,
/// `host:1883`, `[::1]:1883` or just `host`.
class BrokerAddress {
  const BrokerAddress({
    required this.host,
    this.port,
    this.protocol,
    this.path,
    this.username,
    this.password,
  });

  final String host;
  final int? port;
  final MqttProtocol? protocol;
  final String? path;
  final String? username;
  final String? password;

  static const _schemes = {
    'mqtt': MqttProtocol.tcp,
    'tcp': MqttProtocol.tcp,
    'mqtts': MqttProtocol.tls,
    'ssl': MqttProtocol.tls,
    'tls': MqttProtocol.tls,
    'ws': MqttProtocol.ws,
    'wss': MqttProtocol.wss,
    'http': MqttProtocol.ws,
    'https': MqttProtocol.wss,
  };

  /// Null when [input] holds more than a host but can't be understood.
  static BrokerAddress? parse(String input) {
    final text = input.trim();
    final hasScheme = text.contains('://');
    if (!hasScheme && !text.contains(RegExp(r'[:/@]'))) {
      return text.isEmpty ? null : BrokerAddress(host: text);
    }
    // A bare IPv6 address has colons but no port.
    if (!hasScheme && RegExp(r'^[0-9a-fA-F:]+$').hasMatch(text)) {
      if (':'.allMatches(text).length > 1) return BrokerAddress(host: text);
    }
    final uri = Uri.tryParse(hasScheme ? text : 'x://$text');
    if (uri == null || uri.host.isEmpty) return null;
    final protocol = hasScheme ? _schemes[uri.scheme.toLowerCase()] : null;
    if (hasScheme && protocol == null) return null;
    int? port;
    try {
      port = uri.hasPort ? uri.port : protocol?.defaultPort;
    } on FormatException {
      return null;
    }
    String? user, pass;
    if (uri.userInfo.isNotEmpty) {
      final i = uri.userInfo.indexOf(':');
      String dec(String s) {
        try {
          return Uri.decodeComponent(s);
        } on ArgumentError {
          return s;
        }
      }

      user = dec(i < 0 ? uri.userInfo : uri.userInfo.substring(0, i));
      if (i >= 0) pass = dec(uri.userInfo.substring(i + 1));
    }
    return BrokerAddress(
      host: uri.host,
      port: port,
      protocol: protocol,
      path: uri.path.isEmpty || uri.path == '/'
          ? null
          : '${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}',
      username: user,
      password: pass,
    );
  }

  /// Whether traffic to [host] normally stays on the local network.
  static bool isLocal(String host) {
    final h = host.toLowerCase();
    return h == 'localhost' ||
        h.endsWith('.local') ||
        h.endsWith('.lan') ||
        h.endsWith('.home.arpa') ||
        !h.contains('.') && !h.contains(':') ||
        RegExp(r'^(127\.|10\.|192\.168\.|169\.254\.|172\.(1[6-9]|2\d|3[01])\.)')
            .hasMatch(h) ||
        h == '::1' ||
        h.startsWith('fe80:') ||
        h.startsWith('fd');
  }
}
