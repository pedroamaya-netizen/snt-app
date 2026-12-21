import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';
import 'package:seniat/core/widgets/current_password_lock_banner.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Vinculacion del telefono tras iniciar sesion con usuario y clave en un
/// telefono sin vincular (Vercel `#vincular-telefono`).
///
/// Desde el 30/11 la biometria es opcional (Daniel: «puede que no quiera
/// exponer su huella»): **Activar mi huella** o **Ahora no, entro con mi
/// clave**. Con «Ahora no» el telefono queda vinculado igual (el ingreso
/// vinculado sigue) pero todo pide la contraseña. Si cancela el aviso del
/// sistema, se queda aqui. «Ahora no» tambien es la salida si la biometria
/// del telefono falla (en Android de QA la llave no se creaba y la persona
/// quedaba atrapada, 30/11). Si el telefono no tiene biometria disponible,
/// [onFinished] la saca hacia el Inicio para no bloquear el acceso.
///
/// Con el freno de la clave actual (`CurrentPasswordLockout`) «Activar» se
/// deshabilita y un aviso cuenta lo que falta; «Ahora no» sigue disponible.
class LinkPhoneScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const LinkPhoneScreen({
    required this.onFinished,
    required this.invoicingEnabled,
    super.key,
    this.otherDevice = false,
  });

  /// Si el ingreso vinculado ofrece «Facturar» (`AppConfig.invoicingEnabled`):
  /// cambia la frase de lo que se abre sin escribir la clave.
  final bool invoicingEnabled;

  /// Cuanto tiempo se muestra «Teléfono vinculado» antes de entrar al Inicio.
  static const linkedFor = Duration(milliseconds: 1400);

  /// `true` si la cuenta ya tiene la biometria activa en otro telefono.
  final bool otherDevice;

  /// Se llama al terminar la vinculacion, al tocar «Ahora no» o si
  /// el telefono no tiene biometria disponible. El router decide el destino.
  final VoidCallback onFinished;

  @override
  ConsumerState<LinkPhoneScreen> createState() => _LinkPhoneScreenState();
}

class _LinkPhoneScreenState extends ConsumerState<LinkPhoneScreen> {
  bool _busy = false;

  /// Guardando «Ahora no»: los botones se apagan, sin cargador en «Activar».
  bool _skipping = false;
  bool _linked = false;
  String? _error;
  Timer? _finish;

  @override
  void dispose() {
    _finish?.cancel();
    super.dispose();
  }

  Future<void> _skip() async {
    if (_busy || _skipping) return;
    final username = ref.read(sessionUsernameProvider);
    ref.read(pendingBiometricPasswordProvider).clear();
    if (username != null && username.isNotEmpty) {
      setState(() => _skipping = true);
      await ref.read(phoneLinkServiceProvider).linkWithPassword(username);
      if (!mounted) return;
    }
    widget.onFinished();
  }

  Future<void> _activate() async {
    if (_busy) return;
    final username = ref.read(sessionUsernameProvider);
    if (username == null || username.isEmpty) {
      widget.onFinished();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    // Despues de marcar _busy: el chequeo es una espera y un segundo toque
    // no debe iniciar otra activacion.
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
      // La hoja del chequeo ya explico el motivo; la clave sigue retenida.
      setState(() => _busy = false);
      return;
    }

    final profile = ref.read(activeProfileProvider);
    final service = ref.read(phoneLinkServiceProvider);
    final held = ref.read(pendingBiometricPasswordProvider);
    final password = held.take();

    final BiometricEnrollOutcome outcome;
    if (password != null) {
      outcome = await service.activate(
        username: username,
        password: password,
        profile: profile,
      );
      if (outcome is BiometricEnrollCancelled) {
        // Conserva la clave si solo cancelo el dialogo biometrico, para no
        // pedirla en el reintento.
        held.hold(password);
      }
    } else {
      if (!mounted) return;
      outcome = await showBiometricPasswordSheet(
        context,
        enroll: (entered) => service.activate(
          username: username,
          password: entered,
          profile: profile,
        ),
      );
    }

    if (!mounted) return;
    switch (outcome) {
      case BiometricEnrolled():
        held.clear();
        setState(() {
          _busy = false;
          _linked = true;
          _error = null;
        });
        unawaited(HapticFeedback.mediumImpact());
        _finish = Timer(LinkPhoneScreen.linkedFor, () {
          if (mounted) widget.onFinished();
        });
      case BiometricEnrollCancelled():
        setState(() => _busy = false);
      case BiometricEnrollUnavailable():
        held.clear();
        setState(() => _busy = false);
        widget.onFinished();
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

  @override
  Widget build(BuildContext context) {
    final kind = biometricKindFor(Theme.of(context).platform);
    final icon = kind == BiometricKind.face
        ? LucideIcons.scanFace
        : LucideIcons.fingerprint;
    final lockedUntil = ref.watch(
      currentPasswordLockProvider(ref.watch(sessionUsernameProvider)),
    );

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: _linked
                  ? Column(
                      children: [
                        const VerifiedSeal(size: 120),
                        const SizedBox(height: AppSpacing.lg),
                        VerifiedText(
                          title: 'Teléfono vinculado',
                          message:
                              'Desde ahora entras con tu ${kind.label}, sin '
                              'escribir tu clave.',
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: ExcludeSemantics(
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: const BoxDecoration(
                                color: AppColors.brand50,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: AppIcon(
                                icon,
                                size: 56,
                                color: AppColors.brand900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TaskTitle(
                          centered: true,
                          title: '¿Quieres entrar con tu ${kind.label}?',
                          subtitle: widget.invoicingEnabled
                              ? 'Entras sin escribir tu clave y abres '
                                    'Facturación y Mi RIF desde el ingreso, '
                                    'también sin señal.'
                              : 'Entras sin escribir tu clave y abres Mi RIF '
                                    'desde el ingreso, también sin señal.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        InfoBanner.info(
                          key: const Key('link_phone_stays_here'),
                          icon: LucideIcons.lock,
                          message:
                              'Tu ${kind.label} se queda en tu teléfono: el '
                              'SENIAT no ${kind.pronoun} recibe ni '
                              '${kind.pronoun} guarda.',
                        ),
                        if (widget.otherDevice) ...[
                          const SizedBox(height: AppSpacing.md),
                          const InfoBanner.warning(
                            key: Key('link_phone_other_device'),
                            message:
                                'Tu cuenta tiene la biometría activa en otro '
                                'teléfono. Si la activas aquí, se desactiva '
                                'allá.',
                          ),
                        ],
                        if (lockedUntil != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          CurrentPasswordLockBanner(until: lockedUntil),
                        ] else if (_error case final message?) ...[
                          const SizedBox(height: AppSpacing.md),
                          InfoBanner.error(
                            key: const Key('link_phone_error'),
                            message: message,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppButton.primary(
                          key: const Key('link_phone_activate'),
                          label: 'Activar mi ${kind.label}',
                          icon: icon,
                          isLoading: _busy,
                          onPressed: _busy || _skipping || lockedUntil != null
                              ? null
                              : () => unawaited(_activate()),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AppButton.ghost(
                          key: const Key('link_phone_skip'),
                          label: 'Ahora no, entro con mi clave',
                          expanded: true,
                          onPressed: _busy || _skipping
                              ? null
                              : () => unawaited(_skip()),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
