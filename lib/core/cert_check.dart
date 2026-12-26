import 'dart:convert';
import 'dart:io';

import '../l10n/l10n.dart';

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
      return l10n.thisIsNotPemTextIt;
    }
    final found = begin.group(1)!;
    if (kind == 'CERTIFICATE' && found.contains('KEY')) {
      return l10n.thisIsAPrivateKeyNot;
    }
    if (kind == 'KEY' && !t.contains('KEY-----')) {
      return l10n.thisIsACertificateNotA;
    }
    if (!t.contains('-----END ')) return l10n.theEndIsMissing;
    try {
      use(SecurityContext(withTrustedRoots: false), utf8.encode(t));
      return null;
    } on TlsException catch (e) {
      final why = '${e.message} ${e.osError ?? ''}'.toUpperCase();
      if (why.contains('MISMATCH')) {
        return l10n.thisKeyDoesNotBelongTo;
      }
      if (why.contains('PASSWORD') || why.contains('DECRYPT')) {
        return l10n.theKeyIsEncryptedEnterIts;
      }
      return kind == 'KEY'
          ? l10n.theKeyCouldNotBeRead
          : l10n.theCertificateCouldNotBeRead;
    }
  }
}
