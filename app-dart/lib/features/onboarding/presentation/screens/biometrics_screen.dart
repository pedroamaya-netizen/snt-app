import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Paso 9: activar el acceso biometrico.
///
/// La disponibilidad se consulta al entrar: si el dispositivo no tiene sensor,
/// ofrecer un boton que va a fallar es peor que no ofrecerlo.
class BiometricsScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const BiometricsScreen({
    required this.activate,
    required this.onFinished,
    super.key,
  });

  /// Cuanto se ve "Biometría activada" antes de terminar (`pasos.tsx`).
  static const activatedFor = Duration(milliseconds: 1600);

  /// Texto cuando el registro del equipo fallo: el alta termina igual.
  static const rejectedMessage =
      'No pudimos activar la biometría. Puedes activarla después desde '
      'Perfil.';

  /// Crea la llave y registra el equipo (la clave la pone el router).
  final Future<BiometricEnrollOutcome> Function() activate;

  /// Se llama al terminar el paso, con o sin biometria activada.
  final ValueChanged<bool> onFinished;

  @override
  ConsumerState<BiometricsScreen> createState() => _BiometricsScreenState();
}

class _BiometricsScreenState extends ConsumerState<BiometricsScreen> {
  BiometricAvailability? _availability;
  bool _isAuthenticating = false;
  bool _isActivated = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_checkAvailability());
  }

  Timer? _finish;

  @override
  void dispose() {
    _finish?.cancel();
    super.dispose();
  }

  Future<void> _checkAvailability() async {
    final result = await ref.read(biometricServiceProvider).availability();
    if (!mounted) return;
    // El diseno la muestra solo si el telefono tiene huella o rostro.
    if (result == BiometricAvailability.unsupported) {
      widget.onFinished(false);
      return;
    }
    setState(() => _availability = result);
  }

  Future<void> _activate() async {
    setState(() {
      _isAuthenticating = true;
      _error = null;
    });

    final outcome = await widget.activate();

    if (!mounted) return;

    switch (outcome) {
      case BiometricEnrolled():
        setState(() {
          _isAuthenticating = false;
          _isActivated = true;
        });
        unawaited(HapticFeedback.mediumImpact());
        _finish = Timer(BiometricsScreen.activatedFor, () {
          if (mounted) widget.onFinished(true);
        });
      case BiometricEnrollCancelled():
        // Si el chequeo del entorno la freno, su hoja ya explico el motivo:
        // aqui no se suma un error. Es el mismo criterio del login.
        final stoppedByEnvironment = !ref
            .read(environmentCheckProvider)
            .allowsAutoPrompt;
        setState(() {
          _isAuthenticating = false;
          _error = stoppedByEnvironment
              ? null
              : 'No pudimos confirmar tu biometría. Puedes intentarlo de '
                    'nuevo o continuar sin activarla.';
        });
      case BiometricEnrollRejected():
        setState(() {
          _isAuthenticating = false;
          _error = BiometricsScreen.rejectedMessage;
        });
      case BiometricEnrollUnavailable():
        widget.onFinished(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final availability = _availability;
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: _isActivated
                ? const Column(
                    children: [
                      VerifiedSeal(size: 120),
                      SizedBox(height: AppSpacing.lg),
                      VerifiedText(
                        title: 'Biometría activada',
                        message:
                            'Desde ahora puedes ingresar sin escribir tu '
                            'clave.',
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BiometricPulse()),
                      const SizedBox(height: AppSpacing.lg),
                      const TaskTitle(
                        centered: true,
                        title: 'Ingresa con tu huella o tu rostro',
                      ),
                      if (availability ==
                          BiometricAvailability.notEnrolled) ...[
                        const SizedBox(height: AppSpacing.md),
                        const InfoBanner.warning(
                          message:
                              'Tu teléfono tiene sensor, pero todavía no '
                              'registra una huella ni un rostro. Puedes '
                              'hacerlo desde los Ajustes del sistema.',
                        ),
                      ],
                      if (_error case final error?) ...[
                        const SizedBox(height: AppSpacing.md),
                        InfoBanner.error(message: error),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      if (availability == BiometricAvailability.available)
                        AppButton.primary(
                          key: const Key('biometrics_activate'),
                          label: 'Activar',
                          isLoading: _isAuthenticating,
                          onPressed: _activate,
                        ),
                      const SizedBox(height: AppSpacing.xs),
                      AppButton.ghost(
                        key: const Key('biometrics_skip'),
                        label: 'Ahora no',
                        expanded: true,
                        onPressed: _isAuthenticating || availability == null
                            ? null
                            : () => widget.onFinished(false),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Icono con vida de `PasoBiometria`: el circulo respira, dos anillos se
/// expanden y la huella queda en el centro. Quieto con "reducir movimiento".
class BiometricPulse extends StatefulWidget {
  /// Crea el icono.
  const BiometricPulse({super.key});

  @override
  State<BiometricPulse> createState() => _BiometricPulseState();
}

class _BiometricPulseState extends State<BiometricPulse>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _size = 120.0;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: _size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            Widget ring(double phase) {
              final v = (t + phase) % 1;
              return Transform.scale(
                scale: 1 + 0.35 * v,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brand500.withValues(
                      alpha: 0.15 * (1 - v),
                    ),
                  ),
                ),
              );
            }

            final breath = 1 + 0.04 * math.sin(t * 2 * math.pi);
            return Stack(
              fit: StackFit.expand,
              children: [
                ring(0),
                ring(0.5),
                Transform.scale(
                  scale: breath,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brand50,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AppIcon(
                        LucideIcons.fingerprint,
                        size: 56,
                        color: AppColors.brand900,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
