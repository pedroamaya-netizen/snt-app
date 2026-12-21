import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/password_login_marker.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/home_dashboard.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';
import 'package:seniat/features/home/presentation/screens/company_home_view.dart';
import 'package:seniat/features/home/presentation/screens/personal_home_view.dart';
import 'package:seniat/features/home/presentation/widgets/home_card_notice.dart';
import 'package:seniat/features/home/presentation/widgets/home_skeleton.dart';

/// Pantalla principal. Requiere sesion: el guard del router la protege.
///
/// Elige entre las dos vistas segun el perfil activo, y resuelve los tres
/// estados del provider: cargando, error con reintento, y datos.
///
/// **No importa `features/auth`.** El nombre del usuario sale del propio
/// dashboard y el cierre de sesion entra por [onLogout], que cablea el router.
/// Ver la regla 6 de CLAUDE.md.
class HomeScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const HomeScreen({
    super.key,
    this.onLogout,
    this.onDestination,
    this.companyTasks,
    this.onRequirePhoneLink,
  });

  /// Cierra la sesion. Lo cablea el router con el notifier de auth.
  final VoidCallback? onLogout;

  /// Se llama con el destino elegido. El router decide la ruta.
  final ValueChanged<HomeDestination>? onDestination;

  /// Las primeras tareas de la empresa, para su Inicio.
  ///
  /// Las arma la feature `company` y las cablea el router: esta feature no
  /// puede importarla (regla 6 de CLAUDE.md).
  final Widget? companyTasks;

  /// Abre la pantalla obligatoria de vinculacion del telefono tras entrar con
  /// clave en un dispositivo sin vincular. Recibe `true` si la cuenta ya tiene
  /// biometria activa en otro telefono.
  final ValueChanged<bool>? onRequirePhoneLink;

  /// Mensaje cuando hay sesion pero no se pudo saber quien es el
  /// contribuyente.
  static const String identityUnavailableMessage =
      sessionTaxpayerUnavailableMessage;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _checkingOffer = false;

  void _scheduleOfferIfReady({
    required bool identityReady,
    required bool entryVisible,
    required bool hasDashboard,
    required String? marker,
  }) {
    if (_checkingOffer ||
        !identityReady ||
        entryVisible ||
        !hasDashboard ||
        marker == null) {
      return;
    }
    _checkingOffer = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_runOffer());
    });
  }

  Future<void> _runOffer() async {
    try {
      if (!mounted) return;
      final user = ref.read(passwordLoginMarkerProvider.notifier).take();
      if (user == null) return;
      if (ref.read(sessionLinksProvider).origin != null ||
          ref.read(activeProfileProvider) is! PersonalProfile) {
        ref.read(pendingBiometricPasswordProvider).clear();
        return;
      }
      final requirement = await ref
          .read(phoneLinkServiceProvider)
          .linkRequirement(user);
      if (!mounted) return;
      if (!requirement.required) {
        ref.read(pendingBiometricPasswordProvider).clear();
        return;
      }
      widget.onRequirePhoneLink?.call(requirement.otherDevice);
    } finally {
      _checkingOffer = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final taxpayerStatus = ref.watch(sessionTaxpayerStatusProvider);
    final entryVisible = ref.watch(homeEntryProvider);
    final marker = ref.watch(passwordLoginMarkerProvider);

    // Mientras no se sabe quien es el contribuyente, el perfil activo todavia
    // es el inicial por defecto (personal): pintar el panel ahora mostraria el
    // Inicio personal de demo a una empresa. Se espera, y si la identidad no
    // llega se ofrece reintentar en vez de quedarse girando.
    switch (taxpayerStatus) {
      case SessionTaxpayerStatus.resolving:
        return const HomeSkeleton();
      case SessionTaxpayerStatus.failed:
        return _LoadError(
          message: HomeScreen.identityUnavailableMessage,
          onRetry: ref.read(sessionTaxpayerRetryProvider),
          onLogout: widget.onLogout,
        );
      case SessionTaxpayerStatus.signedOut || SessionTaxpayerStatus.ready:
        break;
    }

    final state = ref.watch(homeProvider);
    _scheduleOfferIfReady(
      identityReady: true,
      entryVisible: entryVisible,
      hasDashboard: state.hasValue,
      marker: marker,
    );

    return switch (state) {
      AsyncValue(:final value?) => _Body(
        data: value,
        onDestination: widget.onDestination,
        companyTasks: widget.companyTasks,
      ),
      // El error no expulsa al usuario: la sesion sigue valida y lo que fallo
      // fue traer el panel. Mismo criterio que el Home anterior.
      AsyncValue(hasError: true, :final error) => _LoadError(
        message: failureOf(error!).message,
        onRetry: () => ref.invalidate(homeProvider),
        onLogout: widget.onLogout,
        // Si fallo el panel de una empresa, la hoja de perfiles no esta a la
        // vista. Solo se ofrece volver si la sesion viene de un switch: una
        // cuenta juridica propia no tiene a donde volver.
        backLabel: switch (ref.watch(sessionLinksProvider).origin) {
          final origin? => 'Volver a ${origin.label}',
          null => null,
        },
        onBackToPersonal: ref.watch(sessionLinksProvider).isSwitched
            ? () => ref
                  .read(profileSwitchProvider.notifier)
                  .select(const PersonalProfile())
            : null,
      ),
      _ => const HomeSkeleton(),
    };
  }
}

/// Elige la vista segun el tipo de dashboard recibido.
class _Body extends ConsumerWidget {
  const _Body({required this.data, this.onDestination, this.companyTasks});

  final HomeDashboard data;
  final ValueChanged<HomeDestination>? onDestination;
  final Widget? companyTasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = _notices(context, ref);
    // Solo la primera carga: al recargar se siguen viendo los avisos de antes
    // (Riverpod 3 conserva el valor), y tras un error no hay nada que esperar.
    final carousel = ref.watch(homeCarouselProvider);
    final loadingNotices = !carousel.hasValue && !carousel.hasError;
    return switch (data) {
      PersonalHomeData(data: final dashboard) => PersonalHomeView(
        data: dashboard,
        notices: notices,
        loadingNotices: loadingNotices,
        onDestination: (destination) => onDestination?.call(destination),
      ),
      CompanyHomeData(data: final dashboard) => CompanyHomeView(
        data: dashboard,
        canManagePeople: _canManagePeople(ref),
        notices: notices,
        loadingNotices: loadingNotices,
        onDestination: (destination) => onDestination?.call(destination),
        tasks: companyTasks,
      ),
    };
  }

  /// `true` si quien mira la empresa gestiona sus accesos: puede aprobar
  /// solicitudes o invitar (`/companies/me/session`). Falla cerrado: mientras
  /// carga o si falla, `false`, y se ofrece la Cartelera fiscal, que sirve a
  /// cualquier cargo.
  static bool _canManagePeople(WidgetRef ref) =>
      ref.watch(companyCanProvider(CompanyAction.approveAccessRequests)) ||
      ref.watch(companyCanProvider(CompanyAction.inviteUsers));

  /// Texto del 503 si el servicio no manda `message`.
  static const _unavailableText =
      'En este momento no podemos mostrar tu resumen. Intenta de nuevo en '
      'unos minutos.';

  /// Los avisos del carrusel: las tarjetas del backend, en su orden.
  ///
  /// - Si el RIF del panel no esta activo, ese aviso va antes que todo: es
  ///   de la app (`rifActive` de `profile/me`), no del carrusel, y sale
  ///   aunque el carrusel falle.
  /// - Mientras la biometria no este activa en este telefono, primero va la
  ///   invitacion «Recomendado» (diseno del 30/11). Es de la app, no del
  ///   backend: sale aunque el carrusel cargue o falle.
  /// - Mientras cargan la primera vez, ninguno: no es razon para frenar el
  ///   Inicio. En su lugar va el esqueleto del carrusel.
  /// - Ante un 503, un solo aviso con el `message` del servicio y
  ///   «Reintentar», como pide el contrato. El servicio ya espero hasta
  ///   13,5 s, asi que no se reintenta solo.
  /// - Ante cualquier otro error, ninguno.
  ///
  /// El error se mira antes que el valor porque Riverpod 3 conserva el
  /// anterior.
  List<TodayNotice> _notices(BuildContext context, WidgetRef ref) {
    final invite = ref.watch(biometricInviteProvider).value ?? false;
    final isRifInactive = switch (data) {
      PersonalHomeData(data: final dashboard) => dashboard.isRifInactive,
      CompanyHomeData(data: final dashboard) => dashboard.isRifInactive,
    };
    return [
      if (isRifInactive) _inactiveRifNotice,
      if (invite)
        _biometricInvite(
          biometricKindFor(Theme.of(context).platform),
          () => onDestination?.call(HomeDestination.biometricAccess),
        ),
      ..._backendNotices(context, ref),
    ];
  }

  /// El aviso de RIF no activo. Sin la situacion del padron, que es un
  /// control interno (QA, 2026-12-07). Sin boton: la app no tiene un tramite
  /// que lo resuelva, y un boton que no lleva a una solucion confunde.
  static const _inactiveRifNotice = TodayNotice(
    tone: TodayNoticeTone.risk,
    title: 'Tu RIF no está activo',
    text: 'Acude a tu oficina del SENIAT para regularizarlo.',
  );

  /// La invitacion a entrar con la huella o el rostro.
  static TodayNotice _biometricInvite(
    BiometricKind kind,
    VoidCallback onActivate,
  ) => TodayNotice(
    tone: TodayNoticeTone.due,
    tag: 'Recomendado',
    title: 'Entra con tu ${kind.label}',
    text: 'Sin escribir tu clave.',
    actionLabel: 'Activar',
    onAction: onActivate,
  );

  List<TodayNotice> _backendNotices(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeCarouselProvider);
    if (state case AsyncValue(hasError: true, :final error?)) {
      return switch (failureOf(error)) {
        ServerFailure(statusCode: 503, :final serverMessage) => [
          TodayNotice(
            tone: TodayNoticeTone.info,
            title: 'Resumen no disponible',
            text: serverMessage ?? _unavailableText,
            actionLabel: 'Reintentar',
            onAction: () => ref.invalidate(homeCarouselProvider),
          ),
        ],
        _ => const [],
      };
    }
    return [
      for (final card in state.value ?? const <HomeCard>[])
        card.toNotice(
          onDestination: (destination) => onDestination?.call(destination),
          onOpenLink: (uri) => _openLink(context, ref, uri),
        ),
    ];
  }

  Future<void> _openLink(BuildContext context, WidgetRef ref, Uri uri) async {
    final opened = await ref.read(externalLinkServiceProvider).open(uri);
    if (opened || !context.mounted) return;
    showAppToast(
      context,
      'No pudimos abrir el enlace',
      tone: AppToastTone.error,
    );
  }
}

/// Estado de error del panel, con reintento.
class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
    this.onLogout,
    this.onBackToPersonal,
    this.backLabel,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onLogout;
  final VoidCallback? onBackToPersonal;

  /// Texto del boton de volver ("Volver a JOSÉ PÉREZ").
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppIcon(
              LucideIcons.cloudOff,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              key: const Key('home_retry_button'),
              label: 'Reintentar',
              icon: LucideIcons.refreshCw,
              onPressed: onRetry,
            ),
            if (onBackToPersonal != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton.secondary(
                key: const Key('home_back_to_personal_button'),
                label: backLabel ?? 'Volver a mi perfil personal',
                onPressed: onBackToPersonal,
              ),
            ],
            if (onLogout != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton.ghost(
                key: const Key('home_logout_button'),
                label: 'Cerrar sesión',
                onPressed: onLogout,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
