import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Aviso visible de que se esta consultando un dato (la cedula o el RIF del
/// cliente) mientras el servicio responde.
///
/// Con internet lento el autocompletado tarda y un boton con un spinner
/// chico no alcanza: la persona no sabe si la app sigue trabajando. Este
/// bloque va debajo del campo, con el mismo aspecto de los avisos
/// ([InfoBanner]) y una pieza con el spinner; si pasa [slowAfter] sin
/// respuesta suma una segunda linea que lo dice y pide revisar la conexion.
///
/// Es una region viva: el lector de pantalla anuncia la consulta y, mas
/// tarde, la demora.
class LookupProgress extends StatefulWidget {
  /// Crea el aviso para [subject] (por ejemplo, `V123456789`).
  const LookupProgress({
    required this.subject,
    super.key,
    this.slowAfter = const Duration(seconds: 6),
  });

  /// Lo que se esta consultando, ya formateado.
  final String subject;

  /// Cuanto se espera antes de avisar que esta tardando.
  final Duration slowAfter;

  /// Segunda linea, cuando la consulta tarda.
  static const slowMessage =
      'Está tardando más de lo normal. Revisa tu conexión: seguimos '
      'buscando.';

  @override
  State<LookupProgress> createState() => _LookupProgressState();
}

class _LookupProgressState extends State<LookupProgress> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = 'Consultando los datos de ${widget.subject}…';
    return Semantics(
      liveRegion: true,
      label: _slow ? '$title ${LookupProgress.slowMessage}' : title,
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.brand50, AppColors.surfaceWhite],
            stops: [0, 0.7],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.infoBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: InfoBanner.pieceSize,
              height: InfoBanner.pieceSize,
              decoration: BoxDecoration(
                color: AppColors.brand900,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              alignment: Alignment.center,
              child: const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.surfaceWhite,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.alertTitle),
                    if (_slow) ...[
                      const SizedBox(height: 2),
                      const Text(
                        LookupProgress.slowMessage,
                        key: Key('lookup_progress_slow'),
                        style: AppTypography.alertBody,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
