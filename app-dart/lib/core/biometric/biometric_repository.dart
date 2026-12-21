import 'package:dio/dio.dart';
import 'package:seniat/core/biometric/biometric_api.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_dtos.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/session/auth_tokens.dart';

/// Los cinco endpoints del ingreso biometrico, ya traducidos a `Result`.
abstract interface class BiometricRepository {
  /// Registra la llave publica de este telefono con la clave de la cuenta.
  Future<Result<BiometricCredential>> register({
    required String publicKey,
    required String deviceName,
    required String password,
  });

  /// Pide un reto para [credentialId].
  Future<Result<BiometricChallenge>> challenge(String credentialId);

  /// Entra con el reto firmado y devuelve la sesion nueva.
  Future<Result<AuthTokens>> signIn({
    required String credentialId,
    required String challengeId,
    required String signature,
  });

  /// El equipo de la cuenta de la sesion (cero o uno).
  Future<Result<List<BiometricCredential>>> credentials();

  /// Desactiva [credentialId]. Con [bearer], usa ese token sin pasar por el
  /// interceptor de sesion (ver `BiometricSignin.unlinkWithBiometrics`).
  Future<Result<void>> revoke(String credentialId, {String? bearer});
}

/// Implementacion contra la API real.
class ApiBiometricRepository implements BiometricRepository {
  /// Crea el repositorio sobre [_api].
  const ApiBiometricRepository(this._api);

  final BiometricApi _api;

  @override
  Future<Result<BiometricCredential>> register({
    required String publicKey,
    required String deviceName,
    required String password,
  }) => _guard(() async {
    final dto = await _api.register(
      BiometricRegisterRequestDto(
        publicKey: publicKey,
        deviceName: deviceName,
        password: password,
      ),
    );
    return dto.toEntity();
  });

  @override
  Future<Result<BiometricChallenge>> challenge(String credentialId) =>
      _guard(() async {
        final dto = await _api.challenge(
          BiometricChallengeRequestDto(credentialId: credentialId),
        );
        return BiometricChallenge(id: dto.challengeId, nonce: dto.nonce);
      });

  @override
  Future<Result<AuthTokens>> signIn({
    required String credentialId,
    required String challengeId,
    required String signature,
  }) => _guard(() async {
    final dto = await _api.signIn(
      BiometricSignInRequestDto(
        credentialId: credentialId,
        challengeId: challengeId,
        signature: signature,
      ),
    );
    return AuthTokens(accessToken: dto.token);
  });

  @override
  Future<Result<List<BiometricCredential>>> credentials() => _guard(
    () async => [for (final dto in await _api.credentials()) dto.toEntity()],
  );

  @override
  Future<Result<void>> revoke(String credentialId, {String? bearer}) => _guard(
    () => bearer == null
        ? _api.revoke(credentialId)
        : _api.revokeWith(credentialId, 'Bearer $bearer'),
  );

  /// Igual que en auth: un `TypeError` del `fromJson` (el backend cambio un
  /// campo) es un fallo de contrato, no un crash.
  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Mapeo del DTO al equipo.
extension on BiometricCredentialDto {
  BiometricCredential toEntity() => BiometricCredential(
    id: credentialId,
    deviceName: deviceName,
    blocked: status == BiometricCredentialDto.blockedStatus,
    createdAt: DateTime.parse(createdAt),
    lastUsedAt: switch (lastUsedAt) {
      final value? => DateTime.parse(value),
      null => null,
    },
  );
}

/// Backend simulado para `USE_FAKE_AUTH` (solo dev).
///
/// Guarda un equipo en memoria y no verifica la firma: lo que se ejercita en
/// dev es el camino de la app, no la criptografia.
class FakeBiometricRepository implements BiometricRepository {
  /// Crea el fake. [latency] simula la red.
  FakeBiometricRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora de cada llamada.
  final Duration latency;

  BiometricCredential? _device;
  int _counter = 0;

  @override
  Future<Result<BiometricCredential>> register({
    required String publicKey,
    required String deviceName,
    required String password,
  }) async {
    await Future<void>.delayed(latency);
    final device = BiometricCredential(
      id: 'fake-credential-${++_counter}',
      deviceName: deviceName,
      blocked: false,
      createdAt: DateTime.now().toUtc(),
    );
    _device = device;
    return Success(device);
  }

  @override
  Future<Result<BiometricChallenge>> challenge(String credentialId) async {
    await Future<void>.delayed(latency);
    return Success(
      BiometricChallenge(
        id: 'fake-challenge-${++_counter}',
        nonce: 'fake-nonce',
      ),
    );
  }

  @override
  Future<Result<AuthTokens>> signIn({
    required String credentialId,
    required String challengeId,
    required String signature,
  }) async {
    await Future<void>.delayed(latency);
    if (_device?.id != credentialId) {
      return const Error(
        UnauthorizedFailure(
          message:
              'No se pudo iniciar sesión con la biometría. Inicie sesión con '
              'su clave.',
          code: BiometricErrors.signinDenied,
        ),
      );
    }
    return Success(AuthTokens(accessToken: 'fake-jwt-biometric-$_counter'));
  }

  @override
  Future<Result<List<BiometricCredential>>> credentials() async {
    await Future<void>.delayed(latency);
    return Success([?_device]);
  }

  @override
  Future<Result<void>> revoke(String credentialId, {String? bearer}) async {
    await Future<void>.delayed(latency);
    if (_device?.id != credentialId) {
      return const Error(
        NotFoundFailure(
          message: 'El dispositivo no existe o ya fue desactivado.',
          code: BiometricErrors.credentialNotFound,
        ),
      );
    }
    _device = null;
    return const Success(null);
  }
}
