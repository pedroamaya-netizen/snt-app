import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Aviso de error de un bloqueo temporal, con la cuenta regresiva.
///
/// Lo usan el bloqueo de `signin` (`SignInLockBanner`) y el de la clave
/// actual (`CurrentPasswordLockBanner`). Recalcula lo que falta cada segundo
/// contra [until] con [now], asi que no se atrasa si la app estuvo
/// suspendida. Al llegar a cero llama una vez a [onExpired]: el timer del
/// bloqueo pudo atrasarse con el telefono dormido, y sin eso la pantalla se
/// quedaria en 0:00 con el envio deshabilitado.
class LockCountdownBanner extends StatefulWidget {
  /// Crea el aviso.
  const LockCountdownBanner({
    required this.title,
    required this.message,
    required this.until,
    required this.now,
    required this.onExpired,
    super.key,
  });

  /// Titulo del aviso.
  final String title;

  /// Texto bajo el titulo, con lo que falta: `4:32` en pantalla y
  /// `5 minutos` para el lector de pantalla.
  final String Function(String left) message;

  /// Cuando termina el bloqueo.
  final DateTime until;

  /// La hora actual.
  final DateTime Function() now;

  /// Se llama al llegar a cero.
  final VoidCallback onExpired;

  /// `4:32`, `0:07`, `60:00`: minutos sin cero a la izquierda, segundos con
  /// dos cifras. Los segundos se redondean hacia arriba, para no mostrar
  /// `0:00` con el bloqueo todavia vigente.
  static String format(Duration left) {
    final seconds = (left.inMilliseconds / 1000).ceil();
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  /// Lo que oye el lector de pantalla: minutos redondeados hacia arriba.
  /// El aviso es una region viva, y con los segundos se anunciaria cada
  /// segundo.
  static String spoken(Duration left) {
    final minutes = math.max(1, (left.inSeconds / 60).ceil());
    return minutes == 1 ? '1 minuto' : '$minutes minutos';
  }

  @override
  State<LockCountdownBanner> createState() => _LockCountdownBannerState();
}

class _LockCountdownBannerState extends State<LockCountdownBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_left == Duration.zero) {
        _ticker?.cancel();
        widget.onExpired();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Duration get _left {
    final left = widget.until.difference(widget.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    return Semantics(
      container: true,
      liveRegion: true,
      label:
          '${widget.title}. '
          '${widget.message(LockCountdownBanner.spoken(left))}',
      excludeSemantics: true,
      child: InfoBanner.error(
        title: widget.title,
        message: widget.message(LockCountdownBanner.format(left)),
      ),
    );
  }
}
