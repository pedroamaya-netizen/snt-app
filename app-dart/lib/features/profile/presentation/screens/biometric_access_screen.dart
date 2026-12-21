import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/phone_link_service.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';
import 'package:seniat/core/widgets/current_password_lock_banner.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// Perfil › Seguridad › «Autenticación biométrica» (Vercel `#perfil-biometria`,
/// 30/11).
///
/// La biometria es opcional: se activa o se desactiva cuando quiera (Daniel:
/// «¿y si mañana quiero activar la biometría?»). Activarla pide la contraseña
/// (el backend la exige para registrar el equipo) y la huella o el rostro.
/// Desactivarla se confirma con la huella o el rostro del sistema y no con la
/// contraseña, como dibuja el diseno: el backend no la valida al revocar y
/// pedirla sin comprobarla seria un control falso. El telefono sigue
/// vinculado y desde el proximo ingreso todo pide la contraseña.
///
/// Con el freno de la clave actual (`CurrentPasswordLockout`, 3 claves
/// erradas bloquean 10 minutos o mas) «Activar» se deshabilita y un aviso
/// cuenta lo que falta.
class BiometricAccessScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const BiometricAccessScreen({super.key, this.onBack});

  /// Vuelve a Perfil o Seguridad.
  final VoidCallback? onBack;

  @override
  ConsumerState<BiometricAccessScreen> createState() =>
      _BiometricAccessScreenState();
}

class _BiometricAccessScreenState extends ConsumerState<BiometricAccessScreen> {
  static List<String> _guarantees(BiometricKind kind) => [
    'Tu ${kind.label} se queda en tu teléfono',
    'El SENIAT no ${kind.pronoun} recibe ni ${kind.pronoun} guarda',
    'Tu contraseña sigue funcionando',
    'Puedes desactivar${kind.pronoun} cuando quieras',
  ];

  bool _busy = false;
  String? _error;

  Future<void> _activate() async {
    if (_busy) return;
    final notifier = ref.read(biometricAccessProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    final blocker = await notifier.activationBlocker();
    if (!mounted) return;
    if (blocker != null) {
      setState(() => _busy = false);
      showAppToast(context, blocker, tone: AppToastTone.error);
      return;
    }

    final username = ref.read(sessionUsernameProvider);
    if (username == null) {
      setState(() => _busy = false);
      return;
    }
    // _busy ya esta puesto: el chequeo es una espera y un segundo toque no
    // debe abrir otra hoja.
    final bool allowed;
    try {
      allowed = await ref
          .read(environmentCheckProvider.notifier)
          .checkBeforeSensitive();
    } on Object {
      // Un fallo del aviso no debe dejar el boton apagado.
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
    if (!mounted) return;
    if (!allowed) {
      // La hoja del chequeo ya explico el motivo.
      setState(() => _busy = false);
      return;
    }

    final profile = ref.read(activeProfileProvider);
    final service = ref.read(phoneLinkServiceProvider);
    final outcome = await showBiometricPasswordSheet(
      context,
      enroll: (password) => service.activate(
        username: username,
        password: password,
        profile: profile,
      ),
    );
    if (!mounted) return;

    switch (outcome) {
      case BiometricEnrolled():
        ref
          ..invalidate(biometricAccessProvider)
          ..invalidate(biometricInviteProvider);
        setState(() {
          _busy = false;
          _error = null;
        });
        showAppToast(
          context,
          'Listo: entras con tu '
          '${biometricKindFor(Theme.of(context).platform).label}',
        );
        widget.onBack?.call();
      case BiometricEnrollCancelled():
        setState(() => _busy = false);
      case BiometricEnrollUnavailable():
        setState(() {
          _busy = false;
          _error = BiometricAccessNotifier.unavailableMessage;
        });
      case BiometricEnrollRejected(:final failure):
        setState(() {
          _busy = false;
          // El freno de la clave lo explica su aviso, con la cuenta regresiva.
          _error = CurrentPasswordLockCodes.isLock(failure)
              ? null
              : failure.message;
        });
    }
  }

  Future<void> _deactivate(BiometricKind kind) async {
    if (_busy) return;
    final username = ref.read(sessionUsernameProvider);
    if (ref.read(sessionLinksProvider).origin != null || username == null) {
      showAppToast(
        context,
        username == null
            ? BiometricAccessNotifier.noSessionMessage
            : BiometricAccessNotifier.companyMessage,
        tone: AppToastTone.error,
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await ref
        .read(phoneLinkServiceProvider)
        .deactivateBiometrics(
          username: username,
          reason: 'Confirma para desactivar el acceso con tu ${kind.label}',
        );
    if (!mounted) return;
    switch (outcome) {
      case BiometricDeactivated():
        ref
          ..invalidate(biometricAccessProvider)
          ..invalidate(biometricInviteProvider);
        setState(() => _busy = false);
        showAppToast(
          context,
          'Acceso con tu ${kind.label} desactivado',
          text: 'Desde ahora entras con tu contraseña.',
        );
        widget.onBack?.call();
      case BiometricDeactivateCancelled():
        setState(() => _busy = false);
      // Un bloqueo por intentos se explica: sin aviso, el boton parece
      // muerto porque el sistema rechaza al instante cada toque (QA,
      // 2026-12-07). El boton sigue habilitado para cuando el bloqueo pase.
      case BiometricDeactivateDenied(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case BiometricDeactivateFailed(:final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = biometricKindFor(Theme.of(context).platform);
    final icon = kind == BiometricKind.face
        ? LucideIcons.scanFace
        : LucideIcons.fingerprint;
    final asyncStatus = ref.watch(biometricAccessProvider);
    // Mientras se lee el freno guardado no se sabe si se puede activar.
    final loadingStatus =
        asyncStatus.isLoading ||
        ref.watch(currentPasswordLockoutProvider).isLoading;
    final lockedUntil = ref.watch(
      currentPasswordLockProvider(ref.watch(sessionUsernameProvider)),
    );
    final status = switch (asyncStatus) {
      AsyncData(:final value) => value,
      _ => const BiometricDeviceStatus(active: false),
    };

    if (status.active) {
      return InternalScaffold(
        title: 'Autenticación biométrica',
        onBack: widget.onBack,
        children: [
          GroupedList(
            key: const Key('biometric_active_card'),
            rows: [
              ListRow(
                icon: icon,
                tone: IconTone.success,
                title: 'Entras con tu ${kind.label}',
                description:
                    'Tu ${kind.label} se queda en tu teléfono: el SENIAT no '
                    '${kind.pronoun} recibe ni ${kind.pronoun} guarda.',
              ),
            ],
          ),
          if (_error case final message?)
            InfoBanner.error(
              key: const Key('biometric_error'),
              message: message,
            ),
          AppButton.secondary(
            key: const Key('biometric_deactivate_button'),
            label: 'Desactivar el acceso con ${kind.label}',
            isLoading: _busy,
            onPressed: _busy ? null : () => unawaited(_deactivate(kind)),
          ),
          Text(
            'Puedes volver a activar tu ${kind.label} aquí cuando quieras.',
            style: AppTypography.cardDescription,
          ),
        ],
      );
    }

    return InternalScaffold(
      title: 'Autenticación biométrica',
      onBack: widget.onBack,
      children: [
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.brand50,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                icon,
                size: 46,
                strokeWidth: 1.6,
                color: AppColors.brand900,
              ),
            ),
          ),
        ),
        TaskTitle(
          centered: true,
          title: 'Entra con tu ${kind.label}',
          subtitle: 'Sin escribir tu clave.',
        ),
        if (status.otherDevice != null)
          InfoBanner.warning(
            key: const Key('biometric_other_device'),
            message:
                'Tu cuenta tiene la biometría activa en '
                '${status.otherDevice!.deviceName ?? 'otro teléfono'}. Si la '
                'activas aquí, se desactiva allá.',
          ),
        GroupedList(
          rows: [
            for (final item in _guarantees(kind))
              ListRow(
                icon: LucideIcons.shieldCheck,
                tone: IconTone.success,
                title: item,
              ),
          ],
        ),
        if (lockedUntil != null)
          CurrentPasswordLockBanner(until: lockedUntil)
        else if (_error case final message?)
          InfoBanner.error(
            key: const Key('biometric_error'),
            message: message,
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            AppButton.primary(
              key: const Key('biometric_activate_button'),
              label: 'Activar mi ${kind.label}',
              icon: icon,
              onPressed: _busy || loadingStatus || lockedUntil != null
                  ? null
                  : () => unawaited(_activate()),
            ),
            AppButton.ghost(
              key: const Key('biometric_not_now_button'),
              label: 'Ahora no',
              expanded: true,
              onPressed: _busy ? null : widget.onBack,
            ),
          ],
        ),
      ],
    );
  }
}
