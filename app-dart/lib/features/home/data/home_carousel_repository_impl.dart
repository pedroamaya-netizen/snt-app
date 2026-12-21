import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/home/data/home_card_dto.dart';
import 'package:seniat/features/home/data/home_carousel_api.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/home_carousel_repository.dart';

/// [HomeCarouselRepository] contra `GET /api/home/carousel`.
///
/// No guarda nada: las tarjetas cambian con los pagos y con el dia, y el
/// contrato pide volver a pedirlas en cada entrada al Inicio. El servicio ya
/// espera hasta 13,5 s antes de responder 503, por eso el timeout de lectura
/// del cliente (20 s) alcanza.
class ApiHomeCarouselRepository implements HomeCarouselRepository {
  /// Crea el repositorio sobre [_api].
  const ApiHomeCarouselRepository(this._api);

  final HomeCarouselApi _api;

  @override
  Future<Result<List<HomeCard>>> cards() async {
    try {
      final json = await _api.carousel();
      if (json is! Map<String, dynamic>) {
        throw const FormatException('La respuesta no es un objeto.');
      }
      final items = json['cards'];
      if (items is! List) {
        throw const FormatException('`cards` no es un arreglo.');
      }
      // Sin nada que mostrar llega `cards: []` (desde el 2026-11-25 ya no
      // existe la tarjeta «Sin informaciones») y el Inicio esconde «De
      // interés».
      return Success(
        List.unmodifiable([
          for (final item in items) HomeCardDto.fromJson(item).toEntity(),
        ]),
      );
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

/// [HomeCarouselRepository] del modo `USE_FAKE_AUTH`: sin tarjetas.
///
/// Con el login falso no hay un token que el backend acepte, y pedir el
/// carrusel real terminaria en un 401 que cierra la sesion. Tampoco se
/// inventan tarjetas: el Inicio se muestra sin carrusel.
class EmptyHomeCarouselRepository implements HomeCarouselRepository {
  /// Crea el repositorio.
  const EmptyHomeCarouselRepository();

  @override
  Future<Result<List<HomeCard>>> cards() async => const Success(<HomeCard>[]);
}
