import 'package:flutter/foundation.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';

/// Estatus de una tarjeta del carrusel. Decide su color, no su contenido.
///
/// Sale del `type` del backend; cada uno tiene el tono que dio diseno
/// (`TodayNoticeTone`).
enum HomeCardStatus {
  /// `ALERT`: una obligacion vencida, o un aviso urgente («Atención»).
  risk,

  /// `WARNING`: una obligacion por vencer («Por vencer»).
  due,

  /// `SUCCESS`: esta al dia («Buenas noticias»).
  achievement,

  /// `INFORMATION`, o un `type` desconocido («Para tu información»).
  info,
}

/// Una tarjeta del carrusel de Inicio, tal como la arma el backend
/// (`GET /api/home/carousel`).
///
/// La app no la filtra, no la ordena y no le cambia el texto: [title],
/// [description] y [actionLabel] llegan ya formateados. Lo unico que decide
/// la app es el tono (por [status]) y si la tarjeta tiene boton (por [link]).
@immutable
class HomeCard {
  /// Crea la tarjeta.
  const HomeCard({
    required this.status,
    required this.title,
    required this.description,
    this.code,
    this.link,
    this.actionLabel,
  });

  /// Estatus, que decide el color. Sale del `type` del backend.
  final HomeCardStatus status;

  /// Titulo.
  final String title;

  /// Texto.
  final String description;

  /// Que tarjeta es (`OBLIGATION_OVERDUE`, `NOTICE`…), o `null` si el
  /// backend no lo manda. Solo informa: el destino sale de [link], que es lo
  /// que sirve tambien para los avisos.
  final String? code;

  /// Texto del boton tal como lo manda el backend, o `null`. Solo cuenta si
  /// hay [link]; sin el, la app pone el suyo.
  final String? actionLabel;

  /// A donde lleva la tarjeta, o `null` si no lleva a ningun lado: el
  /// backend no mando enlace, o mando uno que la app no sabe abrir.
  final HomeCardLink? link;

  @override
  bool operator ==(Object other) =>
      other is HomeCard &&
      other.status == status &&
      other.title == title &&
      other.description == description &&
      other.code == code &&
      other.link == link &&
      other.actionLabel == actionLabel;

  @override
  int get hashCode =>
      Object.hash(status, title, description, code, link, actionLabel);
}

/// El enlace de una [HomeCard].
@immutable
sealed class HomeCardLink {
  const HomeCardLink();
}

/// Una pantalla de la app (`linkType: INTERNAL`).
final class InternalHomeCardLink extends HomeCardLink {
  /// Crea el enlace.
  const InternalHomeCardLink(this.destination);

  /// Pantalla que abre.
  final HomeDestination destination;

  @override
  bool operator ==(Object other) =>
      other is InternalHomeCardLink && other.destination == destination;

  @override
  int get hashCode => destination.hashCode;
}

/// Una pagina web `https` (`linkType: EXTERNAL`).
final class ExternalHomeCardLink extends HomeCardLink {
  /// Crea el enlace.
  const ExternalHomeCardLink(this.uri);

  /// Direccion completa, siempre `https` y con host.
  final Uri uri;

  @override
  bool operator ==(Object other) =>
      other is ExternalHomeCardLink && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}
