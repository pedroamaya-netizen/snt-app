import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/format/person_initials.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/home_dashboard.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';

/// Campana y avatar de las raices de pestaña: el `AccionesCuenta` del
/// prototipo.
///
/// La campana abre las notificaciones y cuenta las no leidas de
/// `GET /api/notifications` por su cuenta, asi que las vistas solo pasan sus
/// datos de perfil. Con [invoicingEnabled] (por defecto, el interruptor
/// `FACTURACION`) va antes el «Lector QR» de la facturacion. El avatar
/// **siempre** abre «Cambiar de perfil» (diseño del 21/11): sin empresas, ahi
/// estan Solicitudes e invitaciones y Vincular otra empresa.
List<Widget> homeAccountButtons({
  required String initials,
  required bool isCompany,
  required ValueChanged<HomeDestination> onDestination,
  bool invoicingEnabled = AppConfig.invoicingEnabled,
}) => [
  if (invoicingEnabled)
    TabHeaderButton(
      key: const Key('home_qr_reader_button'),
      icon: LucideIcons.scanLine,
      label: 'Lector QR',
      onPressed: () => onDestination(HomeDestination.invoicingQrReader),
    ),
  _NotificationsBell(
    onPressed: () => onDestination(HomeDestination.notifications),
  ),
  ProfileAvatarButton(
    key: const Key('home_profile_avatar'),
    initials: initials,
    isCompany: isCompany,
    onPressed: () => onDestination(HomeDestination.profileSelector),
  ),
];

/// [homeAccountButtons] con los datos del Inicio, para las pestañas que no
/// son el Inicio (Servicios, el menu de la empresa).
///
/// Mientras el Inicio carga, o si fallo, no muestra nada: sin datos no hay
/// iniciales que decir.
class HomeAccountActions extends ConsumerWidget {
  /// Crea las acciones.
  const HomeAccountActions({
    required this.onDestination,
    super.key,
    this.invoicingEnabled = AppConfig.invoicingEnabled,
  });

  /// Lo que pide cada boton.
  final ValueChanged<HomeDestination> onDestination;

  /// Si se ve el «Lector QR». Inyectable para las pruebas.
  final bool invoicingEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeProvider).value;
    final buttons = switch (data) {
      PersonalHomeData(:final data) => homeAccountButtons(
        initials: personInitials(data.fullName),
        isCompany: false,
        onDestination: onDestination,
        invoicingEnabled: invoicingEnabled,
      ),
      CompanyHomeData(:final data) => homeAccountButtons(
        initials: companyInitials(data.legalName),
        isCompany: true,
        onDestination: onDestination,
        invoicingEnabled: invoicingEnabled,
      ),
      null => const <Widget>[],
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, button) in buttons.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          button,
        ],
      ],
    );
  }
}

/// La campana, con el numero de avisos sin leer.
///
/// Mientras la lista carga o si fallo, muestra lo ultimo que se supo (o
/// ninguno): un numero inventado haria buscar avisos que no estan.
class _NotificationsBell extends ConsumerWidget {
  const _NotificationsBell({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TabHeaderButton(
    key: const Key('home_notifications_button'),
    icon: LucideIcons.bell,
    label: 'Notificaciones',
    count: ref.watch(unreadNotificationsProvider),
    onPressed: onPressed,
  );
}
