import 'dart:convert';
import 'dart:typed_data';

import 'package:seniat/core/crypto/der.dart';

/// Arma un CSR PKCS#10 (RFC 2986) de una llave ECDSA P-256, en Dart puro.
///
/// La firma no se calcula aqui: la hace la llave del telefono, que no sale
/// del almacen del sistema. Flujo: [certificationRequestInfo] -> firmar esos
/// bytes -> [certificationRequest] -> [toPem].
abstract final class Pkcs10 {
  /// OID del atributo `commonName`.
  static const oidCommonName = '2.5.4.3';

  /// OID de `ecdsa-with-SHA256`. Sin parametros (RFC 5758).
  static const oidEcdsaWithSha256 = '1.2.840.10045.4.3.2';

  /// `CertificationRequestInfo` en DER: version 0, sujeto (un solo RDN con
  /// `CN = [commonName]`), la llave publica tal cual ([subjectPublicKeyInfo],
  /// un `SubjectPublicKeyInfo` en DER) y los atributos vacios (`A0 00`).
  static Uint8List certificationRequestInfo({
    required String commonName,
    required Uint8List subjectPublicKeyInfo,
  }) => Der.sequence([
    Der.integer(0),
    Der.sequence([
      Der.set([
        Der.sequence([
          Der.oid(oidCommonName),
          Der.utf8String(commonName),
        ]),
      ]),
    ]),
    subjectPublicKeyInfo,
    Der.contextImplicit(0, const []),
  ]);

  /// `CertificationRequest` en DER: la info, el algoritmo de firma y la firma
  /// ([signature], ECDSA en DER) como BIT STRING.
  static Uint8List certificationRequest({
    required Uint8List info,
    required Uint8List signature,
  }) => Der.sequence([
    info,
    Der.sequence([Der.oid(oidEcdsaWithSha256)]),
    Der.bitString(signature),
  ]);

  /// El PEM de [der]: `-----BEGIN CERTIFICATE REQUEST-----`, base64 en lineas
  /// de 64 y el cierre.
  static String toPem(Uint8List der) {
    final base64Text = base64.encode(der);
    final lines = [
      for (var i = 0; i < base64Text.length; i += 64)
        base64Text.substring(
          i,
          i + 64 > base64Text.length ? base64Text.length : i + 64,
        ),
    ];
    return [
      '-----BEGIN CERTIFICATE REQUEST-----',
      ...lines,
      '-----END CERTIFICATE REQUEST-----',
      '',
    ].join('\n');
  }
}
