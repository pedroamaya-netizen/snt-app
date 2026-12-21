import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/widgets/app_logo.dart';

/// Tapa la app cuando deja de estar en primer plano (M8 de
/// docs/security-pendientes.md).
///
/// La miniatura del selector de apps de iOS y de recientes de Android se saca
/// con lo que haya en pantalla al salir: sin esto, ahi quedarian a la vista el
/// RIF, saldos o una factura. Se tapa ya en `inactive` y no en `paused`,
/// porque el sistema saca la foto entre los dos. Como efecto, tambien se tapa
/// detras del dialogo de Face ID o de la huella, igual que en las apps de los
/// bancos.
///
/// La cubierta esta montada siempre y solo se oculta: asi el logo ya esta
/// decodificado cuando hace falta, y el primer cuadro tapado no sale sin el.
///
/// Las capturas de pantalla en Android las bloquea `FLAG_SECURE`, que
/// `SeniatApplication` pone en todas las actividades, en staging
/// y prod. En iOS no hay forma de bloquearlas.
class PrivacyCover extends StatefulWidget {
  /// Envuelve [child], normalmente toda la app.
  const PrivacyCover({required this.child, super.key});

  /// Lo que se tapa.
  final Widget child;

  /// Key de la cubierta, para los tests.
  @visibleForTesting
  static const Key coverKey = ValueKey('privacy-cover');

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover> {
  late final AppLifecycleListener _listener;
  late bool _covered;

  @override
  void initState() {
    super.initState();
    _covered = _shouldCover(WidgetsBinding.instance.lifecycleState);
    _listener = AppLifecycleListener(
      onStateChange: (state) {
        final covered = _shouldCover(state);
        if (covered != _covered) setState(() => _covered = covered);
      },
    );
  }

  /// Sin estado todavia (el primer cuadro) no se tapa: la app esta arrancando
  /// en primer plano.
  static bool _shouldCover(AppLifecycleState? state) =>
      state != null && state != AppLifecycleState.resumed;

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(excluding: _covered, child: widget.child),
      Offstage(
        offstage: !_covered,
        child: const _Cover(key: PrivacyCover.coverKey),
      ),
    ],
  );
}

/// El fondo del splash con el logo: lo mismo que se ve al abrir la app.
class _Cover extends StatelessWidget {
  const _Cover({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        colors: AppColors.doorCoverColors,
        stops: AppColors.doorCoverStops,
        radius: 1.2,
      ),
    ),
    child: Center(child: AppLogo()),
  );
}
