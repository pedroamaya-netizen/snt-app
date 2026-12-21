import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/saren_api.dart';
import 'package:seniat/features/onboarding/data/saren_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/domain/saren_repository.dart';

/// Consulta real a SAREN, a traves de `external-bridge-service`.
class ApiSarenRepository implements SarenRepository {
  /// Crea el repositorio sobre [_api].
  const ApiSarenRepository(this._api);

  /// Mensaje cuando SAREN no responde.
  ///
  /// El backend responde 502 tanto si SAREN esta caido como si no acepta las
  /// credenciales del servicio. Para la persona es lo mismo: no es su culpa y
  /// lo unico que puede hacer es volver a intentar.
  static const unavailableMessage =
      'El servicio de SAREN no está disponible en este momento. '
      'Intenta de nuevo más tarde.';

  final SarenApi _api;

  @override
  Future<Result<SarenCompany>> findCompany({
    required String letter,
    required String number,
  }) async {
    try {
      final dto = await _api.findCompany(
        rif: number.trim(),
        letter: letter.trim().toUpperCase(),
      );
      return Success(dto.toEntity());
    } on DioException catch (exception) {
      final failure = failureFrom(exception);
      return Error(
        failure is ServerFailure
            ? ServerFailure(
                statusCode: failure.statusCode,
                message: unavailableMessage,
                cause: exception,
              )
            : failure,
      );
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

/// SAREN de demo para `USE_FAKE_AUTH`.
///
/// Solo conoce el RIF de [CompanyDemoSource]; cualquier otro no existe, para
/// poder recorrer tambien el caso del RIF que SAREN no tiene.
class FakeSarenRepository implements SarenRepository {
  /// Crea la fuente con [latency] simulada.
  const FakeSarenRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Demora simulada de la red.
  final Duration latency;

  @override
  Future<Result<SarenCompany>> findCompany({
    required String letter,
    required String number,
  }) async {
    // Sin latencia no se crea timer: dentro del reloj falso de un test de
    // widgets, un `Future.delayed(Duration.zero)` que nadie bombea no termina
    // nunca.
    if (latency > Duration.zero) await Future<void>.delayed(latency);

    final isKnown =
        letter.toUpperCase() == 'J' &&
        number.trim() ==
            '${CompanyDemoSource.knownRifBody}'
                '${CompanyDemoSource.knownRifCheckDigit}';
    if (!isKnown) {
      return const Error(
        NotFoundFailure(
          message: 'No se encontró la empresa con los datos proporcionados.',
        ),
      );
    }
    return Success(CompanyDemoSource.sarenRecord);
  }
}
