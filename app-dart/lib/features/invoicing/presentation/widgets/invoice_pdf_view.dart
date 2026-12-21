import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/skeleton.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';
import 'package:seniat/features/invoicing/data/withholding_pdf.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';

part 'invoice_pdf_view.g.dart';

/// Las paginas del PDF de un documento, como imagenes PNG en orden.
typedef InvoicePdfRenderer = Future<List<Uint8List>> Function(
  FiscalDocument document,
);

/// Resolucion de las paginas en pantalla: nitidas al ampliar sin pesar de mas.
const _rasterDpi = 200.0;

/// Las paginas de [pdf] como PNG, con `Printing.raster`, el visor nativo
/// del sistema.
Future<List<Uint8List>> rasterizePdf(Uint8List pdf) => Printing.raster(
  pdf,
  dpi: _rasterDpi,
).asyncMap((page) => page.toPng()).toList();

/// El [InvoicePdfRenderer] de la app: el mismo PDF que se descarga
/// ([buildInvoicePdf]) pasado a imagenes ([rasterizePdf]).
Future<List<Uint8List>> renderInvoicePdfPages(
  FiscalDocument document, {
  Uint8List? issuerLogo,
}) async =>
    rasterizePdf(await buildInvoicePdf(document, issuerLogo: issuerLogo));

/// Las paginas del PDF de un comprobante de retencion, como PNG en orden.
typedef WithholdingPdfRenderer = Future<List<Uint8List>> Function(
  WithholdingVoucher voucher,
);

/// Quien pasa a imagenes el PDF del comprobante de retencion: el mismo que
/// se descarga ([buildWithholdingPdf]). Los tests lo reemplazan.
@Riverpod(keepAlive: true)
WithholdingPdfRenderer withholdingPdfRenderer(Ref ref) =>
    (voucher) async => rasterizePdf(await buildWithholdingPdf(voucher));

/// Quien pasa el PDF a imagenes. Los tests lo reemplazan: el visor nativo no
/// existe en un test.
///
/// Lleva el logo de la cuenta en los documentos propios ([issuerLogoFor]).
@Riverpod(keepAlive: true)
InvoicePdfRenderer invoicePdfRenderer(Ref ref) =>
    (document) async => renderInvoicePdfPages(
      document,
      issuerLogo: await issuerLogoFor(ref, document),
    );

/// Proporcion de una pagina carta (612 x 792 pt), la del PDF.
const double _letterAspect = 612 / 792;

/// El documento en pantalla es el mismo PDF que se descarga (decision del
/// 03/12/2026): se muestra pagina por pagina como imagen, asi la vista nunca
/// difiere del PDF, ni en la web ni en la app.
///
/// Sirve tambien para un borrador antes de firmar: el PDF dice «se asigna al
/// firmar» donde van el numero y el numero de control.
///
/// Muestra igual el comprobante de retencion ([InvoicePdfView.withholding],
/// 14/12): lo visto es el PDF que se descarga.
///
/// Se vuelve a armar solo cuando cambia [document] (por valor). En un
/// borrador, quien lo arma debe fijar la hora de emision: con `DateTime.now()`
/// en cada reconstruccion el PDF se regeneraria sin parar.
class InvoicePdfView extends ConsumerStatefulWidget {
  /// Crea la vista de una factura, nota o proforma.
  const InvoicePdfView({required FiscalDocument this.document, super.key})
    : voucher = null;

  /// Crea la vista de un comprobante de retencion.
  const InvoicePdfView.withholding({
    required WithholdingVoucher this.voucher,
    super.key,
  }) : document = null;

  /// El documento (o el borrador) a mostrar; `null` en un comprobante.
  final FiscalDocument? document;

  /// El comprobante de retencion a mostrar; `null` en un documento.
  final WithholdingVoucher? voucher;

  @override
  ConsumerState<InvoicePdfView> createState() => _InvoicePdfViewState();
}

class _InvoicePdfViewState extends ConsumerState<InvoicePdfView> {
  List<Uint8List>? _pages;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_render());
  }

  @override
  void didUpdateWidget(InvoicePdfView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document ||
        oldWidget.voucher != widget.voucher) {
      unawaited(_render());
    }
  }

  Future<void> _render() async {
    // Un documento nuevo invalida lo que estuviera en curso.
    final generation = ++_generation;
    if (_pages != null || _failed) {
      setState(() {
        _pages = null;
        _failed = false;
      });
    }
    try {
      final voucher = widget.voucher;
      final pages = voucher != null
          ? await ref.read(withholdingPdfRendererProvider)(voucher)
          : await ref.read(invoicePdfRendererProvider)(widget.document!);
      if (!mounted || generation != _generation) return;
      setState(() => _pages = pages);
    } on Object {
      if (!mounted || generation != _generation) return;
      setState(() => _failed = true);
    }
  }

  void _openZoom(int index) => unawaited(
    showDialog<void>(
      context: context,
      builder: (_) => _ZoomDialog(pages: _pages!, initialPage: index),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Column(
        key: const Key('invoice_pdf_error'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const InfoBanner.error(
            title: 'No pudimos mostrar el documento',
            message: 'Inténtalo de nuevo. Si sigue pasando, descárgalo en PDF.',
          ),
          AppButton.secondary(
            key: const Key('invoice_pdf_retry'),
            label: 'Reintentar',
            icon: LucideIcons.refreshCw,
            onPressed: () => unawaited(_render()),
          ),
        ],
      );
    }
    final pages = _pages;
    if (pages == null) {
      return Skeleton(
        key: const Key('invoice_pdf_loading'),
        label: 'Cargando el documento',
        child: AspectRatio(
          // El comprobante va en carta apaisada.
          aspectRatio: widget.voucher == null
              ? _letterAspect
              : 1 / _letterAspect,
          child: const SkeletonBlock(height: double.infinity),
        ),
      );
    }
    return Column(
      key: const Key('invoice_pdf_pages'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final (index, page) in pages.indexed)
          _PageTile(
            key: Key('invoice_pdf_page_$index'),
            bytes: page,
            label: 'Página ${index + 1} de ${pages.length} del documento',
            onTap: () => _openZoom(index),
          ),
        const Text(
          'Toca el documento para ampliarlo.',
          textAlign: TextAlign.center,
          style: AppTypography.cardDescription,
        ),
      ],
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.bytes,
    required this.label,
    required this.onTap,
    super.key,
  });

  final Uint8List bytes;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label. Toca para ampliar.',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Image.memory(
            bytes,
            fit: BoxFit.fitWidth,
            gaplessPlayback: true,
          ),
        ),
      ),
    ),
  );
}

/// Las paginas a pantalla completa, con zoom de pellizco.
class _ZoomDialog extends StatelessWidget {
  const _ZoomDialog({required this.pages, required this.initialPage});

  final List<Uint8List> pages;
  final int initialPage;

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    key: const Key('invoice_pdf_zoom'),
    backgroundColor: AppColors.neutral900,
    child: Stack(
      children: [
        PageView(
          controller: PageController(initialPage: initialPage),
          children: [
            for (final page in pages)
              InteractiveViewer(
                maxScale: 5,
                child: Center(
                  // La pagina rasterizada trae el fondo transparente: sin el
                  // blanco, el texto oscuro se pierde sobre el fondo oscuro.
                  child: ColoredBox(
                    color: AppColors.surfaceWhite,
                    child: Image.memory(
                      page,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
          ],
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: IconButton(
              key: const Key('invoice_pdf_zoom_close'),
              tooltip: 'Cerrar',
              color: AppColors.surfaceWhite,
              icon: const AppIcon(LucideIcons.x),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ],
    ),
  );
}
