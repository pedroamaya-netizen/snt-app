import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';

/// Una tarjeta de `GET /api/home/carousel`, con los nombres del JSON.
///
/// Escrito a mano. Es estricto con el texto: si falta `title` o
/// `description` lanza [FormatException], porque una tarjeta a medias es
/// peor que decir que no se pudo cargar. Es tolerante con lo que el contrato
/// manda tolerar: un `type` desconocido es `INFORMATION`, y un enlace que la
/// app no sabe abrir deja la tarjeta sin boton.
///
/// `code` y `actionLabel` llegan desde el 2026-11-25
/// (`../docs/2026-11-25-carrusel-y-calendario.md`). `actionLabel`, `link` y
/// `linkType` vienen los tres o ninguno.
class HomeCardDto {
  /// Crea el DTO.
  const HomeCardDto({
    required this.title,
    required this.description,
    required this.type,
    this.link,
    this.linkType,
    this.code,
    this.actionLabel,
  });

  /// Lee un elemento de `cards`.
  factory HomeCardDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('La tarjeta no es un objeto.');
    }
    return HomeCardDto(
      title: _string(json, 'title'),
      description: _string(json, 'description'),
      type: _string(json, 'type'),
      link: _optionalString(json, 'link'),
      linkType: _optionalString(json, 'linkType'),
      code: _optionalString(json, 'code'),
      actionLabel: _optionalString(json, 'actionLabel'),
    );
  }

  /// Titulo, ya formateado.
  final String title;

  /// Texto, ya formateado.
  final String description;

  /// `ALERT`, `WARNING`, `SUCCESS` o `INFORMATION`.
  final String type;

  /// Ruta interna o URL `https`, o `null`.
  final String? link;

  /// `INTERNAL` o `EXTERNAL`, o `null`.
  final String? linkType;

  /// Que tarjeta es: `OBLIGATION_OVERDUE`, `OBLIGATION_DUE_SOON`,
  /// `UP_TO_DATE`, `WITHHOLDING_UNRECONCILED` o `NOTICE`. `null` en un
  /// backend anterior al 2026-11-25.
  final String? code;

  /// Texto del boton («Ver calendario», «Conocer más»…), o `null`.
  final String? actionLabel;

  /// Rutas `INTERNAL` que la app sabe abrir.
  ///
  /// Es la lista que se le paso a backend
  /// (`../docs/rutas-internas-carrusel.md`): si se agrega una aca, avisarles.
  static const internalRoutes = <String, HomeDestination>{
    'calendario-obligaciones': HomeDestination.calendar,
    'cartelera': HomeDestination.portfolio,
    'rif': HomeDestination.taxId,
    'rif/actualizar': HomeDestination.taxIdUpdate,
    // «Mis pagos» ya no existe (diseño del 21/11): el enlace viejo abre el
    // Estado de cuenta.
    'pagos': HomeDestination.accountStatement,
    'estado-cuenta': HomeDestination.accountStatement,
    'estado-cuenta/compromisos': HomeDestination.accountStatementCommitments,
    'estado-cuenta/no-conciliados':
        HomeDestination.accountStatementUnreconciled,
    'notificaciones': HomeDestination.notifications,
    'notificaciones/preferencias': HomeDestination.notificationPreferences,
    'perfil': HomeDestination.profile,
    'perfil/editar': HomeDestination.profileEdit,
    'perfil/domicilio': HomeDestination.profileAddress,
    'perfil/seguridad': HomeDestination.profileSecurity,
    'perfil/empresas': HomeDestination.profileCompanies,
  };

  /// La convierte en la tarjeta del dominio.
  HomeCard toEntity() => HomeCard(
    status: switch (type.trim()) {
      'ALERT' => HomeCardStatus.risk,
      'WARNING' => HomeCardStatus.due,
      'SUCCESS' => HomeCardStatus.achievement,
      _ => HomeCardStatus.info,
    },
    title: title,
    description: description,
    code: _trimmedOrNull(code),
    link: _link(),
    actionLabel: _trimmedOrNull(actionLabel),
  );

  static String? _trimmedOrNull(String? value) => switch (value?.trim()) {
    final text? when text.isNotEmpty => text,
    _ => null,
  };

  HomeCardLink? _link() {
    final target = link?.trim();
    if (target == null || target.isEmpty) return null;
    return switch (linkType?.trim()) {
      'INTERNAL' => switch (internalRoutes[target]) {
        final destination? => InternalHomeCardLink(destination),
        null => null,
      },
      'EXTERNAL' => switch (Uri.tryParse(target)) {
        final uri? when uri.isScheme('https') && uri.host.isNotEmpty =>
          ExternalHomeCardLink(uri),
        _ => null,
      },
      _ => null,
    };
  }

  static String _string(Map<String, dynamic> json, String key) =>
      switch (json[key]) {
        final String value => value,
        _ => throw FormatException('`$key` no es un texto.'),
      };

  static String? _optionalString(Map<String, dynamic> json, String key) =>
      switch (json[key]) {
        null => null,
        final String value => value,
        _ => throw FormatException('`$key` no es un texto.'),
      };
}
