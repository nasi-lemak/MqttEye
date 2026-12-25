import 'dart:convert';
import 'dart:io';

/// Catches certificates and keys that can't work before they are used.
class CertCheck {
  CertCheck._();

  /// Problem with a pasted CA certificate, or null.
  static String? ca(String pem) => _pem(
    pem,
    'CERTIFICATE',
    (ctx, bytes) => ctx.setTrustedCertificatesBytes(bytes),
  );

  /// Problem with a pasted client certificate, or null.
  static String? certificate(String pem) => _pem(
    pem,
    'CERTIFICATE',
    (ctx, bytes) => ctx.useCertificateChainBytes(bytes),
  );

  /// Problem with a pasted private key, or null. Also checks that it belongs
  /// to [certificate] when that is given.
  static String? key(String pem, {String certificate = '', String? password}) {
    final cert = certificate.trim();
    return _pem(pem, 'KEY', (ctx, bytes) {
      if (cert.isNotEmpty && CertCheck.certificate(cert) == null) {
        ctx.useCertificateChainBytes(utf8.encode(cert));
      }
      ctx.usePrivateKeyBytes(
        bytes,
        password: password == null || password.isEmpty ? null : password,
      );
    });
  }

  static String? _pem(
    String pem,
    String kind,
    void Function(SecurityContext ctx, List<int> bytes) use,
  ) {
    final t = pem.trim();
    if (t.isEmpty) return null;
    final begin = RegExp(r'-----BEGIN ([A-Z0-9 ]+)-----').firstMatch(t);
    if (begin == null) {
      return 'This is not PEM text. It should start with -----BEGIN.';
    }
    final found = begin.group(1)!;
    if (kind == 'CERTIFICATE' && found.contains('KEY')) {
      return 'This is a private key, not a certificate.';
    }
    if (kind == 'KEY' && !t.contains('KEY-----')) {
      return 'This is a certificate, not a private key.';
    }
    if (!t.contains('-----END ')) return 'The end is missing.';
    try {
      use(SecurityContext(withTrustedRoots: false), utf8.encode(t));
      return null;
    } on TlsException catch (e) {
      final why = '${e.message} ${e.osError ?? ''}'.toUpperCase();
      if (why.contains('MISMATCH')) {
        return 'This key does not belong to the client certificate.';
      }
      if (why.contains('PASSWORD') || why.contains('DECRYPT')) {
        return 'The key is encrypted; enter its password below.';
      }
      return kind == 'KEY'
          ? 'The key could not be read. Is it complete, and does it need a '
                'password?'
          : 'The certificate could not be read. Is it complete?';
    }
  }
}
