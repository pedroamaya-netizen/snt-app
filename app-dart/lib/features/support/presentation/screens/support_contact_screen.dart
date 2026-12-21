import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';

/// Ayuda y soporte: el `Soporte` del prototipo v3.
///
/// **Sin chat ni Reportar un problema** (2026-11-21): no hay servicio detras,
/// y el chat contestaba frases fijas y el reporte daba un numero de caso
/// inventado. Sus pantallas siguen en `support` para cuando lo haya.
///
/// **«Llamar al 0800-SENIAT-1» abre el marcador** (PER-27, desde el
/// 2026-11-23) con [onCall]; si el telefono no puede llamar, copia el numero
/// y lo avisa. **No hay fila de correo**: el diseno abre un `mailto:` sin
/// destinatario y el SENIAT no dio todavia la direccion oficial.
class SupportContactScreen extends StatelessWidget {
  /// Crea la pantalla.
  const SupportContactScreen({
    super.key,
    this.onBack,
    this.onOffices,
    this.onHelpCenter,
    this.onCall,
  });

  static const _phone = '0800-SENIAT-1';

  /// El mismo numero en cifras, para el marcador (`tel:08007364281`).
  static const _phoneDigits = '08007364281';

  /// Vuelve a la pantalla anterior.
  final VoidCallback? onBack;

  /// Abre Oficinas del SENIAT: donde estan y su horario.
  final VoidCallback? onOffices;

  /// Abre el Centro de ayuda.
  final VoidCallback? onHelpCenter;

  /// Abre el marcador con el numero. Devuelve `false` si no pudo.
  final Future<bool> Function(String number)? onCall;

  Future<void> _call(BuildContext context) async {
    final called = await onCall?.call(_phoneDigits) ?? false;
    if (called || !context.mounted) return;
    // Sin marcador (una tableta): al menos el numero queda a mano.
    unawaited(Clipboard.setData(const ClipboardData(text: _phone)));
    showAppToast(context, 'Número copiado', text: _phone);
  }

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Ayuda y soporte',
      subtitle: 'Elige cómo quieres comunicarte con el SENIAT.',
      onBack: onBack,
      children: [
        GroupedList(
          rows: [
            ListRow(
              icon: LucideIcons.phone,
              key: const Key('support_call'),
              title: 'Llamar al $_phone',
              description: 'De lunes a viernes, de 8:00 a. m. a 5:00 p. m.',
              bordered: false,
              onTap: () => unawaited(_call(context)),
            ),
            ListRow(
              icon: LucideIcons.mapPin,
              title: 'Oficinas del SENIAT',
              description: 'Dónde están y su horario',
              bordered: false,
              onTap: onOffices,
            ),
          ],
        ),
        TabSection(
          title: 'Otras opciones',
          child: GroupedList(
            rows: [
              ListRow(
                title: 'Centro de ayuda',
                bordered: false,
                onTap: onHelpCenter,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
