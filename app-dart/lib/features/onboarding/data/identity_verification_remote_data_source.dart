import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';
import 'package:seniat/features/onboarding/data/saime_api.dart';

/// Origen remoto de la verificacion facial.
///
/// Existe la interfaz —y no se usa [SaimeApi] directamente— para poder cambiar
/// la implementacion real por [FakeIdentityVerificationRemoteDataSource] cuando
/// se trabaja sin backend, sin tocar el repositorio.
///
/// **Contrato de errores:** las implementaciones lanzan `DioException`, igual
/// que retrofit. El repositorio es el que traduce a `Failure`.
abstract interface class IdentityVerificationRemoteDataSource {
  /// `POST /api/saime/verifications`.
  Future<SaimeTransactionDto> start({
    required String identificationCode,
    required String identificationSerial,
  });

  /// `GET /api/saime/verifications/{code}`.
  Future<SaimeTransactionDto> status(String code);
}

/// Implementacion contra la API real.
class ApiIdentityVerificationRemoteDataSource
    implements IdentityVerificationRemoteDataSource {
  /// Crea el datasource sobre el cliente REST generado.
  const ApiIdentityVerificationRemoteDataSource(this._api);

  final SaimeApi _api;

  @override
  Future<SaimeTransactionDto> start({
    required String identificationCode,
    required String identificationSerial,
  }) => _api.startVerification(
    StartFaceVerificationRequestDto(
      identificationCode: identificationCode,
      identificationSerial: identificationSerial,
    ),
  );

  @override
  Future<SaimeTransactionDto> status(String code) => _api.verification(code);
}

/// Implementacion en memoria, para trabajar sin backend.
///
/// Se activa junto con `USE_FAKE_AUTH`, que `AppConfig` cruza con el flavor y
/// **no puede quedar activa fuera de `dev`**.
///
/// Simula el unico comportamiento que importa del flujo real: la primera
/// consulta sigue en `PENDING` y la siguiente ya trae el desenlace. Un fake que
/// respondiera el resultado de una vez esconderia el estado de espera, que es
/// justo donde la pantalla puede fallar.
class FakeIdentityVerificationRemoteDataSource
    implements IdentityVerificationRemoteDataSource {
  /// Crea el fake.
  FakeIdentityVerificationRemoteDataSource({
    this.latency = const Duration(milliseconds: 400),
    this.pendingResponses = 1,
    this.finalStatus = 'APPROVED',
  });

  /// Demora simulada de cada llamada.
  final Duration latency;

  /// Cuantas consultas responden `PENDING` antes del desenlace.
  final int pendingResponses;

  /// Estado con el que termina la verificacion simulada.
  final String finalStatus;

  /// Codigo que devuelve el fake al crear la transaccion.
  static const demoCode = 'fake-saime-transaction';

  var _queries = 0;

  @override
  Future<SaimeTransactionDto> start({
    required String identificationCode,
    required String identificationSerial,
  }) async {
    await Future<void>.delayed(latency);
    _queries = 0;

    return const SaimeTransactionDto(
      code: demoCode,
      status: 'PENDING',
      attempts: 0,
    );
  }

  @override
  Future<SaimeTransactionDto> status(String code) async {
    await Future<void>.delayed(latency);

    final pending = _queries < pendingResponses;
    _queries++;

    return SaimeTransactionDto(
      code: code,
      status: pending ? 'PENDING' : finalStatus,
      result: pending ? null : finalStatus,
      attempts: 1,
    );
  }
}
