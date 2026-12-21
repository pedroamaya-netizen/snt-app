import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';

/// Las tarjetas del carrusel de Inicio del contribuyente de la sesion.
///
/// El contribuyente sale del token: para un delegado son las del
/// representado. **Nunca lanza.**
// Un solo metodo a proposito: es el punto que los tests y el modo
// `USE_FAKE_AUTH` sustituyen.
// ignore: one_member_abstracts
abstract interface class HomeCarouselRepository {
  /// Las tarjetas, en el orden en que se muestran. Nunca se guardan: cada
  /// entrada al Inicio las vuelve a pedir.
  Future<Result<List<HomeCard>>> cards();
}
