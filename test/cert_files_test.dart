import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/cert_files.dart';

const _cert =
    '-----BEGIN CERTIFICATE-----\nMIIBszCCAVmgAwIBAgIU\n-----END CERTIFICATE-----';
const _key =
    '-----BEGIN PRIVATE KEY-----\nMIGHAgEAMBMGByqGSM49\n-----END PRIVATE KEY-----';

Uint8List _b(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  test('PEM certificate', () {
    final c = CertFiles.parse('ca.crt', _b(_cert));
    expect(c.certificatesPem, _cert);
    expect(c.privateKeyPem, isEmpty);
  });

  test('combined PEM with chain and key', () {
    final c = CertFiles.parse(
      'client.pem',
      _b('junk\n$_cert\n$_cert\n$_key\n'),
    );
    expect(
      '-----BEGIN CERTIFICATE-----'.allMatches(c.certificatesPem).length,
      2,
    );
    expect(c.privateKeyPem, _key);
  });

  test('RSA / EC key blocks are recognised', () {
    final rsa = _key.replaceAll('PRIVATE KEY', 'RSA PRIVATE KEY');
    expect(CertFiles.parse('k.key', _b(rsa)).privateKeyPem, rsa);
  });

  test('DER certificate is converted to PEM', () {
    final der = Uint8List.fromList([
      0x30,
      0x82,
      0x01,
      0x0a,
      ...List.filled(40, 7),
    ]);
    final c = CertFiles.parse('ca.der', der);
    expect(c.certificatesPem, startsWith('-----BEGIN CERTIFICATE-----\nMII'));
    expect(c.certificatesPem, endsWith('-----END CERTIFICATE-----'));
  });

  test('PKCS#12 by extension', () {
    final c = CertFiles.parse('client.P12', Uint8List.fromList([0x30, 1, 2]));
    expect(c.pkcs12, isNotNull);
  });

  test('garbage is rejected', () {
    expect(() => CertFiles.parse('x.pem', _b('hello')), throwsFormatException);
    expect(
      () => CertFiles.parse('x.bin', Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}
