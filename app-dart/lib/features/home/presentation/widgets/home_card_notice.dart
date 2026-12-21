import 'package:flutter/foundation.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/widgets/home_card_tone.dart';

/// Convierte una tarjeta del backend en un aviso del carrusel.
extension HomeCardNotice on HomeCard {
  /// El aviso, con el tono de su estatus y el texto tal como llego.
  ///
  /// El boton solo aparece si la tarjeta trae un enlace que la app sabe
  /// abrir. Su texto es el `actionLabel` del backend; el de la app queda de
  /// respaldo para una tarjeta que no lo traiga.
  TodayNotice toNotice({
    required ValueChanged<HomeDestination> onDestination,
    required ValueChanged<Uri> onOpenLink,
  }) {
    final card = link;
    return TodayNotice(
      tone: status.tone,
      title: title,
      text: description,
      actionLabel: switch (card) {
        null => null,
        _ when actionLabel != null => actionLabel,
        InternalHomeCardLink(:final destination) => destination.actionLabel,
        ExternalHomeCardLink() => 'Ver más',
      },
      onAction: switch (card) {
        InternalHomeCardLink(:final destination) => () => onDestination(
          destination,
        ),
        ExternalHomeCardLink(:final uri) => () => onOpenLink(uri),
        null => null,
      },
    );
  }
}

/// Texto del boton de un aviso que lleva a una pantalla de la app, cuando
/// la tarjeta no trae `actionLabel`.
extension on HomeDestination {
  String get actionLabel => switch (this) {
    HomeDestination.calendar => 'Ver calendario',
    HomeDestination.portfolio => 'Ver cartelera',
    HomeDestination.taxId => 'Ver mi RIF',
    HomeDestination.taxIdUpdate => 'Actualizar RIF',
    HomeDestination.accountStatement ||
    HomeDestination.accountStatementCommitments ||
    HomeDestination.accountStatementUnreconciled => 'Ver estado de cuenta',
    HomeDestination.notifications => 'Ver notificaciones',
    HomeDestination.notificationPreferences => 'Ver preferencias',
    HomeDestination.profile => 'Ver perfil',
    HomeDestination.profileEdit => 'Editar perfil',
    HomeDestination.profileAddress => 'Ver domicilio',
    HomeDestination.profileSecurity => 'Ver seguridad',
    HomeDestination.biometricAccess => 'Activar',
    HomeDestination.profileCompanies => 'Ver empresas',
    // Fuera del catalogo de rutas del carrusel: hoy no llegan.
    _ => 'Ver más',
  };
}
