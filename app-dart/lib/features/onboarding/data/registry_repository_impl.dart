import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/inscription_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';

/// Busqueda en el padron por `rifPrevio`.
///
/// Se busca por RIF y no por los datos de la persona: el RIF viene en la
/// sesion, y la otra busqueda pide la fecha de nacimiento, que ni el token ni
/// `/api/auth/me` traen.
class ApiRegistryRepository implements RegistryRepository {
  /// Crea el repositorio sobre [_api].
  const ApiRegistryRepository(this._api);

  final InscriptionApi _api;

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    try {
      final dto = await _api.searchByPreviousRif(rif.trim().toUpperCase());
      return Success(dto.toEntity());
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

/// Padron de demo para `USE_FAKE_AUTH`: el perfil falso no existe en dev.
///
/// Todos estan inscritos menos la empresa del SAREN de demo, que es la que
/// el camino B inscribe.
class FakeRegistryRepository implements RegistryRepository {
  /// Crea la fuente con [latency] simulada.
  const FakeRegistryRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada de la red.
  final Duration latency;

  /// RIF crudo de `CompanyDemoSource.sarenCompany`, sin inscribir.
  static const unregisteredCompanyRif = 'J500733780';

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    // Sin latencia no se crea timer: dentro del reloj falso de un test de
    // widgets, un `Future.delayed(Duration.zero)` que nadie bombea no termina
    // nunca, y "sin latencia" no deberia depender de un reloj.
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final raw = rif.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (raw == unregisteredCompanyRif) {
      return const Success(RegistryStatus.notFound());
    }
    return const Success(RegistryStatus.registered(taxpayerId: 1));
  }
}
