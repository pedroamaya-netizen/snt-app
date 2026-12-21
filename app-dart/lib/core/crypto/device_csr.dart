import 'dart:typed_data';

import 'package:seniat/core/crypto/pkcs10.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/result.dart';

/// El CSR del telefono y la llave publica que lo respalda.
class DeviceCsr {
  /// Crea el resultado.
  const DeviceCsr({required this.pem, required this.publicKey});

  /// El PKCS#10 en PEM, para `csrDispositivo`.
  final String pem;

  /// El `SubjectPublicKeyInfo` DER de la llave. Es publico: sirve para volver
  /// a armar el CSR de la misma llave sin crear otra.
  final Uint8List publicKey;
}

/// Arma el CSR (PEM) de la llave del telefono [alias] para pedir el
/// certificado del telefono.
///
/// Existe como funcion y no dentro del notifier porque combina dos fuentes
/// (la llave nativa y el armado del PKCS#10) y se prueba sin Flutter.
///
/// Sin [existingPublicKey] crea la llave en [alias]; con ella reutiliza la
/// llave que ya existe ahi (un reintento tras una respuesta perdida). La
/// firma del CSR pide la biometria con [prompt] y, en Android 8, con
/// [reconfirm] (ver [signWithUserPresence]).
///
/// [commonName] es el RIF: el core no revisa el sujeto. Devuelve el fallo de
/// la llave tal cual; la llave privada nunca pasa por aqui.
Future<Result<DeviceCsr>> buildDeviceCsr({
  required SigningKeyService keys,
  required String alias,
  required String commonName,
  required SigningKeyPrompt prompt,
  required Future<bool> Function() reconfirm,
  Uint8List? existingPublicKey,
}) async {
  final Uint8List spki;
  if (existingPublicKey != null) {
    spki = existingPublicKey;
  } else {
    switch (await keys.generate(alias)) {
      case Success(:final value):
        spki = value;
      case Error(:final failure):
        return Error(failure);
    }
  }

  final info = Pkcs10.certificationRequestInfo(
    commonName: commonName,
    subjectPublicKeyInfo: spki,
  );
  final signed = await signWithUserPresence(
    keys,
    alias: alias,
    data: info,
    prompt: prompt,
    reconfirm: reconfirm,
  );
  return switch (signed) {
    Success(:final value) => Success(
      DeviceCsr(
        pem: Pkcs10.toPem(
          Pkcs10.certificationRequest(info: info, signature: value),
        ),
        publicKey: spki,
      ),
    ),
    Error(:final failure) => Error(failure),
  };
}
