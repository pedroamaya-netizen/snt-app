import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/crypto/der.dart';
import 'package:seniat/core/crypto/device_csr.dart';
import 'package:seniat/core/crypto/pkcs10.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

import '../../support/fake_signing_key_service.dart';

bool _hasOpenssl() {
  try {
    return Process.runSync('openssl', ['version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

void main() {
  group('Der', () {
    test('lengths under 128 use the short form', () {
      expect(Der.length(0), [0x00]);
      expect(Der.length(127), [0x7F]);
    });

    test('lengths from 128 use the long form', () {
      expect(Der.length(128), [0x81, 0x80]);
      expect(Der.length(255), [0x81, 0xFF]);
      expect(Der.length(256), [0x82, 0x01, 0x00]);
      expect(Der.length(65535), [0x82, 0xFF, 0xFF]);
    });

    test('a 200 byte payload gets a 0x81 0xC8 header', () {
      final out = Der.tlv(0x04, List.filled(200, 7));
      expect(out.sublist(0, 3), [0x04, 0x81, 0xC8]);
      expect(out.length, 203);
    });

    test('integers: zero, small and with the high bit set', () {
      expect(Der.integer(0), [0x02, 0x01, 0x00]);
      expect(Der.integer(127), [0x02, 0x01, 0x7F]);
      expect(Der.integer(128), [0x02, 0x02, 0x00, 0x80]);
      expect(Der.integer(256), [0x02, 0x02, 0x01, 0x00]);
    });

    test('OIDs: commonName and ecdsa-with-SHA256', () {
      expect(Der.oid('2.5.4.3'), [0x06, 0x03, 0x55, 0x04, 0x03]);
      expect(Der.oid('1.2.840.10045.4.3.2'), [
        0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x04, 0x03, 0x02, //
      ]);
    });

    test('UTF8String encodes accents as multi byte', () {
      expect(Der.utf8String('Aé'), [0x0C, 0x03, 0x41, 0xC3, 0xA9]);
    });

    test('sequence, set and bit string wrap their content', () {
      expect(
        Der.sequence([Der.integer(1), Der.integer(2)]),
        [0x30, 0x06, 0x02, 0x01, 0x01, 0x02, 0x01, 0x02],
      );
      expect(Der.set([Der.integer(1)]), [0x31, 0x03, 0x02, 0x01, 0x01]);
      expect(Der.bitString([0xAA]), [0x03, 0x02, 0x00, 0xAA]);
      expect(Der.contextImplicit(0, const []), [0xA0, 0x00]);
    });
  });

  group('Pkcs10', () {
    test('CertificationRequestInfo has the exact layout', () {
      final info = Pkcs10.certificationRequestInfo(
        commonName: 'J000000011',
        subjectPublicKeyInfo: fakeSpki,
      );

      final name = <int>[
        0x30, 0x15, 0x31, 0x13, 0x30, 0x11, 0x06, 0x03, 0x55, 0x04, 0x03, //
        0x0C, 0x0A, ...utf8.encode('J000000011'),
      ];
      final body = <int>[
        0x02, 0x01, 0x00, // version 0
        ...name,
        ...fakeSpki,
        0xA0, 0x00, // attributes
      ];
      expect(info, [0x30, body.length, ...body]);
    });

    test(
      'CertificationRequest wraps info, ecdsa-with-SHA256 and signature',
      () {
        final info = Der.sequence([Der.integer(0)]);
        final signature = FakeSigningKeyService.fakeSignature;

        final csr = Pkcs10.certificationRequest(
          info: info,
          signature: signature,
        );

        final body = <int>[
          ...info,
          0x30, 0x0A, 0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x04, 0x03, //
          0x02,
          0x03, signature.length + 1, 0x00, ...signature,
        ];
        expect(csr, [0x30, body.length, ...body]);
      },
    );

    test('PEM has header, 64 column lines and footer', () {
      final der = Uint8List.fromList(List.generate(150, (i) => i));

      final lines = Pkcs10.toPem(der).trim().split('\n');

      expect(lines.first, '-----BEGIN CERTIFICATE REQUEST-----');
      expect(lines.last, '-----END CERTIFICATE REQUEST-----');
      final body = lines.sublist(1, lines.length - 1);
      expect(body.length, 4); // 200 chars de base64
      expect(body.take(3).every((l) => l.length == 64), isTrue);
      expect(body.last.length, 8);
      expect(base64.decode(body.join()), der);
    });
  });

  group('buildDeviceCsr', () {
    test('signs the CertificationRequestInfo and returns a PEM', () async {
      final keys = FakeSigningKeyService();

      final result = await buildDeviceCsr(
        keys: keys,
        alias: 'seniat_invoicing_J000000011',
        commonName: 'J000000011',
        prompt: _prompt,
        reconfirm: () async => true,
      );

      expect(keys.generated, ['seniat_invoicing_J000000011']);
      final info = Pkcs10.certificationRequestInfo(
        commonName: 'J000000011',
        subjectPublicKeyInfo: fakeSpki,
      );
      expect(keys.signed.single, info);
      final pem = (result as Success<DeviceCsr>).value.pem;
      final der = base64.decode(
        pem.split('\n').where((l) => !l.startsWith('-----')).join(),
      );
      expect(
        der,
        Pkcs10.certificationRequest(
          info: info,
          signature: FakeSigningKeyService.fakeSignature,
        ),
      );
    });

    test('a key failure comes back as the same failure', () async {
      final keys = FakeSigningKeyService(failure: unsupportedKeyFailure);

      final result = await buildDeviceCsr(
        keys: keys,
        alias: 'a',
        commonName: 'J000000011',
        prompt: _prompt,
        reconfirm: () async => true,
      );

      final failure = (result as Error<DeviceCsr>).failure;
      expect(failure, isA<DeviceKeyFailure>());
      expect(keys.signed, isEmpty);
    });

    test('with an existing public key it reuses the key and does not '
        'generate', () async {
      final keys = FakeSigningKeyService();

      final result = await buildDeviceCsr(
        keys: keys,
        alias: 'pending',
        commonName: 'V123456789',
        prompt: _prompt,
        reconfirm: () async => true,
        existingPublicKey: fakeSpki,
      );

      expect(keys.generated, isEmpty);
      expect(keys.signedAliases, ['pending']);
      expect((result as Success<DeviceCsr>).value.publicKey, fakeSpki);
      expect(keys.prompts.single.title, _prompt.title);
    });

    test('NOT_AUTHENTICATED (Android 8) confirms and retries once', () async {
      final keys = FakeSigningKeyService();
      keys.signFailures.add(
        const DeviceKeyFailure(
          reason: DeviceKeyFailureReason.notAuthenticated,
        ),
      );
      var confirmations = 0;

      final result = await buildDeviceCsr(
        keys: keys,
        alias: 'a',
        commonName: 'V123456789',
        prompt: _prompt,
        reconfirm: () async {
          confirmations++;
          return true;
        },
      );

      expect(result, isA<Success<DeviceCsr>>());
      expect(confirmations, 1);
      expect(keys.signed, hasLength(2));
    });

    test('a canceled prompt is not confirmed again', () async {
      final keys = FakeSigningKeyService();
      keys.signFailures.add(
        const DeviceKeyFailure(reason: DeviceKeyFailureReason.canceled),
      );
      var confirmations = 0;

      final result = await buildDeviceCsr(
        keys: keys,
        alias: 'a',
        commonName: 'V123456789',
        prompt: _prompt,
        reconfirm: () async {
          confirmations++;
          return true;
        },
      );

      expect(
        ((result as Error<DeviceCsr>).failure as DeviceKeyFailure).reason,
        DeviceKeyFailureReason.canceled,
      );
      expect(confirmations, 0);
      expect(keys.signed, hasLength(1));
    });

    test(
      'openssl parses a CSR built with a fake signature',
      () async {
        final result = await buildDeviceCsr(
          keys: FakeSigningKeyService(),
          alias: 'a',
          commonName: 'J000000011',
          prompt: _prompt,
          reconfirm: () async => true,
        );
        final dir = Directory.systemTemp.createTempSync('csr_test');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/req.pem')
          ..writeAsStringSync((result as Success<DeviceCsr>).value.pem);

        final out = Process.runSync('openssl', [
          'req',
          '-in',
          file.path,
          '-noout',
          '-text',
        ]);

        expect(out.exitCode, 0, reason: '${out.stderr}');
        expect('${out.stdout}', contains('J000000011'));
        expect('${out.stdout}', contains('ecdsa-with-SHA256'));
      },
      skip: _hasOpenssl() ? false : 'openssl no esta instalado',
    );
  });
}

const _prompt = SigningKeyPrompt(title: 'Proteger tu certificado');
