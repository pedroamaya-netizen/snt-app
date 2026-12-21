import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/invoicing/data/withholding_pdf.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/withholding_voucher_view.dart';
import 'package:seniat/features/invoicing/presentation/withholding_notifier.dart';

/// Comprobante de retencion de IVA de un documento recibido (factura o
/// nota), para el agente de retencion.
///
/// Muestra el documento, el porcentaje (el que corresponde segun el core o,
/// en una factura, subirlo a 100) y firma con la hoja compartida
/// [SignSheet]: con la llave del telefono si la cuenta la tiene, si no con
/// la clave. Emitido, muestra el comprobante. Una nota cuya factura no tiene
/// comprobante y un documento sin IVA lo explican en vez de ofrecer firmar.
///
/// No navega: [onBack] vuelve y [onCertificate] lleva al certificado.
class WithholdingScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const WithholdingScreen({
    required this.documentId,
    super.key,
    this.onBack,
    this.onCertificate,
    this.pdfBuilder = defaultWithholdingPdfBuilder,
    this.now,
  });

  /// El dia de hoy para el aviso del plazo; los tests lo fijan.
  final DateTime? now;

  /// Id del documento recibido.
  final String documentId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Arma el PDF del comprobante; los tests lo reemplazan.
  final WithholdingPdfBuilder pdfBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(withholdingProvider(documentId));
    return switch (async) {
      AsyncData(:final value) => _WithholdingBody(
        key: ValueKey(documentId),
        data: value,
        documentId: documentId,
        onBack: onBack,
        onCertificate: onCertificate,
        pdfBuilder: pdfBuilder,
        now: now,
      ),
      AsyncError(:final error) => withholdingFrame(
        onBack: onBack,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar la retención',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('withholding_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(withholdingProvider(documentId)),
          ),
        ],
      ),
      _ => withholdingFrame(
        onBack: onBack,
        children: const [
          Center(
            key: Key('withholding_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }
}

/// El marco de las pantallas de retencion: un solo paso, sin contador.
Widget withholdingFrame({
  required List<Widget> children,
  VoidCallback? onBack,
  String title = 'Comprobante de retención',
  String? subtitle,
  String processName = 'Retención de IVA',
}) => ProcessScaffold(
  processName: processName,
  step: 1,
  totalSteps: 1,
  showsStepLabel: false,
  title: title,
  subtitle: subtitle,
  onBack: onBack,
  children: children,
);

class _WithholdingBody extends ConsumerStatefulWidget {
  const _WithholdingBody({
    required this.data,
    required this.documentId,
    required this.onBack,
    required this.onCertificate,
    required this.pdfBuilder,
    required this.now,
    super.key,
  });

  final DateTime? now;
  final WithholdingData data;
  final String documentId;
  final VoidCallback? onBack;
  final VoidCallback? onCertificate;
  final WithholdingPdfBuilder pdfBuilder;

  @override
  ConsumerState<_WithholdingBody> createState() => _WithholdingBodyState();
}

class _WithholdingBodyState extends ConsumerState<_WithholdingBody> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  /// `true` si el agente sube la retencion a 100 %.
  bool _full = false;

  FiscalDocument get _document => widget.data.document;
  bool get _note => _document.type != FiscalDocumentType.invoice;
  int? get _percentage => _full && !_note ? 100 : null;

  Future<void> _sign() async {
    final notifier = ref.read(withholdingProvider(widget.documentId).notifier);
    final percentage = _percentage;
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar el comprobante',
      rows: [
        (
          'Documento',
          '${documentKindName(_document.type)} Nº '
              '${_document.number}',
        ),
        ('Proveedor', nameForSentence(_document.issuer.name)),
        (
          'Porcentaje',
          withholdingPercentageLabel(percentage, note: _note),
        ),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.issue(percentage: percentage, key: key),
    );
  }

  /// El plazo de entrega del comprobante (18/12): 2 dias habiles despues de
  /// la quincena del documento; en alerta si hoy ya paso.
  Widget _deadlineBanner(FiscalDocument d) {
    final notice = withholdingDeadlineNotice(
      d.issuedAt,
      widget.now ?? DateTime.now(),
    );
    return notice.late
        ? InfoBanner.warning(
            key: const Key('withholding_deadline'),
            title: 'Fuera de plazo',
            message:
                '${notice.text} Puedes emitirlo igual, pero saldrá como '
                'emitido fuera de plazo.',
          )
        : InfoBanner.info(
            key: const Key('withholding_deadline'),
            message: notice.text,
          );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final d = _document;
    final subtitle = '${documentKindName(d.type)} Nº ${d.number}';
    final voucher = data.voucher;
    if (voucher != null) {
      return withholdingFrame(
        onBack: widget.onBack,
        subtitle: subtitle,
        children: [
          if (data.justIssued)
            InfoBanner.success(
              key: const Key('withholding_issued_banner'),
              title: 'Comprobante emitido',
              message:
                  'Lo firmamos con tu certificado. '
                  '${nameForSentence(d.issuer.name)} lo ve en el detalle de '
                  'su documento.',
            ),
          WithholdingVoucherView(
            voucher: voucher,
            pdfBuilder: widget.pdfBuilder,
          ),
        ],
      );
    }
    final blocked = withholdingBlockedMessage(data.status);
    return withholdingFrame(
      onBack: widget.onBack,
      subtitle: subtitle,
      children: [
        const Text('Documento recibido', style: AppTypography.sectionTitle),
        NoteFacts(
          key: const Key('withholding_document'),
          [
            ('Documento', '${documentKindName(d.type)} Nº ${d.number}'),
            ('Nº de control', d.controlNumber ?? '—'),
            ('Fecha', formatShortDate(d.issuedAt)),
            ('Proveedor', nameForSentence(d.issuer.name)),
            ('RIF', d.issuer.taxId.replaceAll('-', '')),
            ('IVA', formatCents(d.totals.totalVat)),
            ('Total', formatCents(d.totals.total)),
          ],
          strongLast: true,
        ),
        if (blocked != null)
          InfoBanner.info(
            key: Key('withholding_blocked_${data.status.name}'),
            title: data.status == WithholdingStatus.awaitingInvoice
                ? 'Primero la factura'
                : 'Sin retención',
            message: blocked,
          )
        else if (!data.certificateActive) ...[
          const InfoBanner.info(
            key: Key('withholding_no_certificate'),
            title: 'Necesitas tu certificado de facturación',
            message:
                'El comprobante se firma con el certificado, igual que una '
                'factura. Cuando lo tengas activo, vuelve aquí.',
          ),
          AppButton.primary(
            key: const Key('withholding_certificate'),
            label: 'Ver el certificado',
            icon: LucideIcons.shieldCheck,
            onPressed: widget.onCertificate,
          ),
        ] else ...[
          _deadlineBanner(d),
          const Text('Porcentaje', style: AppTypography.sectionTitle),
          Text(
            withholdingPercentageLabel(null, note: _note),
            key: const Key('withholding_percentage_default'),
            style: AppTypography.paragraph,
          ),
          if (_note)
            const Text(
              'Es un comprobante de ajuste: lleva el porcentaje y el número '
              'del comprobante de la factura.',
              style: AppTypography.cardDescription,
            )
          else
            AppCheckbox(
              key: const Key('withholding_full'),
              value: _full,
              onChanged: (value) => setState(() => _full = value),
              label: 'Retener el 100 % aunque corresponda el 75 %',
            ),
          AppButton.primary(
            key: const Key('withholding_sign'),
            label: 'Firmar y emitir',
            icon: LucideIcons.shieldCheck,
            onPressed: () => unawaited(_signing.run(_sign)),
          ),
        ],
      ],
    );
  }
}
