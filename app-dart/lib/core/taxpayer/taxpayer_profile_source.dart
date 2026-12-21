import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

/// Perfil del padron de quien inicio sesion.
///
/// Lo consumen Inicio, Perfil y RIF, y por eso vive en `core` (regla 6 de
/// CLAUDE.md). Devuelve el DTO dentro de un [Result]: **aca muere el
/// `DioException`**, y cada feature mapea el DTO a su entity en su `data/`.
abstract interface class TaxpayerProfileSource {
  /// `GET /api/taxpayers/profile/me`. Nunca lanza.
  Future<Result<TaxpayerProfileDto>> me();

  /// Descarta el perfil cacheado.
  ///
  /// Lo llama quien escribe en el padron —domicilio, telefonos, correo—: a
  /// partir de ahi el perfil guardado ya no es el que devolveria el servidor.
  void invalidate();
}

/// Implementacion real, con una cache que dura lo que la sesion.
///
/// - **Una sola request aunque la pidan varias pantallas a la vez**: se
///   comparte el `Future` en vuelo.
/// - **Un error no se guarda**, asi el "Reintentar" de cada pantalla vuelve a
///   pedir.
/// - **Se limpia cuando la sesion deja de estar autenticada o cambia de
///   identidad** (`signin-switch`/`signin-back`). Sin esto, entrar con otra
///   cuenta —o cambiarse a una empresa— mostraria el perfil de la anterior.
///
/// No hay expiracion por tiempo: el dato del padron no cambia de forma
/// relevante durante una sesion, que dura 8 horas como maximo.
class ApiTaxpayerProfileSource implements TaxpayerProfileSource {
  /// Crea la fuente y se suscribe a la sesion.
  ApiTaxpayerProfileSource(this._api, this._session)
    : _epoch = _session.identityEpoch {
    _session.addListener(_handleSessionChange);
  }

  /// Epoca de identidad de lo que esta en la cache.
  int _epoch;

  final TaxpayerApi _api;
  final SessionController _session;
  Future<Result<TaxpayerProfileDto>>? _cached;

  @override
  Future<Result<TaxpayerProfileDto>> me() {
    final cached = _cached;
    if (cached != null) return cached;

    final request = _fetch();
    _cached = request;
    // Se descarta solo si sigue siendo la request vigente: si hubo logout
    // mientras volaba, la cache ya se limpio y no hay que tocarla.
    unawaited(
      request.then((result) {
        if (result is Error && identical(_cached, request)) _cached = null;
      }),
    );
    return request;
  }

  Future<Result<TaxpayerProfileDto>> _fetch() async {
    try {
      return Success(await _api.profileMe());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un cambio de contrato revienta en el `fromJson` generado con un
      // `TypeError`, no con un `DioException`. Dejarlo escapar seria un crash.
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  @override
  void invalidate() => _cached = null;

  void _handleSessionChange() {
    // Un switch deja la sesion autenticada pero con otra persona: la epoca es
    // lo que lo delata.
    if (_session.status != SessionStatus.authenticated ||
        _session.identityEpoch != _epoch) {
      _cached = null;
      _epoch = _session.identityEpoch;
    }
  }

  /// Quita la suscripcion a la sesion.
  void dispose() => _session.removeListener(_handleSessionChange);
}

/// Implementacion en memoria para `USE_FAKE_AUTH`.
///
/// Devuelve a Mariana Salas, persona natural, coherente con el usuario del
/// `FakeAuthRemoteDataSource` y con los datos de demostracion del resto de la
/// app. Nada de lo que hay aca es un dato real.
class FakeTaxpayerProfileSource implements TaxpayerProfileSource {
  /// Crea el fake.
  const FakeTaxpayerProfileSource({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  /// Perfil que devuelve.
  static const demoProfile = TaxpayerProfileDto(
    rif: 'V123456789',
    nationalId: '00000001',
    firstName: 'MARIANA',
    lastName: 'SALAS',
    personhood: CodeDescriptionDto(
      code: '1',
      description: 'PERSONA NATURAL VENEZOLANA',
    ),
    email: 'mariana.salas@ejemplo.test',
    certificateIssuedOn: '2024-03-12',
    certificateExpiry: '2027-03-12',
    fiscalAddress: FiscalAddressDto(
      roadType: CodeDescriptionDto(description: 'AV. PRINCIPAL'),
      sectorType: CodeDescriptionDto(description: 'CENTRO'),
      city: CodeDescriptionDto(description: 'CARACAS'),
      municipality: CodeDescriptionDto(description: 'LIBERTADOR'),
      state: CodeDescriptionDto(description: 'DISTRITO CAPITAL'),
      primaryPhone: '0412-000-0001',
    ),
  );

  @override
  Future<Result<TaxpayerProfileDto>> me() async {
    await Future<void>.delayed(latency);
    return const Success(demoProfile);
  }

  /// No hay cache que descartar: el fake devuelve siempre el mismo perfil.
  @override
  void invalidate() {}
}
