import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/data/withholding_pdf.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

/// El comprobante de retencion: su PDF en pantalla ([InvoicePdfView], el
/// mismo que se descarga) y las descargas (PDF armado en el telefono y XML
/// firmado del core) por la hoja de compartir. Lo usan el agente (al emitir
/// o al revisarlo) y el proveedor.
///
/// Es una columna para ir dentro del scroll de la pantalla.
class WithholdingVoucherView extends ConsumerStatefulWidget {
  /// Crea la vista.
  const WithholdingVoucherView({
    required this.voucher,
    super.key,
    this.pdfBuilder = defaultWithholdingPdfBuilder,
  });

  /// El comprobante.
  final WithholdingVoucher voucher;

  /// Arma el PDF; los tests lo reemplazan.
  final WithholdingPdfBuilder pdfBuilder;

  @override
  ConsumerState<WithholdingVoucherView> createState() =>
      _WithholdingVoucherViewState();
}

class _WithholdingVoucherViewState
    extends ConsumerState<WithholdingVoucherView> {
  bool _busy = false;
  String? _problem;

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _download(BuildContext context, {required bool pdf}) async {
    if (_busy) return;
    final origin = _originOf(context);
    final voucher = widget.voucher;
    setState(() {
      _busy = true;
      _problem = null;
    });
    Uint8List? bytes;
    String? problem;
    if (pdf) {
      try {
        bytes = await widget.pdfBuilder(voucher);
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
        problem = 'No pudimos armar el PDF. Intenta de nuevo.';
      }
    } else {
      switch (await ref
          .read(withholdingRepositoryProvider)
          .voucherXml(voucher.id)) {
        case Success(:final value):
          bytes = Uint8List.fromList(utf8.encode(value));
        case Error(:final failure):
          problem = failure.message;
      }
    }
    if (!mounted) return;
    if (bytes != null) {
      try {
        await ref
            .read(fileShareServiceProvider)
            .share(
              bytes: bytes,
              fileName: pdf
                  ? withholdingPdfFileName(voucher)
                  : withholdingXmlFileName(voucher),
              mimeType: pdf ? 'application/pdf' : 'application/xml',
              origin: origin,
            );
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
        problem = 'No pudimos compartir el comprobante. Intenta de nuevo.';
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final voucher = widget.voucher;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        // Lo que se ve es el mismo PDF que se descarga (14/12).
        InvoicePdfView.withholding(
          key: const Key('withholding_voucher_pdf'),
          voucher: voucher,
        ),
        Row(
          children: [
            Expanded(
              child: Builder(
                builder: (context) => AppButton.secondary(
                  key: const Key('withholding_pdf_button'),
                  label: 'PDF',
                  icon: LucideIcons.fileText,
                  size: AppButtonSize.md,
                  isLoading: _busy,
                  onPressed: _busy
                      ? null
                      : () => unawaited(_download(context, pdf: true)),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Builder(
                builder: (context) => AppButton.secondary(
                  key: const Key('withholding_xml_button'),
                  label: 'XML',
                  icon: LucideIcons.download,
                  size: AppButtonSize.md,
                  onPressed: _busy
                      ? null
                      : () => unawaited(_download(context, pdf: false)),
                ),
              ),
            ),
          ],
        ),
        _DeadlineNotice(voucher: voucher),
        if (_problem case final problem?)
          InfoBanner.error(
            key: const Key('withholding_download_error'),
            message: problem,
          ),
      ],
    );
  }
}

/// El plazo de entrega del comprobante de IVA al proveedor: se compara el
/// dia en que se emitio con el plazo de la quincena de su documento. Un
/// comprobante emitido fuera de plazo lo avisa en alerta.
class _DeadlineNotice extends StatelessWidget {
  const _DeadlineNotice({required this.voucher});

  final WithholdingVoucher voucher;

  @override
  Widget build(BuildContext context) {
    final notice = withholdingDeadlineNotice(
      voucher.documentDate ?? voucher.issuedAt,
      voucher.issuedAt,
    );
    return notice.late
        ? InfoBanner.warning(
            key: const Key('withholding_deadline'),
            title: 'Emitido fuera de plazo',
            message: notice.text,
          )
        : InfoBanner.info(
            key: const Key('withholding_deadline'),
            message: notice.text,
          );
  }
}
