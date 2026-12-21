import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';

/// Primera ruta de la app, debajo del splash "La puerta" (`SplashDoor`).
///
/// La animacion no vive aca: la pinta `SplashDoor` por encima del router, para
/// abrirse sobre el destino real. Esta ruta solo lo decide a tiempo: al cumplir
/// [displayDuration] informa al router mediante [onFinished]. Asi la pantalla
/// sigue siendo montable sin `go_router` y la sesion conserva una unica fuente
/// de verdad.
class SplashScreen extends StatefulWidget {
  /// Crea el splash.
  const SplashScreen({required this.onFinished, super.key});

  /// Lo que tarda en ir al destino: antes de que la ventana se abra, para que
  /// este en su sitio y sin transicion cuando se vea.
  static const displayDuration = Duration(milliseconds: 1400);

  /// Se ejecuta una vez al completar la presentacion.
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con el movimiento reducido no hay puerta: se va directo al destino.
    _timer ??= Timer(
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : SplashScreen.displayDuration,
      widget.onFinished,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(
    key: Key('splash_background'),
    color: AppColors.doorCoverEdge,
    child: SizedBox.expand(),
  );
}
