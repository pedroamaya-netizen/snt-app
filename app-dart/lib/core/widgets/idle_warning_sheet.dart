import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Abre «¿Sigues ahí?» sobre [context] y termina cuando la hoja se cierra.
///
/// La hoja no se cierra tocando afuera, arrastrando ni con el atras del
/// sistema: o la persona elige, o la cierra [stillWarning]. Se cierra sola en
/// cuanto [stillWarning] devuelve `false`, que se consulta cada vez que
/// [changes] avisa y cada segundo. Asi la cierra cualquier actividad que
/// renueve la sesion, no solo «Seguir conectado», y tambien el cierre de la
/// sesion al vencer.
Future<void> showIdleWarningSheet(
  BuildContext context, {
  required Duration Function() remaining,
  required bool Function() stillWarning,
  required Listenable changes,
  required Future<bool> Function() onStay,
  required VoidCallback onLeave,
}) => showAppBottomSheet<void>(
  context,
  enableDrag: false,
  isDismissible: false,
  child: IdleWarningSheet(
    remaining: remaining,
    stillWarning: stillWarning,
    changes: changes,
    onStay: onStay,
    onLeave: onLeave,
  ),
);

/// Cuerpo de [showIdleWarningSheet]. Publico para los tests.
class IdleWarningSheet extends StatefulWidget {
  /// Crea el cuerpo.
  const IdleWarningSheet({
    required this.remaining,
    required this.stillWarning,
    required this.changes,
    required this.onStay,
    required this.onLeave,
    super.key,
  });

  /// Titulo.
  static const title = '¿Sigues ahí?';

  /// No se pudo renovar la sesion: sin red, o el servidor no respondio.
  static const stayFailedMessage =
      'No pudimos mantener tu sesión. Revisa tu conexión e intenta de nuevo.';

  /// Boton «Seguir conectado».
  static const stayKey = Key('idle_warning_stay');

  /// Boton «Cerrar sesión».
  static const leaveKey = Key('idle_warning_leave');

  /// Cuenta regresiva.
  static const countdownKey = Key('idle_warning_countdown');

  /// Cuanto falta para que la sesion venza.
  final Duration Function() remaining;

  /// `false` cuando la hoja ya no tiene razon de estar.
  final bool Function() stillWarning;

  /// Avisa cuando puede haber cambiado [stillWarning].
  final Listenable changes;

  /// Renueva la sesion. `true` si se pudo.
  final Future<bool> Function() onStay;

  /// Cierra la sesion por eleccion de la persona.
  final VoidCallback onLeave;

  @override
  State<IdleWarningSheet> createState() => _IdleWarningSheetState();
}

class _IdleWarningSheetState extends State<IdleWarningSheet> {
  Timer? _ticker;
  bool _staying = false;
  bool _closed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.changes.addListener(_check);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _check());
  }

  @override
  void dispose() {
    widget.changes.removeListener(_check);
    _ticker?.cancel();
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    if (!widget.stillWarning()) return _close();
    setState(() {});
  }

  /// Saca la hoja aunque haya algo encima: `removeRoute` y no `pop`, que
  /// ademas respetaria el `PopScope`.
  void _close() {
    if (_closed) return;
    _closed = true;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  Future<void> _stay() async {
    setState(() {
      _staying = true;
      _error = null;
    });
    final ok = await widget.onStay();
    if (!mounted) return;
    if (ok) return _close();
    setState(() {
      _staying = false;
      _error = IdleWarningSheet.stayFailedMessage;
    });
  }

  static String _clock(Duration left) {
    final seconds = left.isNegative ? 0 : left.inSeconds;
    final minutes = seconds ~/ 60;
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          const Text(IdleWarningSheet.title, style: AppTypography.sheetTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Por seguridad, tu sesión se cerrará en '
            '${_clock(widget.remaining())} si no hay actividad.',
            key: IdleWarningSheet.countdownKey,
            style: AppTypography.cardDescription,
          ),
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.md),
            InfoBanner.error(message: error),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            key: IdleWarningSheet.stayKey,
            label: 'Seguir conectado',
            isLoading: _staying,
            onPressed: _staying ? null : _stay,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: IdleWarningSheet.leaveKey,
            label: 'Cerrar sesión',
            onPressed: _staying ? null : widget.onLeave,
          ),
        ],
      ),
    );
  }
}
