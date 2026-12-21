import 'dart:typed_data';

import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

/// Un `SubjectPublicKeyInfo` P-256 falso, con la forma real (91 bytes), para
/// armar CSR en los tests sin un keystore.
final Uint8List fakeSpki = Uint8List.fromList([
  0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x02, //
  0x01, 0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x03, 0x01, 0x07, 0x03,
  0x42, 0x00, 0x04,
  ...List<int>.generate(64, (i) => i + 1),
]);

/// `SigningKeyService` falso: apunta lo que le piden y responde lo que se le
/// configure. Con [failure] todo falla con ese fallo; con [signFailures]
/// solo `sign`, una vez por elemento y en orden.
class FakeSigningKeyService implements SigningKeyService {
  /// Crea el fake. Sin [failure], genera [fakeSpki] y firma con bytes fijos.
  ///
  /// [present] son las llaves que ya existen. Con `null`, `exists` dice que
  /// si a cualquier alias (lo que esperan los tests de firma de siempre).
  FakeSigningKeyService({this.failure, this.present});

  /// Si no es `null`, todas las operaciones fallan con esto.
  Failure? failure;

  /// Fallos de `sign`, consumidos uno por llamada antes de firmar.
  final List<Failure> signFailures = [];

  /// Las llaves que existen; `null` es "todas".
  Set<String>? present;

  /// Aliases que pidieron `generate`.
  final List<String> generated = [];

  /// Aliases que pidieron `delete`.
  final List<String> deleted = [];

  /// Bytes que pidieron firmar.
  final List<Uint8List> signed = [];

  /// Aliases con los que pidieron firmar, en el mismo orden que [signed].
  final List<String> signedAliases = [];

  /// Los dialogos pedidos al firmar, en el mismo orden que [signed].
  final List<SigningKeyPrompt> prompts = [];

  /// La firma falsa que devuelve `sign`.
  static final Uint8List fakeSignature = Uint8List.fromList([
    0x30, 0x06, 0x02, 0x01, 0x01, 0x02, 0x01, 0x02, //
  ]);

  @override
  Future<Result<Uint8List>> generate(String alias) async {
    generated.add(alias);
    if (failure != null) return Error(failure!);
    present?.add(alias);
    return Success(fakeSpki);
  }

  @override
  Future<Result<Uint8List>> sign(
    String alias,
    Uint8List data, {
    required SigningKeyPrompt prompt,
  }) async {
    signedAliases.add(alias);
    signed.add(data);
    prompts.add(prompt);
    if (failure != null) return Error(failure!);
    if (signFailures.isNotEmpty) return Error(signFailures.removeAt(0));
    return Success(fakeSignature);
  }

  @override
  Future<Result<bool>> exists(String alias) async {
    if (failure != null) return Error(failure!);
    return Success(present?.contains(alias) ?? true);
  }

  @override
  Future<Result<void>> delete(String alias) async {
    deleted.add(alias);
    if (failure != null) return Error(failure!);
    present?.remove(alias);
    return const Success(null);
  }
}

/// Biometria (local_auth) falsa que cuenta cuantas veces se pidio.
class CountingBiometrics implements BiometricService {
  /// Crea el fake; [ok] es lo que contesta `authenticate`, salvo que
  /// [result] fije un desenlace concreto.
  CountingBiometrics({this.ok = true, this.result});

  /// Lo que contesta `authenticate`.
  bool ok;

  /// Si no es nulo, gana sobre [ok].
  BiometricAuthResult? result;

  /// Cuantas veces se pidio la biometria.
  int prompts = 0;

  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    prompts++;
    return result ??
        (ok ? const BiometricConfirmed() : const BiometricCancelled());
  }
}

/// El fallo de una llave que no se puede usar en este telefono.
const unsupportedKeyFailure = DeviceKeyFailure(
  reason: DeviceKeyFailureReason.unsupported,
);
