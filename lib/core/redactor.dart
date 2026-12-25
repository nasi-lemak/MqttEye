import 'dart:convert';
import 'dart:typed_data';

import '../models/mqtt_message.dart';

/// Kinds of content that can be hidden when messages leave the app.
enum Sensitive {
  /// Passwords, tokens, keys, certificates.
  secrets('secret'),

  /// E-mail addresses, phone numbers, names of people and accounts.
  personal('personal'),

  /// Coordinates and postal addresses.
  location('location'),

  /// IP and MAC addresses, Wi-Fi and host names.
  network('address'),

  /// Serial numbers, IMEI, UUIDs, Zigbee addresses.
  deviceIds('id'),

  /// Words the user listed.
  custom('hidden'),

  /// Binary payloads that can't be searched.
  unreadable('binary');

  const Sensitive(this.label);

  /// Used in the placeholder, e.g. `[secret]`. Part of the file format, so
  /// not translated.
  final String label;
}

/// What to hide.
class RedactionOptions {
  const RedactionOptions({
    this.kinds = const {
      Sensitive.secrets,
      Sensitive.personal,
      Sensitive.location,
      Sensitive.network,
      Sensitive.deviceIds,
      Sensitive.custom,
      Sensitive.unreadable,
    },
    this.words = const [],
    this.hideBroker = true,
  });

  final Set<Sensitive> kinds;

  /// Extra text to hide wherever it appears, ignoring case. A field or topic
  /// level with exactly this name has its value hidden too.
  final List<String> words;

  /// Leaves out the connection's name and the broker's address.
  final bool hideBroker;
}

/// A message as it will be written, and what was hidden in it.
class RedactedMessage {
  RedactedMessage(this.message, this.hidden, {this.payloadReplaced = false});

  final MqttMessageRecord message;

  /// How many places of each kind were hidden.
  final Map<Sensitive, int> hidden;

  /// True when the payload is no longer in its original format, because a
  /// binary payload was left out or written as JSON.
  final bool payloadReplaced;

  bool get changed => hidden.isNotEmpty || payloadReplaced;
}

/// Hides sensitive content in copies of messages. Never changes the originals.
///
/// Detection works on field names and on recognisable patterns. It can miss
/// things, which is why the app shows the result before anything is shared.
///
/// The same value gets the same number within one export (`[address-1]`), so
/// that devices can still be told apart. Secrets are not numbered.
class Redactor {
  Redactor(this.options)
    : _words = [
        for (final w in options.words)
          if (w.trim().isNotEmpty) w.trim(),
      ] {
    if (_words.isNotEmpty) {
      final sorted = [..._words]..sort((a, b) => b.length - a.length);
      _wordPattern = RegExp(
        sorted.map(RegExp.escape).join('|'),
        caseSensitive: false,
        unicode: true,
      );
    }
  }

  final RedactionOptions options;
  final List<String> _words;
  RegExp? _wordPattern;

  final _numbers = <Sensitive, Map<String, int>>{};
  Map<Sensitive, int> _hidden = {};

  bool _on(Sensitive k) => options.kinds.contains(k);

  String _mark(Sensitive kind, String original) {
    _hidden[kind] = (_hidden[kind] ?? 0) + 1;
    if (kind == Sensitive.secrets) {
      return '[${kind.label}]';
    }
    final known = _numbers.putIfAbsent(kind, () => {});
    final n = known.putIfAbsent(original.toLowerCase(), () => known.length + 1);
    return '[${kind.label}-$n]';
  }

  RedactedMessage redact(MqttMessageRecord m) {
    _hidden = {};
    final topic = this.topic(m.topic);
    final (payload, replaced) = _payload(m);
    final properties = {
      for (final e in m.userProperties.entries)
        _text(e.key): _byName(e.key, e.value) ?? _text(e.value),
    };
    final response = m.responseTopic == null
        ? null
        : this.topic(m.responseTopic!);
    final contentType = m.contentType == null ? null : _text(m.contentType!);
    var correlation = m.correlationData;
    if (correlation != null && options.kinds.isNotEmpty) {
      // Opaque bytes that only matter to the two parties.
      correlation = null;
      _hidden[Sensitive.unreadable] = (_hidden[Sensitive.unreadable] ?? 0) + 1;
    }
    if (_hidden.isEmpty && !replaced) return RedactedMessage(m, const {});
    return RedactedMessage(
      MqttMessageRecord(
        id: m.id,
        topic: topic,
        payload: payload,
        qos: m.qos,
        retain: m.retain,
        timestamp: m.timestamp,
        outgoing: m.outgoing,
        duplicate: m.duplicate,
        userProperties: properties,
        contentType: contentType,
        responseTopic: response,
        correlationData: correlation,
        messageExpiryInterval: m.messageExpiryInterval,
        payloadFormatUtf8: m.payloadFormatUtf8,
        restored: m.restored,
      ),
      _hidden,
      payloadReplaced: replaced,
    );
  }

  /// Hides sensitive parts of a topic, level by level, so that its structure
  /// stays.
  String topic(String topic) {
    if (_topics[topic] case (final shown, final hidden)?) {
      hidden.forEach((k, n) => _hidden[k] = (_hidden[k] ?? 0) + n);
      return shown;
    }
    final outer = _hidden;
    _hidden = {};
    final shown = _topicLevels(topic);
    if (_topics.length > 20000) _topics.clear();
    _topics[topic] = (shown, _hidden);
    final hidden = _hidden;
    _hidden = outer;
    hidden.forEach((k, n) => _hidden[k] = (_hidden[k] ?? 0) + n);
    return shown;
  }

  final _topics = <String, (String, Map<Sensitive, int>)>{};

  String _topicLevels(String topic) {
    final levels = topic.split('/');
    for (var i = 0; i < levels.length; i++) {
      final kind = _exact(levels[i]);
      levels[i] = kind != null ? _mark(kind, levels[i]) : _text(levels[i]);
    }
    return levels.join('/');
  }

  /// Free text, e.g. a file name or a broker address.
  String text(String s) {
    _hidden = {};
    return _text(s);
  }

  // --- Payloads -------------------------------------------------------------

  (Uint8List, bool) _payload(MqttMessageRecord m) {
    final d = m.decoded;
    if (d.isEmpty) return (m.payload, false);
    final name = m.topic.split('/').last;

    if (d.isBinary) {
      if (!_on(Sensitive.unreadable)) return (m.payload, false);
      _hidden[Sensitive.unreadable] = (_hidden[Sensitive.unreadable] ?? 0) + 1;
      return (_bytes('[binary, ${m.payload.length} bytes]'), true);
    }

    if (d.isJson) {
      final before = _hidden.values.fold(0, (a, b) => a + b);
      final out = _json(d.json, name, 0);
      final changed = _hidden.values.fold(0, (a, b) => a + b) != before;
      if (d.isStructured) {
        // The packed form can't be rewritten: the readable form replaces it.
        if (!_on(Sensitive.unreadable) && !changed) return (m.payload, false);
        return (_bytes(jsonEncode(out)), true);
      }
      // A plain number or word stays plain.
      if (changed) {
        final plain = out is String && !d.text!.trimLeft().startsWith('"');
        return (_bytes(plain ? out : jsonEncode(out)), false);
      }
      // Duplicate names and the like are only visible in the raw text.
      final raw = _text(d.text!);
      return raw == d.text ? (m.payload, false) : (_bytes(raw), false);
    }

    final text = d.text!;
    final out = _byName(name, text) ?? _text(text);
    if (d.isStructured) return (_bytes(out), true);
    return out == text ? (m.payload, false) : (_bytes(out), false);
  }

  static Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

  Object? _json(Object? v, String name, int depth) {
    if (v == null || v is bool) return v;
    if (depth > 64) return _mark(Sensitive.unreadable, '$v');
    if (v is Map) {
      final all = _kindOfName(name, container: true);
      final pair = _on(Sensitive.location) && _isPosition(v);
      final out = <String, Object?>{};
      v.forEach((k, value) {
        final key = '$k';
        final kind =
            all ??
            (pair && _coordinate.hasMatch(key) ? Sensitive.location : null);
        var shown = topic(key);
        // Two different names must not become one.
        while (out.containsKey(shown)) {
          shown = '$shown\u200b';
        }
        out[shown] = kind == null
            ? _json(value, key, depth + 1)
            : _hideAll(value, kind);
      });
      return out;
    }
    if (v is List) {
      final kind =
          _kindOfName(name, container: true) ??
          (_on(Sensitive.location) && _coordinateList.hasMatch(name)
              ? Sensitive.location
              : null);
      return [
        for (final e in v)
          kind == null ? _json(e, name, depth + 1) : _hideAll(e, kind),
      ];
    }
    final s = '$v';
    if (_byName(name, s, number: v is num) case final hidden?) return hidden;
    if (v is num) {
      // A phone or card number written as a number, or a listed word.
      final t = _wordPattern == null ? s : _applyWords(s);
      return t == s ? v : t;
    }
    // JSON inside a string is common.
    final t = s.trimLeft();
    if (t.startsWith('{') || t.startsWith('[')) {
      try {
        final inner = jsonDecode(s);
        final before = _hidden.values.fold(0, (a, b) => a + b);
        final out = _json(inner, name, depth + 1);
        if (_hidden.values.fold(0, (a, b) => a + b) != before) {
          return jsonEncode(out);
        }
      } on FormatException {
        // Ordinary text.
      }
    }
    return _text(s);
  }

  /// Hides every value below [v].
  Object? _hideAll(Object? v, Sensitive kind) => switch (v) {
    null || bool() || '' => v,
    Map() => {for (final e in v.entries) '${e.key}': _hideAll(e.value, kind)},
    List() => [for (final e in v) _hideAll(e, kind)],
    _ => _mark(kind, '$v'),
  };

  // --- Names ----------------------------------------------------------------

  /// The placeholder for [value] when the field [name] says what it is.
  String? _byName(String name, String value, {bool number = false}) {
    final v = value.trim();
    if (v.isEmpty || _harmless.hasMatch(v)) return null;
    if (_words.any((w) => w.toLowerCase() == name.toLowerCase()) &&
        _on(Sensitive.custom)) {
      return _mark(Sensitive.custom, v);
    }
    final kind = _kindOfName(name);
    if (kind == null) return null;
    // A pin is usually a connector, a key usually a button.
    final n = _normal(name);
    if (n == 'pin' && v.length < 4) return null;
    if ((n == 'key' || n == 'code') && v.length < 16) return null;
    // Texts such as a whole JSON document or a sentence are searched instead.
    if (kind != Sensitive.secrets && v.length > 200) return null;
    return _mark(kind, v);
  }

  static final _harmless = RegExp(
    r'^(true|false|on|off|yes|no|null|none|unknown|n/?a|\*+|\[[a-z]+(-\d+)?\])$',
    caseSensitive: false,
  );

  static final _cache = <String, String>{};

  /// `apiKey`, `API-Key` and `api_key` all become `api_key`.
  static String _normal(String name) {
    if (_cache.length > 5000) _cache.clear();
    return _cache.putIfAbsent(
      name,
      () => name
          .replaceAllMapped(
            RegExp(r'([a-z0-9])([A-Z])|([A-Z]+)([A-Z][a-z])'),
            (m) => m[1] != null ? '${m[1]}_${m[2]}' : '${m[3]}_${m[4]}',
          )
          .replaceAll(RegExp(r'[^A-Za-z0-9\u0080-\uffff]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '')
          .toLowerCase(),
    );
  }

  static final _secretName = RegExp(
    r'(^|_)(password|passwd|passwort|passphrase|passcode|pwd|pass|psk|secret|'
    r'secrets|token|tokens|jwt|credential|credentials|cookie|authorization|'
    r'auth|bearer|otp|pin|signature|sas|katalaluan|kata_laluan|密码|口令)$'
    r'|(^|_)(api|access|private|secret|encryption|shared|network|nwk|app|'
    r'session|master|link|auth|device|account|client|install|wpa|wep|s|'
    r'nwks|apps|joineu_app)_?s?_?key(_?\d+)?$'
    r'|(^|_)(apikey|appkey|nwkkey|appskey|nwkskey|privatekey|secretkey|'
    r'accesskey|networkkey|install_?code|network_?key)$'
    r'|^(key|code)$|(^|_)(password|passwd|secret|token)_',
    caseSensitive: false,
  );

  static final _personalName = RegExp(
    r'(^|_)(e_?mail|mail|phone|telephone|mobile|msisdn|user|username|user_name|'
    r'login|first_?name|last_?name|full_?name|surname|owner|driver|patient|'
    r'customer|person|contact|birthday|birth_?date|dob|ssn|nric|passport|'
    r'licen[sc]e_?plate|plate|vin|iban|card_?number|nama|telefon|emel|'
    r'姓名|手机|电话|邮箱|用户名|身份证)$',
    caseSensitive: false,
  );

  static final _locationName = RegExp(
    r'(^|_)(lat|latitude|lon|lng|long|longitude|geohash|gps|coordinates?|'
    r'position_gps|address|street|postcode|postal_?code|zip|zip_?code|city|'
    r'alamat|poskod|经度|纬度|地址)$',
    caseSensitive: false,
  );

  static final _networkName = RegExp(
    r'(^|_)(ip|ipv4|ipv6|ip_?addr(ess)?|mac|mac_?addr(ess)?|bssid|ssid|essid|'
    r'wifi_?ssid|host|host_?name|gateway|dns|subnet|netmask)\d?$',
    caseSensitive: false,
  );

  static final _deviceName = RegExp(
    r'(^|_)(serial|serial_?(no|number)|sn|imei|imsi|iccid|meid|udid|uuid|guid|'
    r'dev_?eui|join_?eui|app_?eui|ieee_?addr(ess)?|chip_?id|hardware_?id|'
    r'unique_?id|client_?id|device_?id|dev_?id|序列号)$',
    caseSensitive: false,
  );

  final _names = <(String, bool), Sensitive?>{};

  Sensitive? _kindOfName(String name, {bool container = false}) {
    if (name.isEmpty || name.length > 80) return null;
    if (_names.length > 5000) _names.clear();
    final known = (name, container);
    if (_names.containsKey(known)) return _names[known];
    return _names[known] = _findKind(name, container);
  }

  Sensitive? _findKind(String name, bool container) {
    if (_on(Sensitive.custom) &&
        _words.any((w) => w.toLowerCase() == name.toLowerCase())) {
      return Sensitive.custom;
    }
    final n = _normal(name);
    if (_on(Sensitive.secrets) && _secretName.hasMatch(n)) {
      // "key" and "auth" also name groups of harmless settings.
      if (container && (n == 'key' || n == 'code' || n == 'pin')) return null;
      return Sensitive.secrets;
    }
    // "ip_address" is about the network, not about a street.
    if (_networkName.hasMatch(n)) {
      return _on(Sensitive.network) && !container ? Sensitive.network : null;
    }
    if (_deviceName.hasMatch(n)) {
      return _on(Sensitive.deviceIds) && !container
          ? Sensitive.deviceIds
          : null;
    }
    if (_on(Sensitive.location) && _locationName.hasMatch(n)) {
      return Sensitive.location;
    }
    // A group called "user" or "owner" is searched field by field.
    if (!container && _on(Sensitive.personal) && _personalName.hasMatch(n)) {
      return Sensitive.personal;
    }
    return null;
  }

  static final _coordinate = RegExp(
    r'^(x|y|z|lat.*|lon.*|lng|alt.*|heading|accuracy)$',
    caseSensitive: false,
  );
  static final _coordinateList = RegExp(
    r'^(coordinates?|position|location|gps|latlng|latlon|lnglat|geo)$',
    caseSensitive: false,
  );

  static bool _isPosition(Map<Object?, Object?> m) {
    bool has(String p) =>
        m.keys.any((k) => RegExp('^$p', caseSensitive: false).hasMatch('$k'));
    return has('lat') && (has('lon') || has('lng'));
  }

  // --- Patterns -------------------------------------------------------------

  /// The kind of a topic level or name that is sensitive as a whole.
  Sensitive? _exact(String s) {
    final mac = _on(Sensitive.network) && _bareMac.hasMatch(s);
    return mac ? Sensitive.network : null;
  }

  // Twelve hex digits with at least one letter and one digit, as used in
  // topics: a4c1389f02be, also behind a name such as shelly1-A4CF12F45E31.
  static final _bareMac = RegExp(r'^(?=.*\d)(?=.*[A-Fa-f])[0-9A-Fa-f]{12}$');

  static const _value =
      r'''("(?:[^"\\]|\\.){0,2000}"|'(?:[^'\\]|\\.){0,2000}'|[^\s"',;&}\]]+)''';

  /// `password=x`, `"token": "x"`, `Authorization: Bearer x`.
  static final _assignment = RegExp(
    r'''(["']?)([A-Za-z_\u4e00-\u9fff][\w.\-\u4e00-\u9fff]{0,60})\1(\s*[=:]\s*)'''
    '$_value',
    unicode: true,
  );

  /// `Password: two words`, up to the end of the line or the next separator.
  static final _spoken = RegExp(
    r'([\w\-]{0,40}(?:password|passwd|passphrase|secret|token|psk))'
    r'(\s{0,8}:\s{1,8})([^\r\n,;&}"'
    "'"
    r'\[\s][^\r\n,;&}"]*)',
    caseSensitive: false,
  );

  // A long run without a match must stay linear: patterns start at a boundary
  // and have bounded parts. The text in the middle must occur for the pattern
  // to match: most payloads contain none of them and are done quickly.
  static final _patterns = <(Sensitive, String, RegExp)>[
    (
      Sensitive.secrets,
      '-----BEGIN',
      RegExp(r'-----BEGIN [A-Z0-9 ]+-----[\s\S]*?(-----END [A-Z0-9 ]+-----|$)'),
    ),
    (
      Sensitive.secrets,
      '',
      RegExp(r'\b(Bearer|Basic|Digest)\s+[A-Za-z0-9+/=._~\-]{8,}'),
    ),
    (
      Sensitive.secrets,
      'eyJ',
      RegExp(r'\beyJ[A-Za-z0-9_\-]{6,}\.[A-Za-z0-9_\-]+(\.[A-Za-z0-9_\-]*)?'),
    ),
    // Name and password in an address: mqtt://name:password@host
    (Sensitive.secrets, '://', RegExp(r'(?<=://)[^\s/@"]+(?=@)')),
    (
      Sensitive.secrets,
      '',
      RegExp(
        r'\b(AKIA|ASIA)[A-Z0-9]{16}\b|\b(sk|pk|rk)[_-](live|test|proj|ant)[\w\-]{10,}'
        r'|\bgh[pousr]_[A-Za-z0-9]{20,}|\bgithub_pat_\w{20,}|\bxox[abprs]-[\w\-]{10,}'
        r'|\bAIza[\w\-]{30,}|\bglpat-[\w\-]{15,}',
      ),
    ),
    (
      Sensitive.personal,
      '@',
      RegExp(
        r'(?<![A-Za-z0-9._%+\-])[A-Za-z0-9._%+\-]{1,64}@'
        r'[A-Za-z0-9\-]{1,63}(\.[A-Za-z0-9\-]{1,63}){1,8}',
      ),
    ),
    // International form only: other digits are more often measurements.
    (
      Sensitive.personal,
      '+',
      RegExp(r'(?<![\w.+])\+\d[\d \-()]{7,17}\d(?![\w.])'),
    ),
    (Sensitive.location, '\$G', RegExp(r'\$G[A-Z]{4},[^\r\n"]*')),
    (
      Sensitive.location,
      '.',
      RegExp(
        r'(?<![\d.])-?\d{1,2}\.\d{4,}\s*[,; ]\s*-?\d{1,3}\.\d{4,}(?![\d.])',
      ),
    ),
    (
      Sensitive.deviceIds,
      '-',
      RegExp(
        r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
      ),
    ),
    (Sensitive.deviceIds, '0x', RegExp(r'\b0x[0-9a-fA-F]{16}\b')),
    (
      Sensitive.network,
      '',
      RegExp(r'\b[0-9A-Fa-f]{2}([:\-])([0-9A-Fa-f]{2}\1){4}[0-9A-Fa-f]{2}\b'),
    ),
    (
      Sensitive.network,
      '.',
      RegExp(r'(?<![\w.])(\d{1,3}\.){3}\d{1,3}(?![\w.]*\d\.)(?!\w)'),
    ),
    (
      Sensitive.network,
      ':',
      RegExp(
        r'(?<![\w:])(([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}'
        r'|([0-9A-Fa-f]{1,4}:){1,7}:([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4}){0,6})?'
        r'|::[0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4}){0,6})(%\w+)?(?![\w:])',
      ),
    ),
    // A MAC address at the end of a device name: shelly1-A4CF12F45E31.
    (
      Sensitive.network,
      '',
      RegExp(
        r'(?<=[A-Za-z0-9][_\-])(?=[0-9A-Fa-f]*\d)(?=[0-9A-Fa-f]*[A-Fa-f])[0-9A-Fa-f]{12}\b',
      ),
    ),
  ];

  /// Long mixed codes are more often keys than anything else.
  static final _code = RegExp(
    r'(?<![\w+/=\-\[])[A-Za-z0-9+/_\-]{32,}={0,2}(?![\w+/])',
  );

  String _text(String s) {
    if (s.isEmpty) return s;
    var out = _applyWords(s);
    // Shorter than anything the patterns can find.
    if (out.length < 5) return out;
    for (final (kind, needle, pattern) in _patterns) {
      if (!_on(kind) || !out.contains(needle)) continue;
      out = out.replaceAllMapped(pattern, (m) => _mark(kind, m[0]!));
    }
    if (_on(Sensitive.secrets) && out.contains(':')) {
      out = out.replaceAllMapped(
        _spoken,
        (m) => _harmless.hasMatch(m[3]!.trim())
            ? m[0]!
            : '${m[1]}${m[2]}${_mark(Sensitive.secrets, m[3]!)}',
      );
    }
    if (out.contains('=') || out.contains(':')) {
      out = out.replaceAllMapped(_assignment, (m) {
        final raw = m[4]!;
        final quote = raw.startsWith('"') || raw.startsWith("'") ? raw[0] : '';
        final value = quote.isEmpty ? raw : raw.substring(1, raw.length - 1);
        final hidden = _byName(m[2]!, value);
        return hidden == null
            ? m[0]!
            : '${m[1]}${m[2]}${m[1]}${m[3]}$quote$hidden$quote';
      });
    }
    if (_on(Sensitive.secrets) && out.length >= 32) {
      out = out.replaceAllMapped(_code, (m) {
        final v = m[0]!;
        final mixed =
            RegExp(r'\d').hasMatch(v) && RegExp('[A-Za-z]').hasMatch(v);
        // Words joined by slashes or dashes are paths and names.
        final words = RegExp(r'[/_\-]').allMatches(v).length * 6 > v.length;
        return mixed && !words ? _mark(Sensitive.secrets, v) : v;
      });
    }
    return out;
  }

  String _applyWords(String s) {
    final p = _wordPattern;
    if (p == null || !_on(Sensitive.custom)) return s;
    return s.replaceAllMapped(p, (m) => _mark(Sensitive.custom, m[0]!));
  }
}
