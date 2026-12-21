import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/help_video_rail.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/tab_title.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/widgets/my_companies_section.dart';
import 'package:seniat/features/profile/presentation/widgets/profile_avatar.dart';

/// A donde puede ir el usuario desde Perfil.
///
/// Enumerados uno por uno y sin `default`, igual que `HomeDestination`: agregar
/// un destino rompe la compilacion hasta que alguien decida a donde va.
enum ProfileDestination {
  /// Datos personales y RIF.
  taxId,

  /// Domicilios.
  address,

  /// La pantalla Mis empresas («Ver todas (N)»).
  myCompanies,

  /// Solicitudes e invitaciones.
  companyRequests,

  /// Vincular otra empresa.
  linkCompany,

  /// Cambiar la clave.
  changePassword,

  /// Reingreso con biometria.
  biometric,

  /// Dispositivos y sesiones.
  sessions,

  /// Preferencias de notificacion.
  notifications,

  /// Centro de ayuda.
  help,

  /// «Videos de ayuda» («Ver todos» de «Aprende en un minuto»).
  helpVideos,

  /// Ayuda y soporte.
  support,

  /// Terminos y privacidad.
  terms,
}

/// Rama de Perfil del shell: el `Perfil` del prototipo v3.
///
/// Es de la cuenta de la sesion: operando como empresa, son los datos de la
/// empresa. **No navega**: recibe [onDestination], [onSwitchCompany],
/// [onEdit] y [onLogout], y el router decide.
class ProfileScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const ProfileScreen({
    required this.actions,
    super.key,
    this.onDestination,
    this.onSwitchCompany,
    this.onEdit,
    this.onLogout,
    this.onOpenVideo,
    this.clock = DateTime.now,
  });

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Abre uno de los destinos del menu.
  final ValueChanged<ProfileDestination>? onDestination;

  /// Cambia a una empresa de Mis empresas, por RIF.
  final ValueChanged<String>? onSwitchCompany;

  /// Abre Editar perfil.
  final VoidCallback? onEdit;

  /// Cierra la sesion.
  final VoidCallback? onLogout;

  /// Abre un video de ayuda, por id.
  final ValueChanged<String>? onOpenVideo;

  /// De donde sale "hoy" para «Última vez». Los tests lo fijan.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    // Se lee al construir: lo que reconstruye la pantalla al cerrar sesion
    // es el perfil, que se queda sin identidad.
    final session = ref.watch(sessionControllerProvider);
    final leaving =
        session.isClosing || session.status == SessionStatus.unauthenticated;
    final company = ref.watch(activeProfileProvider) is CompanyProfileSelection;
    final biometric = switch (ref.watch(biometricAccessProvider)) {
      AsyncData(:final value) => value.active,
      _ => false,
    };
    final passwordChangedAt = ref.watch(passwordChangedAtProvider).value;

    return AppTabScaffold(
      scrollKey: const Key('profile_scroll'),
      actions: actions,
      children: [
        Semantics(
          header: true,
          child: const TabTitle(
            child: Text('Perfil', style: AppTypography.taskTitle),
          ),
        ),
        ...switch (profile) {
          // Sin sesion (se esta cerrando) el perfil ya no se puede leer: el
          // error seria cierto pero inutil, porque la app va al login.
          AsyncLoading() || AsyncError() when leaving => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
          ],
          AsyncLoading() => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
          ],
          AsyncError(:final error) => [
            EmptyStateView(
              icon: LucideIcons.cloudOff,
              iconColor: AppColors.error,
              title: 'No pudimos cargar tu perfil',
              message: failureOf(error).message,
            ),
            AppButton.primary(
              key: const Key('profile_retry_button'),
              label: 'Reintentar',
              onPressed: () {
                retryFailedIdentity(ref);
                ref.invalidate(profileProvider);
              },
            ),
          ],
          AsyncData(:final value) => [
            _ProfileCard(
              profile: value,
              // Quien llega a Perfil ya paso la cedula y el rostro: el
              // guard retiene en el onboarding a quien lo tiene pendiente.
              // Con `unknown` (`/me` no respondio) no se afirma nada.
              verified: session.onboarding == OnboardingRequirement.none,
              onEdit: onEdit,
            ),
            // «Aprende en un minuto», tambien en el perfil de empresa
            // (PER-02). Solo si hay algun video de verdad que ver.
            if (availableHelpVideos.isNotEmpty)
              HelpVideoRail(
                onOpen: (id) => onOpenVideo?.call(id),
                onSeeAll: () =>
                    onDestination?.call(ProfileDestination.helpVideos),
              ),
            if (!company)
              MyCompaniesSection(
                onSwitchCompany: (rif) => onSwitchCompany?.call(rif),
                onSeeAll: () =>
                    onDestination?.call(ProfileDestination.myCompanies),
                onRequests: () =>
                    onDestination?.call(ProfileDestination.companyRequests),
                onLinkCompany: () =>
                    onDestination?.call(ProfileDestination.linkCompany),
              ),
            ..._sections(
              value,
              biometric: biometric,
              passwordAge: switch (passwordChangedAt) {
                final at? => 'Última vez: ${passwordAgeLabel(at, clock())}',
                null => null,
              },
            ),
            AppButton.destructiveGhost(
              key: const Key('profile_logout_button'),
              label: 'Cerrar sesión',
              icon: LucideIcons.logOut,
              onPressed: onLogout,
            ),
          ],
        },
      ],
    );
  }

  List<Widget> _sections(
    UserProfile profile, {
    required bool biometric,
    String? passwordAge,
  }) {
    Widget section(String title, List<_Item> items) => TabSection(
      title: title,
      child: GroupedList(
        rows: [
          for (final item in items)
            ListRow(
              key: Key('profile_menu_${item.destination.name}'),
              icon: item.icon,
              title: item.label,
              description: item.detail,
              onTap: () => onDestination?.call(item.destination),
            ),
        ],
      ),
    );

    return [
      section('Mi cuenta', [
        _Item(
          'Datos personales y RIF',
          LucideIcons.user,
          ProfileDestination.taxId,
          detail: profile.taxId,
        ),
        _Item(
          'Domicilios',
          LucideIcons.mapPin,
          ProfileDestination.address,
          detail: profile.address,
        ),
      ]),
      section('Seguridad', [
        // Sin «Verificar identidad»: la cedula y el rostro ya se validan en
        // el onboarding (diseno del 21/11).
        // «Última vez» desde `GET /api/user/security` (2026-11-26). Sin la
        // fecha (nunca se cambio o la lectura fallo), la fila va sin dato.
        _Item(
          'Cambiar clave',
          LucideIcons.lock,
          ProfileDestination.changePassword,
          detail: passwordAge,
        ),
        const _Item(
          'Dispositivos y sesiones',
          LucideIcons.smartphone,
          ProfileDestination.sessions,
          detail: 'Dónde está abierta tu cuenta',
        ),
        _Item(
          'Autenticación biométrica',
          LucideIcons.fingerprint,
          ProfileDestination.biometric,
          detail: biometric ? 'Activada' : 'Entras con tu clave',
        ),
      ]),
      section('Comunicación', const [
        _Item(
          'Preferencias de notificaciones',
          LucideIcons.bell,
          ProfileDestination.notifications,
          detail: 'Cuáles te avisan en el teléfono',
        ),
      ]),
      section('Soporte', const [
        _Item(
          'Centro de ayuda',
          LucideIcons.circleHelp,
          ProfileDestination.help,
        ),
        _Item(
          'Ayuda y soporte',
          LucideIcons.headphones,
          ProfileDestination.support,
        ),
        _Item(
          'Términos y privacidad',
          LucideIcons.bookOpen,
          ProfileDestination.terms,
        ),
      ]),
    ];
  }
}

class _Item {
  const _Item(this.label, this.icon, this.destination, {this.detail});

  final String label;
  final AppIconData icon;
  final ProfileDestination destination;
  final String? detail;
}

/// Avatar, nombre, RIF y la etiqueta «Identidad verificada».
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.verified,
    this.onEdit,
  });

  final UserProfile profile;
  final bool verified;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(initials: profile.initials),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.fullName, style: AppTypography.emptyTitle),
                Text(profile.taxId, style: AppTypography.cardDescription),
                if (verified) ...[
                  const SizedBox(height: 6),
                  const StatusTag(
                    key: Key('profile_identity_verified'),
                    label: 'Identidad verificada',
                    tone: StatusTone.success,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppBackButton(
            key: const Key('profile_edit_button'),
            onPressed: onEdit ?? () {},
            icon: LucideIcons.pencil,
            label: 'Editar perfil',
          ),
        ],
      ),
    );
  }
}

/// Cuanto paso desde [changedAt] hasta [now], como en el diseño («hace 3
/// meses»): hoy, ayer, días, meses (de 30 días) o años (de 365).
String passwordAgeLabel(DateTime changedAt, DateTime now) {
  final day = DateTime(changedAt.year, changedAt.month, changedAt.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return 'hoy';
  if (days == 1) return 'ayer';
  if (days < 30) return 'hace $days días';
  if (days < 365) {
    final months = days ~/ 30;
    return months == 1 ? 'hace 1 mes' : 'hace $months meses';
  }
  final years = days ~/ 365;
  return years == 1 ? 'hace 1 año' : 'hace $years años';
}
