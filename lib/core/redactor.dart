import 'dart:convert';
import 'dart:typed_data';

import 'json_text.dart';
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

  /// People named in a field, to recognise them in text and topics as well:
  /// "ask Tan Wei Ming", `badge/tan.wei.ming`.
  final _people = <String>{};
  RegExp? _peoplePattern;

  /// Whether [m] may name someone. Looking at these messages first makes the
  /// order of the messages irrelevant.
  bool mayName(MqttMessageRecord m) {
    final t = m.decoded.text;
    return _on(Sensitive.personal) &&
        t != null &&
        t.length < 100000 &&
        _nameHint.hasMatch(t);
  }

  static final _nameHint = RegExp(
    r'name|nama|driver|operator|owner|patient|person|visitor|employee|staff|'
    r'technician|engineer|inspector|supervisor|customer|guest|contact|signed|'
    r'pemandu|pekerja|pelawat|pelanggan|pesakit|juruteknik|penyelia|'
    r'[姓名司机员工访客联系人]',
    caseSensitive: false,
  );

  static final _spelled = RegExp(r'^[a-z]+(?:[ ._-][a-z]+)+$');

  void _remember(String name) {
    if (name.length < 5 || _people.length >= 500) return;
    if (!name.contains(' ') || !_fullName.hasMatch(name)) return;
    if (!_people.add(name)) return;
    final all = _people.toList()..sort((a, b) => b.length - a.length);
    _peoplePattern = RegExp(
      '(?<![A-Za-z])(?:${all.map((n) => n.split(' ').map(RegExp.escape).join('[ ._-]')).join('|')})(?![A-Za-z])',
      caseSensitive: false,
    );
  }

  String _mark(Sensitive kind, String original) {
    if (kind == Sensitive.personal) _remember(original);
    _hidden[kind] = (_hidden[kind] ?? 0) + 1;
    if (kind == Sensitive.secrets) {
      return '[${kind.label}]';
    }
    final known = _numbers.putIfAbsent(kind, () => {});
    var key = original.toLowerCase();
    // siti.aminah is Siti Aminah.
    if (kind == Sensitive.personal && _spelled.hasMatch(key)) {
      key = key.replaceAll(RegExp('[._-]'), ' ');
    }
    final n = known.putIfAbsent(key, () => known.length + 1);
    return '[${kind.label}-$n]';
  }

  static String placeholder(Sensitive kind) => '[${kind.label}]';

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

  /// A message text the user wrote, e.g. of a saved message, sent to [topic].
  String payloadText(String topic, String text) => utf8.decode(
    redact(
      MqttMessageRecord(
        id: 0,
        topic: topic,
        payload: _bytes(text),
        qos: 0,
        retain: false,
        timestamp: DateTime(2000),
      ),
    ).message.payload,
  );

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
    final names = topic.split('/');
    final levels = [...names];
    for (var i = 0; i < levels.length; i++) {
      final kind =
          _exact(names[i]) ??
          (i > 0 ? _afterLevel(names[i - 1], names[i], first: i == 1) : null);
      levels[i] = kind != null
          ? _mark(kind, levels[i])
          : _text(levels[i], name: true);
    }
    return levels.join('/');
  }

  /// `users/siti`, `token/abc123`: the level before says what this one is.
  Sensitive? _afterLevel(String before, String level, {required bool first}) {
    if (level.length < 2 || _topicWord.hasMatch(level)) return null;
    if (_on(Sensitive.personal) &&
        (_personLevel.hasMatch(before) ||
            first && before.toLowerCase() == 'owntracks')) {
      return Sensitive.personal;
    }
    final kind = _kindOfName(before);
    return (kind == Sensitive.secrets || kind == Sensitive.deviceIds) &&
            level.length >= 4 &&
            level.contains(RegExp(r'\d'))
        ? kind
        : null;
  }

  static final _personLevel = RegExp(
    r'^(users?|persons?|people|owners?|drivers?|patients?|employees?|staff|'
    r'customers?|members?|residents?|tenants?|guests?|visitors?|students?|'
    r'workers?|phones?|mobiles?|e?mails?|badges?|operators?|pemandu|pekerja|pelawat|pengguna|pesakit|pelanggan|用户|患者)$',
    caseSensitive: false,
  );

  /// What stands in this place without naming anyone.
  static final _topicWord = RegExp(
    r'^(status|state|set|get|cmd|command|config|info|events?|list|count|'
    r'online|offline|updates?|requests?|responses?|login|logout|settings|'
    r'location|position|all|new|add|delete|remove|availability|available|data|'
    r'raw|in|out|up|down|attributes|telemetry|changed?|errors?|results?|'
    r'total|active|present|presence|home|refresh|renew|expired|valid|\+|#)$',
    caseSensitive: false,
  );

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
        return (_bytes(JsonText.encode(out)), true);
      }
      // A plain number or word stays plain.
      if (changed) {
        final plain = out is String && !d.text!.trimLeft().startsWith('"');
        return (_bytes(plain ? out : JsonText.encode(out)), false);
      }
      if (d.json is num) return (m.payload, false);
      // Duplicate names and the like are only visible in the raw text.
      final raw = _text(d.text!);
      if (raw == d.text) return (m.payload, false);
      return (_bytes(_asJson(raw)), false);
    }

    final text = d.text!;
    final out = _byName(name, text) ?? _text(text);
    if (d.isStructured) return (_bytes(out), true);
    return out == text ? (m.payload, false) : (_bytes(out), false);
  }

  /// [raw] is JSON in which some text was replaced, maybe a number.
  static String _asJson(String raw) {
    for (final t in [
      raw,
      raw.replaceAllMapped(_bareMark, (m) => '"${m[0]}"'),
    ]) {
      try {
        jsonDecode(t);
        return t;
      } on FormatException {
        // Next.
      }
    }
    return jsonEncode(raw);
  }

  static final _bareMark = RegExp(
    r'(?<=[:\[,]\s{0,3})\[[a-z]+(-\d+)?\](?=\s*[,}\]])',
  );

  static Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

  Object? _json(Object? v, String name, int depth) {
    if (v == null || v is bool) return v;
    if (depth > 64) return _mark(Sensitive.unreadable, '$v');
    if (v is Map) {
      final all = _kindOfName(name, container: true);
      final pair =
          _on(Sensitive.location) && (_isPosition(v) || _isPlace(name, v));
      final person = _on(Sensitive.personal) && _isPerson(name, v);
      final named = _namedValue(v);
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
        out[shown] = kind != null
            ? _hideAll(value, kind)
            // {"name":"password","value":"x"}
            : named != null && _valueName.hasMatch(key)
            ? (value is Map || value is List
                  ? _json(value, named, depth + 1)
                  : _json(value, _kindOfName(key) == null ? named : key, depth))
            : person && value is String && _givenName.hasMatch(_normal(key))
            ? _hideAll(value, Sensitive.personal)
            : _json(value, key, depth + 1);
      });
      return out;
    }
    // ["password","x"]
    if (v case [final String a, final String b]
        when _kindOfName(a) != null && _kindOfName(b) == null) {
      return [a, _json(b, a, depth + 1)];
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
    final number = v is num || v is JsonNumber;
    if (_byName(name, s, number: number) case final hidden?) return hidden;
    if (number) {
      // A card number written as a number, or a listed word.
      final t = _checkedNumbers(_applyWords(s), phones: false);
      return t == s ? v : t;
    }
    // JSON inside a string is common.
    final t = s.trimLeft();
    if (t.startsWith('{') || t.startsWith('[')) {
      try {
        final inner = JsonText.decode(s);
        final before = _hidden.values.fold(0, (a, b) => a + b);
        final out = _json(inner, name, depth + 1);
        if (_hidden.values.fold(0, (a, b) => a + b) != before) {
          return JsonText.encode(out);
        }
      } on FormatException {
        // Ordinary text.
      }
    }
    return _text(s);
  }

  /// The field a generic `value` belongs to, when its name is sensitive.
  String? _namedValue(Map<Object?, Object?> v) {
    for (final k in v.keys) {
      if (!_nameName.hasMatch('$k')) continue;
      final name = v[k];
      if (name is String && _kindOfName(name) != null) return name;
    }
    return null;
  }

  static final _nameName = RegExp(
    r'^(name|key|field|id|param|parameter|property|attribute|setting|label|n|k)$',
    caseSensitive: false,
  );
  static final _valueName = RegExp(
    r'^((new|old|current|previous|string|int|long|raw)_?(value)?|value|val|v|'
    r'data|content|from|to|before|after)$',
    caseSensitive: false,
  );

  /// A name on its own is mostly that of a device. Next to a birthday or an
  /// e-mail address it is that of a person.
  bool _isPerson(String name, Map<Object?, Object?> v) =>
      _personalName.hasMatch(_normal(name)) ||
      // Not a door contact: {"contact":true}
      v.entries.any(
        (e) =>
            e.value is! bool &&
            _kindOfName('${e.key}') == Sensitive.personal &&
            _isPersonalValue(_normal('${e.key}'), '${e.value ?? ''}'),
      );

  static final _givenName = RegExp(r'^(name|nama|title|display_name|名字|名称)$');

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
    final n = _normal(name);
    if (kind == null) {
      // A MAC address without separators.
      return _on(Sensitive.network) &&
              _addressName.hasMatch(n) &&
              _bareMac.hasMatch(v)
          ? _mark(Sensitive.network, v)
          : null;
    }
    if (kind == Sensitive.personal && !_isPersonalValue(n, v)) return null;
    if (n == 'uid' && v.length < 4) return null;
    if (kind == Sensitive.secrets && !_isSecretValue(n, v, number)) return null;
    // Texts such as a whole JSON document or a sentence are searched instead.
    if (kind != Sensitive.secrets && v.length > 200) return null;
    return _mark(kind, v);
  }

  static final _addressName = RegExp(
    r'(^|_)(addr|address|dev|device|node|from|to|src|dst|source|target|id)$',
  );

  static bool _isPersonalValue(String name, String v) => switch (name) {
    // Where a camera looks, or the number of a payment card.
    'pan' => RegExp(r'\d').allMatches(v).length >= 12,
    // A door contact, or a person.
    'contact' => !RegExp(
      r'^(open(ed)?|closed?|clear|detected|\d)$',
      caseSensitive: false,
    ).hasMatch(v),
    // The temperature of a heating plate, or a number plate.
    'plate' || 'plat' => double.tryParse(v) == null,
    // Often a mode or a company; a person has a name or an account.
    'operator' ||
    'technician' ||
    'engineer' ||
    'inspector' ||
    'supervisor' => _fullName.hasMatch(v) || v.contains('@'),
    'card' || 'badge' => v.length >= 4 && v.contains(RegExp(r'\d')),
    _ when name.endsWith('_card') => v.length >= 4 && v.contains(RegExp(r'\d')),
    _ => true,
  };

  static final _fullName = RegExp(
    r'^[A-Z][a-z\u00c0-\u024f\u2019]+(?: (?:binti|bin|van|de|al|[A-Z]\.|[A-Z][a-z\u00c0-\u024f\u2019]*)){1,5}$'
    r'|^[\u4e00-\u9fff]{2,4}$',
  );

  static final _fewDigits = RegExp(r'^\d{1,3}$');

  /// Short names mean several things; the value decides.
  static bool _isSecretValue(String name, String v, bool number) =>
      switch (name) {
        // How many tests passed, how many tokens a model used.
        'pass' when _fewDigits.hasMatch(v) => false,
        _ when number && name.endsWith('tokens') => false,
        // The number of an alarm.
        _ when name.endsWith('_code') && _fewDigits.hasMatch(v) => false,
        // A connector on a board, or what opens the door.
        'pin' => v.length >= 3,
        // An error code, or what disarms the alarm: four to eight digits are
        // hidden. Better one error code too many.
        'code' => v.length >= 16 || RegExp(r'^\d{4,8}$').hasMatch(v),
        // A button, or a key.
        'key' || 'kunci' =>
          v.length >= 16 ||
              v.length >= 6 &&
                  RegExp(r'^[^\s_\-.]*$').hasMatch(v) &&
                  RegExp(r'\d').hasMatch(v) &&
                  RegExp(r'[A-Za-z]').hasMatch(v) &&
                  (v.length >= 10 || RegExp(r'[^\w]').hasMatch(v)),
        // A pulse width, or a password.
        'pw' => !number,
        _ => true,
      };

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
    r'(^|_)(pass_?word|p_ssword|令牌|passwd|passwort|passphrase|passcode|pwd|pass|psk|secret|'
    r'secrets|token|tokens|jwt|credential|credentials|cookie|authorization|'
    r'auth|bearer|otp|pin|signature|sas|katalaluan|kata_laluan|密码|口令)$'
    r'|(^|_)(api|access|private|secret|encryption|shared|network|nwk|app|'
    r'session|master|link|auth|device|account|client|install|wpa|wep|s|'
    r'nwks|apps|joineu_app)_?s?_?key(_?\d+)?$'
    r'|(^|_)(apikey|appkey|nwkkey|appskey|nwkskey|privatekey|secretkey|'
    r'accesskey|networkkey|install_?code|network_?key)$'
    r'|^(key|code|kunci)$'
    // Wherever they stand, also numbered or glued on: wifi_pw, password2.
    r'|(^|_)([a-z]{0,12}(pass_?word|p_ssword|passwd|passwort|kennwort|passphrase|passcode)|'
    r'pwd|pw|(wifi|wlan|user|mqtt|admin|root|login|ap|sta|web)pw|psk|secrets?|'
    r'tokens?|jwt|credentials?|creds|otp|totp|mfa|twofa|cvv|cvc|pin_?code)'
    r'\d*(_|$)'
    r'|(^|_)(wifi|wlan|ssh|tls|ssl|hmac|signing|user|admin|hook|enc|aes|ota|'
    r'mqtt|broker|pre_?shared|security|login)_?key\d*$'
    r'|(^|_)(door|access|unlock|lock|user|alarm|security|entry|gate|disarm|arm|'
    r'verification|confirmation|pairing|setup|master|reset|auth|sms|login)_?'
    r'(code|pin)\d*$'
    r'|密码|口令|密钥|验证码|令牌'
    // Spanish, French, Portuguese, Italian, Dutch, Turkish, Indonesian.
    r'|(^|_)(contrase(ñ|n)a|mot_?de_?passe|mdp|senha|wachtwoord|sifre|şifre|'
    r'sandi|kata_?sandi|clave|heslo|hasło|haslo|пароль)\d*(_|$)',
    caseSensitive: false,
  );

  static final _personalName = RegExp(
    r'(^|_)(e_?mail|mail|phone|telephone|mobile|msisdn|user|username|user_name|'
    r'sender|card|login|first_?name|last_?name|full_?name|surname|owner|driver|patient|'
    r'customer|person|contact|birthday|birth_?date|dob|ssn|nric|passport|'
    r'licen[sc]e_?plate|plate|vin|iban|card_?number|nama|telefon|emel|'
    r'date_of_birth|birth|geburtsdatum|tarikh_lahir|my_?kad|ic_?(no|number)|'
    r'no_?(ic|kp)|number_?plate|plate_?(no|number)|reg_?(no|number)|'
    r'(vehicle|car|truck|lorry|van)_?(no|number|reg|plate|registration)|'
    r'(no|nombor)_?(plat|kenderaan|kereta|lori|pendaftaran)|plat|'
    r'pemandu|pengguna|pekerja|pelawat|pelanggan|pesakit|juruteknik|penyelia|'
    r'operator|technician|engineer|inspector|supervisor|signed_?by|'
    r'司机|驾驶员|操作员|员工|访客|技术员|'
    r'registration|rfid|badge|badge_?(no|id|number)|card_?(no|id|uid)|pan|'
    r'姓名|手机|手机号|电话|邮箱|用户|用户名|身份证|身份证号|车牌|车牌号)$'
    r'|(^|_)(user|owner|driver|patient|customer|person|employee|staff|member|'
    r'visitor|guest|tenant|resident|student|worker|child|parent|contact)'
    r'(_(first|last|full))?_?(name|id|no|nr|number|code|e_?mail|phone|address)$',
    caseSensitive: false,
  );

  static final _locationName = RegExp(
    r'(^|_)(lat|latitude?|latitud|lon|lng|long|longitude?|longitud|'
    r'breitengrad|l(ä|ae)ngengrad|geohash|gps|coordinates?|'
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
    r'uid|dev_?addr|dev_?eui|join_?eui|app_?eui|ieee_?addr(ess)?|chip_?id|hardware_?id|'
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

  /// `loc: {x, y}` is where something is on a map or a floor plan. Not
  /// "position": that is also a motor or a blind.
  static final _place = RegExp(r'^(loc|location|gps|geo)$');
  static bool _isPlace(String name, Map<Object?, Object?> m) =>
      _place.hasMatch(name.toLowerCase()) &&
      m.containsKey('x') &&
      m.containsKey('y');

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
      r'''(\[[a-z]+(?:-\d+)?\]|"(?:[^"\\]|\\.){0,2000}"|'(?:[^'\\]|\\.){0,2000}'|[^\s"',;&}\]]+)''';

  /// `password=x`, `"token": "x"`, `Authorization: Bearer x`.
  static final _assignment = RegExp(
    r'''(["']?)([A-Za-z_\u4e00-\u9fff][\w.\-\u4e00-\u9fff]{0,60})\1(\s*[=:](?!//)\s*)'''
    '$_value',
    unicode: true,
  );

  /// `Password: two words`, up to the end of the line or the next separator.
  static final _spoken = RegExp(
    r'([\w\-]{0,40}(?:password|passwd|passphrase|secret|token|psk))'
    // `password=two words`, but not `password=x user=y`.
    r'(\s{0,8}:\s{1,8}|=(?=[^\s"=]{1,60} [^\r\n=]{1,200}(?:[\r\n]|$)))([^\r\n,;&}"'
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
    (
      Sensitive.personal,
      '00',
      RegExp(r'(?<![\w.\-+])00[1-9]\d{9,12}(?![\w.\-])'),
    ),
    // mosquitto_pub -u name -P password
    (
      Sensitive.secrets,
      ' -',
      RegExp(
        r'(?<= (?:-P|--pw|--password)[ =])(?!\d{1,5}(?:\s|$))[^\s]{1,100}',
      ),
    ),
    // login bob / Hunter9
    (
      Sensitive.secrets,
      '/',
      RegExp(
        r'(?<=\b(?:login|logon|credentials|creds):? [^\s/]{1,40} ?/ ?)[^\s/"]{4,100}',
        caseSensitive: false,
      ),
    ),
    // mqtt://plc-7:1883 and pump.plant.example.com. Whole names only: what
    // comes before "@" is dealt with above.
    (
      Sensitive.network,
      '://',
      RegExp(
        r'(?<=://|://\[secret\]@)[A-Za-z0-9\u00a1-\uffff][\w.\-\u00a1-\uffff]{0,252}',
      ),
    ),
    // 48°51'30.1"N 2°17'40.2"E
    (
      Sensitive.location,
      '°',
      RegExp(
        r'''\d{1,3}°\s?\d{1,2}[\'′’]\s?(?:\d{1,2}(?:[.,]\d{1,6})?\s?\\?(?:"|″|”|\'\'))?\s?[NSEWO]\b''',
      ),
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

  static final _dotWord = RegExp(r'\.[a-z]{2}');

  /// pump.plant.example.com, mqtt.acme.com.hk. Endings that mean nothing else.
  static final _host = RegExp(
    r'(?<![\w.\-@/$])(?:[A-Za-z0-9_][A-Za-z0-9_\-]{0,62}\.){1,6}'
    r'(?:com|org|edu|gov|cloud|(?:com|net|org|edu|gov|co|ac)\.[a-z]{2})'
    r'(?![\w\-(]|\.\w)',
  );

  /// nas.local, broker.acme.my, mqtt.acme.ai. These endings also occur in the
  /// names of values (pump1.in, weight.net, valve.local), so names are left
  /// alone, countries need two dots, and what is also a word or a kind of
  /// signal needs a first part that sounds like a host.
  static final _likelyHost = RegExp(
    r'(?<![\w.\-@/$])(?:'
    r'(?:[a-z0-9_][a-z0-9_\-]{0,62}\.){1,6}'
    r'(?:net|local|lan|localdomain|internal|intranet|corp|arpa|biz|dev|app)'
    r'|(?:[a-z0-9_][a-z0-9_\-]{0,62}\.){2,6}'
    r'(?:my|cn|sg|de|uk|us|fr|nl|eu|au|ca|br|tr|pl|jp|kr|se|hk|tw|nz|ph|th|vn|'
    r'es|be|dk|fi|cz|za|ie|ru|pt|gr|home|info)'
    r'|(?:www|mqtts?|broker|api|mail|smtp|ntp|time|vpn|ftp|gw|gateway|srv|server|'
    r'db|iot|hub|auth|login|app|web|ota|wss?)[a-z0-9_\-]{0,40}\.'
    r'(?:[a-z0-9_][a-z0-9_\-]{0,62}\.){0,5}'
    r'(?:in|at|it|id|io|ai|ch|no|is|to|me|home|info|'
    r'my|cn|sg|de|uk|us|fr|nl|eu|au|ca|br|tr|pl|jp|kr|se|hk|tw|nz|ph|th|vn)'
    r')(?![\w\-(]|\.\w|"\s?:)',
  );

  /// Only searched in text with spaces or other scripts than Latin.
  static final _prosePatterns = <(Sensitive, RegExp)>[
    // Number plates that look like nothing else: 京A12345, AB12 CDE.
    (
      Sensitive.personal,
      RegExp(
        r'[京津沪渝冀豫云辽黑湘皖鲁新苏浙赣鄂桂甘晋蒙陕吉闽贵粤青藏川宁琼]'
        r'[A-Z][·• ]?[A-HJ-NP-Z0-9]{5,6}(?![A-Za-z0-9])',
      ),
    ),
    // 12, Jalan Ampang 5; 221 Baker Street; Hauptstraße 5; 中山路88号
    (
      Sensitive.location,
      RegExp(
        r'(?<!\w)(?:(?:No\.? ?)?\d{1,5}[A-Z]?,? )?(?:Jalan|Jln|Lorong|Persiaran|Lebuh|Lebuhraya|Rue|Via|Calle)'
        r' (?!Modbus|MQTT|HTTP|OPC|LoRa|Wi|BLE|Zigbee|TCP|UDP|Gateway|Ethernet|Serial|API|Cloud|VPN|RS|CAN|PLC|Bluetooth|USB|4G|5G|LTE)[A-Z0-9][\w/]{0,30}(?: [A-Z0-9][\w/]{0,30}){0,3}'
        r'|(?<!\w)\d{1,5}[A-Z]?,? [A-Z][a-z]{1,30}(?: [A-Z][a-z]{1,30}){0,2} '
        r'(?:(?:Street|St|Road|Rd|Avenue|Ave|Boulevard|Blvd|Crescent)(?!\w)|(?:Lane|Drive)(?=, ))'
        r'|(?<!\w)[A-ZÄÖÜ][a-zäöüß]{2,30}(?:straße|strasse|str\.|weg|gasse) \d{1,4}[a-z]?(?!\w)'
        r'|[\u4e00-\u9fff]{1,9}(?<![回管通线电支气油水轨旁风网铁链料液])[路街道巷弄]\d{1,5}号',
      ),
    ),
  ];

  static final _prose = RegExp(r'[ \u0080-\uffff]');

  /// `password hunter2`, `kata laluan ialah abc123`, `密码是8812`.
  static final _said = RegExp(
    r'((?:password|passwd|passwort|passphrase|passcode|pwd|pin|otp|token|'
    r'kata ?laluan|(?:api|access|secret|encryption|device) ?key|'
    r'(?:access|door|gate|alarm|entry|security|unlock|pairing) ?code|'
    r'kod (?:akses|pintu|pagar|keselamatan|penggera)|kunci akses|'
    r'门禁码|密钥|令牌|密码|口令|验证码)(?:\s{1,4}(?:is|was|ialah|adalah|ist)|是|为)?'
    // Also the next column of a table: password,hunter2
    r'(?:[\s：]{0,4}|[,;|\t]))(?!\d{4}-\d{2}-\d{2})([^\s|"'
    "'"
    r',;:=&}\[\]<>/]{3,100})',
    caseSensitive: false,
  );

  /// `number plate WXY 1234`: only with a word that says so, since "PM 10" and
  /// "CO2" look the same.
  static final _plateSaid = RegExp(
    r'((?:\b(?:plate|plates|plat|vehicle|car|truck|van|lorry|lori|kereta|kenderaan|'
    r'registration)|车牌号?码?)(?: (?:no\.?|number|nombor|reg|registration|plate))?'
    r'(?: (?:is|ialah)|是|为)?[ :#：]{0,3})'
    r'([A-Za-z]{1,3}[ \-]?\d{1,4}(?:[ \-]?[A-Za-z]{1,3})?|\d{1,3}[ \-]?[A-Za-z]{1,3}[ \-]?\d{1,4})'
    r'(?![\w.])',
    caseSensitive: false,
  );

  static final _notPlate = RegExp(
    r'^(?:CO2?|NO[2X]?|SO2|O[23]|H2O?|PM|PH|RPM)\b|^PM\d',
  );

  /// `my name is Siti Aminah`, `signed by John Tan`.
  static final _nameSaid = RegExp(
    r'((?:[Mm]y name is|[Nn]ama saya(?: ialah)?|(?:[Ss]igned|[Rr]eported|'
    r'[Cc]hecked|[Aa]pproved|[Cc]alled|[Ii]nspected) (?:off )?by|'
    r'[Dd]iperiksa oleh|[Dd]ilaporkan oleh|[Hh]ubungi|[Aa]sk for)[ :]{1,3})'
    r'(?!Watchdog|System|Timer|Server|Broker|Controller|Scheduler|Sensor|Alarm|Auto|Gateway|Device|Node|Operator|Script|Service|Monitor|Admin|The|Home)([A-Z][a-z\u00c0-\u024f\u2019]{1,30}(?: (?:binti|bin|van|de|al|[A-Z]\.|[A-Z][a-z\u00c0-\u024f\u2019]{0,30})){0,4})'
    r'|(我叫 ?|(?:联系人|负责人|签名人?|报告人)(?:[：: ]|是|为)\s{0,2})([\u4e00-\u9fff]{2,4})(?![\u4e00-\u9fff])',
  );

  /// `my name is john tan`: typed in a hurry, but still a name.
  static final _roleSaid = RegExp(
    r'\b((?:[Dd]river|[Oo]perator|[Tt]echnician|[Ee]ngineer|[Ii]nspector|[Ss]upervisor|'
    r'[Vv]isitor|[Pp]atient|[Pp]emandu|[Pp]elawat|[Jj]uruteknik|[Pp]enyelia|[Ee]ncik|[Pp]uan|Mr\.?|Mrs\.?|Ms\.?)[ :]{1,2})'
    r'([A-Z][a-z]{1,20}(?: (?:binti|bin|[A-Z][a-z]{0,20})){1,4})',
  );
  static final _machineWord = RegExp(
    r'\b(?:Board|Panel|Fault|Error|Mode|Station|Interface|Alarm|Status|Door|Stop|Start|Ready|Unit|Module|Input|Output|Side|Room|Call|Button|Warning|Temperature|Failure|Overheat|Request|Control|Access|Update|Version|On|Off|Not|Is|Has|Was)\b',
  );

  static final _myName = RegExp(
    r'((?:my name is|nama saya(?: ialah)?) )([a-z\u00c0-\u024f]{2,30}(?: [a-z\u00c0-\u024f]{2,30})?)(?![\w\]])',
  );

  /// `<password>x</password>`
  static final _element = RegExp(
    r'<([A-Za-z_][\w:.\-]{0,60})((?:\s[^<>]{0,500})?)>([^<>]{1,2000})</\1\s{0,8}>',
  );

  static final _phone = RegExp(
    // Not a number in JSON.
    r'(?<!"\s?:\s?|[\[,]\s?)'
    r'(?<![\w.\-+])(?:1[3-9]\d{9}|(?:6?01)\d[ \-]?\d{3,4}[ \-]?\d{4}'
    r'|(?:\(\d{3}\) ?|\d{3}-)\d{3}-\d{4}|\d{3}-\d{2}-\d{4})(?![\w.\-])',
  );

  /// Numbers that only count when their check digits or dates are right.
  static final _checked = <(Sensitive, RegExp, bool Function(String))>[
    // Payment cards. Not a leading 1: that is a time in microseconds.
    (
      Sensitive.personal,
      RegExp(r'(?<![\w.\-])[3-6](?:[ \-]?\d){14,15}(?![\w\-])'),
      _luhn,
    ),
    (
      Sensitive.personal,
      RegExp(r'\b[A-Z]{2}\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,3})?\b'),
      _iban,
    ),
    // Malaysian and Chinese identity numbers begin with or contain a birthday.
    (
      Sensitive.personal,
      RegExp(r'(?<![\w\-])\d{6}-\d{2}-\d{4}(?![\w\-])'),
      (s) => _date(s.substring(2, 4), s.substring(4, 6)),
    ),
    (
      Sensitive.personal,
      RegExp(r'(?<!\w)[1-9]\d{5}(?:19|20)\d{9}[\dXx](?!\w)'),
      (s) => _date(s.substring(10, 12), s.substring(12, 14)),
    ),
    // National phone numbers: China, Malaysia, North America; and the
    // American social security number.
    (Sensitive.personal, _phone, (_) => true),
  ];

  static bool _date(String month, String day) {
    final m = int.parse(month), d = int.parse(day);
    return m >= 1 && m <= 12 && d >= 1 && d <= 31;
  }

  static bool _luhn(String s) {
    var sum = 0;
    final digits = s.replaceAll(RegExp(r'\D'), '');
    for (var i = 0; i < digits.length; i++) {
      var d = digits.codeUnitAt(digits.length - 1 - i) - 48;
      if (i.isOdd) d = d > 4 ? d * 2 - 9 : d * 2;
      sum += d;
    }
    return sum % 10 == 0;
  }

  static bool _iban(String s) {
    final t = s.replaceAll(' ', '');
    var rest = 0;
    for (final c in (t.substring(4) + t.substring(0, 4)).codeUnits) {
      rest = c <= 57 ? rest * 10 + c - 48 : rest * 100 + c - 55;
      rest %= 97;
    }
    return rest == 1;
  }

  static final _base64 = RegExp(r'^[A-Za-z0-9+/_\-]+={0,2}$');

  /// JSON packed as base64, as LoRaWAN servers and cloud bridges send it.
  String? _packedJson(String s) {
    // What `{"`, `{ `, `{\n` and `[{` look like.
    if (s.length < 16 || !s.startsWith(RegExp('ey|ew|W3|Ww'))) return null;
    if (!_base64.hasMatch(s)) return null;
    try {
      final inner = jsonDecode(utf8.decode(base64Decode(base64.normalize(s))));
      if (inner is! Map && inner is! List) return null;
      final before = _hidden.values.fold(0, (a, b) => a + b);
      final out = _json(inner, '', 1);
      return _hidden.values.fold(0, (a, b) => a + b) == before
          ? s
          : base64Encode(utf8.encode(JsonText.encode(out)));
    } on FormatException {
      return null;
    }
  }

  /// Long mixed codes are more often keys than anything else.
  static final _code = RegExp(
    r'(?<![\w+/=\-\[])[A-Za-z0-9+/_\-]{32,}={0,2}(?![\w+/])',
  );

  /// [name] when this is what a value is called, not a value.
  String _text(String s, {bool name = false}) {
    if (s.isEmpty) return s;
    var out = _applyWords(s);
    if (_peoplePattern case final p? when out.contains(p)) {
      out = out.replaceAllMapped(
        p,
        // The same number however it is written.
        (m) =>
            _mark(Sensitive.personal, m[0]!.replaceAll(RegExp('[._-]'), ' ')),
      );
    }
    // Shorter than anything the patterns can find.
    if (out.length < 5) return out;
    if (_packedJson(out) case final packed?) return packed;
    if (out.contains('</')) {
      out = out.replaceAllMapped(_element, (m) {
        final hidden = _byName(m[1]!, m[3]!);
        return hidden == null ? m[0]! : '<${m[1]}${m[2]}>$hidden</${m[1]}>';
      });
    }
    for (final (kind, needle, pattern) in _patterns) {
      if (!_on(kind) || !out.contains(needle)) continue;
      out = out.replaceAllMapped(pattern, (m) => _mark(kind, m[0]!));
    }
    if (_on(Sensitive.network) && out.contains(_dotWord)) {
      String hide(Match m) => _mark(Sensitive.network, m[0]!);
      out = out.replaceAllMapped(_host, hide);
      if (!name) out = out.replaceAllMapped(_likelyHost, hide);
    }
    final prose = _prose.hasMatch(out);
    if (prose) {
      for (final (kind, pattern) in _prosePatterns) {
        if (!_on(kind)) continue;
        out = out.replaceAllMapped(pattern, (m) => _mark(kind, m[0]!));
      }
    }
    out = _checkedNumbers(out);
    if (_on(Sensitive.secrets) && (out.contains(':') || out.contains('='))) {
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
        final hidden = _byName(
          m[2]!,
          value,
          // `"pw":120` in JSON, unlike `pw=120`.
          number: m[1] == '"' && quote.isEmpty,
        );
        return hidden == null
            ? m[0]!
            : '${m[1]}${m[2]}${m[1]}${m[3]}$quote$hidden$quote';
      });
    }
    if (_on(Sensitive.secrets)) {
      // Not in "password changed": only what doesn't look like a word.
      out = out.replaceAllMapped(
        _said,
        (m) => RegExp(r'[\d!@#$%^*?]').hasMatch(m[2]!)
            ? '${m[1]}${_mark(Sensitive.secrets, m[2]!)}'
            : m[0]!,
      );
    }
    if (prose && _on(Sensitive.personal)) {
      out = out.replaceAllMapped(
        _plateSaid,
        // Written as plates are: capitals and digits, and more than "T1".
        (m) =>
            m[2]! == m[2]!.toUpperCase() &&
                m[2]!.replaceAll(RegExp('[ -]'), '').length > 3 &&
                !_notPlate.hasMatch(m[2]!)
            ? '${m[1]}${_mark(Sensitive.personal, m[2]!)}'
            : m[0]!,
      );
      out = out.replaceAllMapped(
        _nameSaid,
        (m) => '${m[1] ?? m[3]}${_mark(Sensitive.personal, (m[2] ?? m[4])!)}',
      );
    }
    if (prose && _on(Sensitive.personal)) {
      out = out.replaceAllMapped(
        _roleSaid,
        (m) => _machineWord.hasMatch(m[2]!)
            ? m[0]!
            : '${m[1]}${_mark(Sensitive.personal, m[2]!)}',
      );
      out = out.replaceAllMapped(
        _myName,
        (m) => '${m[1]}${_mark(Sensitive.personal, m[2]!)}',
      );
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

  /// [phones] is off for numbers of JSON: a counter of eleven digits is more
  /// likely than a phone number.
  String _checkedNumbers(String s, {bool phones = true}) {
    if (s.length < 10) return s;
    var out = s;
    for (final (kind, pattern, valid) in _checked) {
      if (!_on(kind) || !phones && identical(pattern, _phone)) continue;
      out = out.replaceAllMapped(
        pattern,
        (m) => valid(m[0]!) ? _mark(kind, m[0]!) : m[0]!,
      );
    }
    return out;
  }

  String _applyWords(String s) {
    final p = _wordPattern;
    if (p == null || !_on(Sensitive.custom)) return s;
    return s.replaceAllMapped(p, (m) => _mark(Sensitive.custom, m[0]!));
  }
}
