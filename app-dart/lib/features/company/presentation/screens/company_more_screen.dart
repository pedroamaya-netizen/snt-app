import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/services_menu.dart';

/// A donde puede ir el usuario desde Servicios de la empresa.
///
/// Enumerados uno por uno y sin `default`: sumar un destino rompe la
/// compilacion hasta que alguien decida a donde va.
enum CompanyDestination {
  /// Datos y RIF de la empresa.
  taxId,

  /// Estado de cuenta de la empresa.
  accountStatement,

  /// Cartelera fiscal.
  portfolio,

  /// Expediente societario: los datos del SAREN.
  corporateRecord,

  /// Personas y accesos.
  people,

  /// Accionistas y beneficiarios.
  structure,

  /// Establecimientos: sede y sucursales.
  establishments,

  /// Actividad y auditoria: el historial de la empresa.
  activity,

  /// Asesor tributario.
  assistant,
}

/// Raiz de la pestaña Servicios cuando el perfil es la empresa: el
/// `MenuMas` del diseño del 21/11.
///
/// Se ve como la de la persona (`ServicesScreen`): las mismas secciones, mas
/// "Empresa". Bajo el titulo, quien entro y su rol en la empresa («Mariana
/// Salas, accionista»), sin el %: el nombre sale de la cuenta de origen del
/// cambio y el rol, de `companyRoleLabel`. La cuenta de la propia empresa no
/// lleva bajada. Las notificaciones estan en la campana y la seguridad en
/// Perfil.
///
/// Como en el prototipo, todas las filas se ven con cualquier rol: lo que el
/// rol no puede hacer lo dice cada pantalla.
class CompanyMoreScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const CompanyMoreScreen({
    required this.actions,
    super.key,
    this.onDestination,
  });

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Abre un destino.
  final ValueChanged<CompanyDestination>? onDestination;

  /// Si se ve "Ayuda y comunicación" (el asesor tributario). Apagada desde
  /// el 2026-11-17, como en `ServicesScreen`: para volver a mostrarla, ponerla
  /// en `true` en las dos y en `SupportRoutes.assistantEnabled`.
  static const helpSectionEnabled = false;

  /// Las secciones, en el orden de la persona.
  static const sections = <ServicesMenuSection<CompanyDestination>>[
    (
      title: 'Mi RIF y pagos',
      rows: [
        (
          icon: LucideIcons.idCard,
          title: 'Mi RIF',
          description: 'Datos y comprobante del RIF de la empresa',
          destination: CompanyDestination.taxId,
        ),
        (
          icon: LucideIcons.wallet,
          title: 'Estado de cuenta',
          description: 'Transacciones y compromisos',
          destination: CompanyDestination.accountStatement,
        ),
      ],
    ),
    (
      title: 'Documentos',
      rows: [
        (
          icon: LucideIcons.folderOpen,
          title: 'Cartelera fiscal',
          description: 'Obligaciones declaradas y pagadas',
          destination: CompanyDestination.portfolio,
        ),
        (
          icon: LucideIcons.briefcase,
          title: 'Mi expediente',
          description: 'Actas y documentos del SAREN',
          destination: CompanyDestination.corporateRecord,
        ),
      ],
    ),
    (
      title: 'Empresa',
      rows: [
        (
          icon: LucideIcons.userCog,
          title: 'Personas y accesos',
          description: 'Usuarios autorizados y solicitudes',
          destination: CompanyDestination.people,
        ),
        (
          icon: LucideIcons.briefcase,
          title: 'Accionistas y beneficiarios',
          description: 'Estructura de la empresa',
          destination: CompanyDestination.structure,
        ),
        (
          icon: LucideIcons.mapPin,
          title: 'Establecimientos',
          description: 'Sede y sucursales',
          destination: CompanyDestination.establishments,
        ),
        (
          icon: LucideIcons.chartColumn,
          title: 'Actividad y auditoría',
          description: 'Quién hizo qué en la empresa',
          destination: CompanyDestination.activity,
        ),
      ],
    ),
    if (helpSectionEnabled)
      (
        title: 'Ayuda y comunicación',
        rows: [
          (
            icon: LucideIcons.bot,
            title: 'Asesor tributario',
            description: 'Orientación informativa',
            destination: CompanyDestination.assistant,
          ),
        ],
      ),
  ];

  /// «{persona}, {rol}» de quien entro a la empresa, o `null` si la sesion
  /// es la de la propia empresa o no se sabe quien es.
  static String? _who(WidgetRef ref) {
    final links = ref.watch(sessionLinksProvider);
    final origin = links.origin;
    final active = ref.watch(activeProfileProvider);
    final name = origin?.displayName?.trim();
    if (origin == null ||
        origin.isLegalEntity ||
        name == null ||
        name.isEmpty ||
        active is! CompanyProfileSelection) {
      return null;
    }
    final role =
        links.companies
            .where((company) => company.rif == rawRif(active.rif))
            .firstOrNull
            ?.roleLabel ??
        '';
    return role.isEmpty ? name : '$name, ${role.toLowerCase()}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ServicesMenu<CompanyDestination>(
      sections: sections,
      actions: actions,
      subtitle: _who(ref),
      onDestination: onDestination,
      scrollKey: const Key('company_more_scroll'),
      rowKeyPrefix: 'company_menu_',
    );
  }
}
