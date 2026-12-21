import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/account_statement/presentation/widgets/pay_online_sheet.dart';

/// Lo que muestra el detalle de una fila del Estado de cuenta: el `detalle`
/// generico del diseño (`irDetalle` de `acciones.tsx`).
///
/// Escrito a mano y no con freezed: tiene una `List` (seccion 7 de
/// CLAUDE.md).
@immutable
final class AccountEntryDetail {
  /// Crea el detalle.
  const AccountEntryDetail({
    required this.title,
    required this.rows,
    this.subtitle,
    this.tag,
    this.tagTone = StatusTone.info,
    this.note,
    this.payment,
  });

  /// La descripcion de la fila.
  final String title;

  /// «Declaración, 15/10/2026» o «Vence el 31/10/2026».
  final String? subtitle;

  /// «Vencido», «Por pagar», «Por conciliar».
  final String? tag;

  /// Tono de [tag].
  final StatusTone tagTone;

  /// Etiqueta y valor de cada dato, en orden.
  final List<(String, String)> rows;

  /// Aviso al pie.
  final String? note;

  /// El compromiso que se ofrece pagar por internet, o `null` si no se
  /// ofrece (no es un compromiso, no trae id o quien mira no paga).
  final CommitmentPayment? payment;
}

/// Detalle de una transaccion, un compromiso o un pago sin conciliar.
///
/// **Sin Descargar ni Compartir** (DECISIONES 7): el documento es la planilla
/// del portal, y el backend todavia no la entrega en PDF (EDC-24). La app no
/// arma uno propio. **Pagar por internet** al pie de un compromiso
/// ([AccountEntryDetail.payment]) desde el 2026-12-07 (T6): Ezequiel lo
/// decidio con la pagina del banco, aunque backend no da un enlace con la
/// planilla (EDC-26).
class AccountEntryDetailScreen extends StatelessWidget {
  /// Crea la pantalla.
  const AccountEntryDetailScreen({
    required this.detail,
    super.key,
    this.onBack,
  });

  /// Lo que se muestra.
  final AccountEntryDetail detail;

  /// Vuelve al Estado de cuenta.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final tag = detail.tag;
    final note = detail.note;
    return InternalScaffold(
      title: detail.title,
      subtitle: detail.subtitle,
      onBack: onBack,
      children: [
        if (tag != null)
          Align(
            alignment: Alignment.centerLeft,
            child: StatusTag(label: tag, tone: detail.tagTone),
          ),
        DataList(rows: detail.rows),
        if (note != null) InfoBanner.info(message: note),
        if (detail.payment case final payment?)
          PayOnlineButton(payment: payment),
      ],
    );
  }
}
