import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

/// Tapa la app con «Cerrando sesión» mientras se cierra la sesion.
///
/// Cerrar sesion tiene dos momentos que sin esto se ven mal:
/// 1. primero se avisa al servidor (`POST /api/auth/logout`), y mientras
///    tanto la pantalla no respondia;
/// 2. al borrarse la sesion, las pantallas abiertas se quedan sin identidad
///    y muestran su error («No pudimos cargar tu perfil») durante la
///    transicion al login.
///
/// Aparece en cuanto empieza el cierre ([SessionController.isClosing]) y se
/// queda un momento despues de terminado, el que tarda la transicion al
/// login, antes de desvanecerse. Bloquea los toques mientras se ve.
///
/// Va **una sola vez**, en el `builder` de `MaterialApp`, por encima del
/// `Navigator`, como `ProfileSwitchOverlay`.
class SessionClosingOverlay extends ConsumerStatefulWidget {
  /// Crea el overlay sobre [child].
  const SessionClosingOverlay({required this.child, super.key});

  /// La app.
  final Widget child;

  /// Lo que tarda en irse una vez cerrada la sesion: la primera mitad queda
  /// quieto (la transicion al login) y la segunda se desvanece.
  static const exit = Duration(milliseconds: 700);

  @override
  ConsumerState<SessionClosingOverlay> createState() =>
      _SessionClosingOverlayState();
}

class _SessionClosingOverlayState extends ConsumerState<SessionClosingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _visibility = AnimationController(
    vsync: this,
    duration: SessionClosingOverlay.exit,
  );
  late final SessionController _session;

  @override
  void initState() {
    super.initState();
    _session = ref.read(sessionControllerProvider)..addListener(_onSession);
    if (_session.isClosing) _visibility.value = 1;
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    _visibility.dispose();
    super.dispose();
  }

  void _onSession() {
    if (_session.isClosing) {
      _visibility.value = 1;
    } else if (_visibility.value > 0 && !_visibility.isAnimating) {
      _visibility.animateBack(
        0,
        // La primera mitad no cambia nada: es la espera.
        curve: const Interval(0.5, 1, curve: Curves.easeOut),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _visibility,
            builder: (context, _) {
              if (_visibility.value == 0) return const SizedBox.shrink();
              return Opacity(
                opacity: _visibility.value,
                child: const Material(
                  key: Key('session_closing_overlay'),
                  color: AppColors.neutral50,
                  child: SeniatLoadingView(
                    title: 'Cerrando sesión',
                    fullScreen: true,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
