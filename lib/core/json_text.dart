import 'dart:convert';

/// An integer of a JSON document that no number type of Dart can hold.
/// Rounding it would show another value than the device sent.
class JsonNumber {
  const JsonNumber(this.text);
  final String text;

  double toDouble() => double.parse(text);

  @override
  bool operator ==(Object other) => other is JsonNumber && other.text == text;
  @override
  int get hashCode => text.hashCode;
  @override
  String toString() => text;

  /// As text: [jsonEncode] can't write it as a number, [JsonText.encode] can.
  String toJson() => text;
}

/// Reads and lays out JSON without changing its numbers. Decoding and encoding
/// would turn 12345678901234567999 into 12345678901234567000.0.
class JsonText {
  JsonText._();

  static final _longDigits = RegExp(r'\d{19}');
  static const _mark = '\u0001number:';

  /// Like [jsonDecode], with a [JsonNumber] for integers that are too large.
  static Object? decode(String text) {
    final plain = jsonDecode(text);
    if (!_longDigits.hasMatch(text)) return plain;
    var found = false;
    final marked = _rewrite(text, '', (literal) {
      if (!_isInteger.hasMatch(literal) || int.tryParse(literal) != null) {
        return literal;
      }
      found = true;
      return jsonEncode('$_mark$literal');
    });
    if (!found) return plain;
    return jsonDecode(
      marked,
      reviver: (_, v) => v is String && v.startsWith(_mark)
          ? JsonNumber(v.substring(_mark.length))
          : v,
    );
  }

  /// Like [jsonEncode], with [JsonNumber]s as numbers.
  static String encode(Object? value) {
    var found = false;
    final out = jsonEncode(
      value,
      toEncodable: (o) {
        if (o is! JsonNumber) return (o as dynamic).toJson();
        found = true;
        return '$_mark${o.text}';
      },
    );
    return found ? out.replaceAllMapped(_marked, (m) => m[1]!) : out;
  }

  static final _marked = RegExp(r'"\\u0001number:(-?\d+)"');

  static final _isInteger = RegExp(r'^-?\d+$');

  /// Lays out valid JSON over several lines.
  static String pretty(String text) => _rewrite(text, '  ', (l) => l);

  /// Removes the space between the parts of valid JSON.
  static String minify(String text) => _rewrite(text, '', (l) => l);

  static const _space = {0x20, 0x09, 0x0A, 0x0D};

  static String _rewrite(
    String s,
    String indent,
    String Function(String literal) literal,
  ) {
    final out = StringBuffer();
    final wide = indent.isNotEmpty;
    var depth = 0;
    void line() {
      if (!wide) return;
      out.write('\n');
      for (var i = 0; i < depth; i++) {
        out.write(indent);
      }
    }

    int skip(int i) {
      while (i < s.length && _space.contains(s.codeUnitAt(i))) {
        i++;
      }
      return i;
    }

    var i = skip(0);
    while (i < s.length) {
      final c = s[i];
      switch (c) {
        case '{' || '[':
          out.write(c);
          final next = skip(i + 1);
          if (next < s.length && (s[next] == '}' || s[next] == ']')) {
            out.write(s[next]);
            i = next + 1;
          } else {
            depth++;
            line();
            i++;
          }
        case '}' || ']':
          depth--;
          line();
          out.write(c);
          i++;
        case ',':
          out.write(c);
          line();
          i++;
        case ':':
          out.write(wide ? ': ' : ':');
          i++;
        case '"':
          var end = i + 1;
          var escaped = false;
          while (end < s.length && s[end] != '"') {
            if (s[end] == r'\') {
              escaped = true;
              end++;
            }
            end++;
          }
          final token = s.substring(i, end + 1);
          // Readable: "\u00b0C" becomes "°C".
          out.write(escaped ? jsonEncode(jsonDecode(token)) : token);
          i = end + 1;
        default:
          var end = i;
          while (end < s.length &&
              !'{}[],:"'.contains(s[end]) &&
              !_space.contains(s.codeUnitAt(end))) {
            end++;
          }
          out.write(literal(s.substring(i, end)));
          i = end;
      }
      i = skip(i);
    }
    return out.toString();
  }
}
