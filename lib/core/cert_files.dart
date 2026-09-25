import 'dart:convert';
import 'dart:typed_data';

/// What a picked certificate/key file contains.
class CertFileContents {
  CertFileContents({
    this.certificatesPem = '',
    this.privateKeyPem = '',
    this.pkcs12,
  });

  /// One or more PEM `CERTIFICATE` blocks.
  final String certificatesPem;

  /// A PEM private key block (any flavour).
  final String privateKeyPem;

  /// Raw PKCS#12 (.p12 / .pfx) bundle.
  final Uint8List? pkcs12;

  bool get isEmpty =>
      certificatesPem.isEmpty && privateKeyPem.isEmpty && pkcs12 == null;
}

/// Reads certificate files in the formats people actually have lying
/// around: PEM (.pem/.crt/.cer/.key, possibly combined), DER (.der/.cer)
/// and PKCS#12 (.p12/.pfx).
class CertFiles {
  CertFiles._();

  static final _block = RegExp(
    r'-----BEGIN ([A-Z0-9 ]+)-----[\s\S]*?-----END \1-----',
  );

  static CertFileContents parse(String fileName, Uint8List bytes) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.p12') || lower.endsWith('.pfx')) {
      return CertFileContents(pkcs12: bytes);
    }

    String? text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      text = null;
    }

    if (text != null && text.contains('-----BEGIN')) {
      final certs = <String>[];
      final keys = <String>[];
      for (final m in _block.allMatches(text)) {
        final kind = m.group(1)!;
        if (kind.contains('PRIVATE KEY')) {
          keys.add(m.group(0)!);
        } else if (kind.contains('CERTIFICATE')) {
          certs.add(m.group(0)!);
        }
      }
      if (certs.isEmpty && keys.isEmpty) {
        throw const FormatException(
          'No certificate or private key found in the file',
        );
      }
      return CertFileContents(
        certificatesPem: certs.join('\n'),
        privateKeyPem: keys.isEmpty ? '' : keys.first,
      );
    }

    // Binary: a DER certificate starts with an ASN.1 SEQUENCE (0x30).
    if (bytes.isNotEmpty && bytes.first == 0x30) {
      if (lower.endsWith('.key')) {
        return CertFileContents(privateKeyPem: toPem(bytes, 'PRIVATE KEY'));
      }
      // PKCS#12 files are also ASN.1; a DER certificate is the common case
      // for .cer/.der/.crt, anything else we treat as PKCS#12.
      if (lower.endsWith('.cer') ||
          lower.endsWith('.der') ||
          lower.endsWith('.crt')) {
        return CertFileContents(certificatesPem: toPem(bytes, 'CERTIFICATE'));
      }
      return CertFileContents(pkcs12: bytes);
    }
    throw const FormatException('Unrecognised certificate format');
  }

  /// Wraps DER [bytes] in a PEM block.
  static String toPem(Uint8List bytes, String label) {
    final b64 = base64Encode(bytes);
    final lines = <String>[
      for (var i = 0; i < b64.length; i += 64)
        b64.substring(i, i + 64 > b64.length ? b64.length : i + 64),
    ];
    return '-----BEGIN $label-----\n${lines.join('\n')}\n-----END $label-----';
  }
}
