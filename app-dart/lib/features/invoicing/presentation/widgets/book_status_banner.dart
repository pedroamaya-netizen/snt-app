import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// El estado del mes sobre los libros: en curso, terminado y abierto,
/// cerrado, o cerrado pero con algo que entro despues.
class BookStatusBanner extends StatelessWidget {
  /// Crea el aviso.
  const BookStatusBanner({
    required this.detail,
    required this.onClose,
    super.key,
    this.closing = false,
  });

  /// El mes y lo que declara.
  final BookPeriod detail;

  /// «Cerrar el mes». Solo se dibuja si el mes termino y sigue abierto.
  final VoidCallback onClose;

  /// Hay un cierre en curso: el boton queda apagado.
  final bool closing;

  @override
  Widget build(BuildContext context) {
    final month = periodName(detail.period);
    final closedAt = detail.closedAt;
    final date = closedAt == null ? '' : formatShortDate(closedAt);

    if (detail.state == PeriodState.closed) {
      if (booksDifferFromDeclared(detail)) {
        final after = detail.entriesAfterClosing;
        final entered = after == 1
            ? 'Entró un asiento'
            : 'Entraron ${entriesLabel(after)}';
        final declared = detail.declared ?? detail.summary;
        return InfoBanner.error(
          key: const Key('books_banner_differs'),
          title: 'Ya no coincide con lo declarado',
          message:
              '$entered después del cierre del $date. '
              'Declaraste ${formatCents(declared.balanceToPay)} a pagar y '
              'ahora los libros dan ${formatCents(detail.summary.balanceToPay)}'
              '. Presenta una declaración sustitutiva.',
        );
      }
      return InfoBanner.success(
        key: const Key('books_banner_closed'),
        title: '$month está cerrado',
        message: 'Lo cerraste el $date. Coincide con lo declarado.',
      );
    }
    if (detail.ended) {
      return InfoBanner.warning(
        key: const Key('books_banner_ended'),
        title: '$month terminó y sigue abierto',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ciérralo cuando declares el IVA. Antes, revisa que estén las '
              'facturas de contingencia.',
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              key: const Key('books_close_button'),
              label: 'Cerrar el mes',
              icon: LucideIcons.lock,
              size: AppButtonSize.sm,
              expanded: false,
              onPressed: closing ? null : onClose,
            ),
          ],
        ),
      );
    }
    return const InfoBanner.info(
      key: Key('books_banner_current'),
      title: 'Mes en curso',
      message:
          'El libro se arma solo con cada factura, nota y retención. Al '
          'terminar el mes, lo revisas, declaras y cierras.',
    );
  }
}
