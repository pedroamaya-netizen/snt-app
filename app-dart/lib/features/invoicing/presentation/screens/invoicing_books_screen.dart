import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/books_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_close_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_declaration_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_entry_row.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_period_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_status_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_totals_section.dart';
import 'package:seniat/features/invoicing/presentation/widgets/form35_declaration_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/form35_txt_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/forma30_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/forma99030_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/igtf_declaration_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';
import 'package:seniat/features/invoicing/presentation/widgets/vat_declaration_card.dart';

const _xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Libros de compra y venta del IVA: «Libros de compra y venta».
///
/// Se ven por mes (el mas reciente por defecto), con lo que se declara, el
/// calculo, los asientos de ventas o de compras, sus totales y, en ventas, el
/// resumen para la Forma 30. Se exportan a Excel (.xlsx, armado aqui) o PDF (el
/// que arma el core) por la hoja de compartir. Un mes terminado y abierto se
/// puede cerrar cuando el repositorio lo permite; contra el core no hay
/// cierre y el saldo sale de los dos libros.
///
/// No navega: tocar un documento llama a [onDocument] con su id y el router
/// decide a donde va.
class InvoicingBooksScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const InvoicingBooksScreen({
    super.key,
    this.onBack,
    this.onDocument,
  });

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un documento del libro, con su id. Los comprobantes de retencion
  /// no se abren.
  final ValueChanged<String>? onDocument;

  @override
  ConsumerState<InvoicingBooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends ConsumerState<InvoicingBooksScreen> {
  static const _pageSize = 20;

  BookKind _kind = BookKind.sales;
  int _shown = _pageSize;
  bool _closing = false;
  bool _downloadingPdf = false;
  (String, String)? _problem;

  void _selectKind(BookKind kind) => setState(() {
    _kind = kind;
    _shown = _pageSize;
  });

  Future<void> _selectPeriod(String period) async {
    setState(() => _shown = _pageSize);
    await ref.read(booksProvider.notifier).selectPeriod(period);
  }

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _exportExcel(BuildContext context, BooksData data) async {
    final book = data.bookOf(_kind);
    if (book == null) return;
    final origin = _originOf(context);
    final share = ref.read(fileShareServiceProvider);
    try {
      await share.share(
        bytes: bookXlsx(book, data.holderName),
        fileName: bookFileName(_kind, data.period, 'xlsx'),
        mimeType: _xlsxMimeType,
        origin: origin,
      );
    } on Object catch (error, stackTrace) {
      _reportShareError(error, stackTrace);
    }
  }

  /// Pide al core el PDF del libro que se ve y lo ofrece sin tocarlo.
  Future<void> _exportPdf(BuildContext context, BooksData data) async {
    if (_downloadingPdf) return;
    final origin = _originOf(context);
    final kind = _kind;
    setState(() {
      _downloadingPdf = true;
      _problem = null;
    });
    final result = await ref
        .read(booksRepositoryProvider)
        .pdf(kind, data.period);
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        try {
          await ref
              .read(fileShareServiceProvider)
              .share(
                bytes: value.bytes,
                fileName: value.fileName,
                mimeType: 'application/pdf',
                origin: origin,
              );
        } on Object catch (error, stackTrace) {
          _reportShareError(error, stackTrace);
        }
      case Error(:final failure):
        setState(
          () => _problem = ('No se pudo descargar el PDF', failure.message),
        );
    }
    if (mounted) setState(() => _downloadingPdf = false);
  }

  void _reportShareError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stackTrace),
    );
    if (!mounted) return;
    setState(
      () => _problem = ('No se pudo exportar el libro', 'Inténtalo de nuevo.'),
    );
  }

  Future<void> _close(BookPeriod detail) async {
    final confirmed = await showBookCloseSheet(context, detail);
    if (!confirmed || !mounted) return;
    setState(() {
      _closing = true;
      _problem = null;
    });
    final result = await ref.read(booksProvider.notifier).closePeriod();
    if (!mounted) return;
    setState(() => _closing = false);
    switch (result) {
      case Success(:final value):
        final saved = value.declared ?? value.summary;
        showAppToast(
          context,
          '${periodName(value.period)} cerrado',
          text:
              'Débito ${formatCents(saved.fiscalDebit)}, crédito '
              '${formatCents(saved.fiscalCredit)}, retenido '
              '${formatCents(saved.monthWithholdings)}.',
        );
      case Error(:final failure):
        setState(
          () => _problem = ('No se pudo cerrar el mes', failure.message),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(booksProvider);
    final data = books.value;
    // Solo el nombre: un cambio de otro campo de la identidad o del perfil
    // no redibuja la pantalla.
    final identityName = ref.watch(
      sessionTaxpayerProvider.select((identity) => identity?.displayName),
    );
    final profileLabel = ref.watch(
      activeProfileProvider.select(profileContextLabel),
    );
    final holder = (data?.holderName.isNotEmpty ?? false)
        ? data!.holderName
        : (identityName ?? profileLabel);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: holder,
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: switch (books) {
                AsyncError(:final error) => _ErrorView(
                  failure: failureOf(error),
                ),
                _ when data == null => const BooksSkeleton(),
                _ => _content(data, loading: books.isLoading),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BooksData data, {required bool loading}) {
    final book = data.bookOf(_kind);
    final entries = book?.entries ?? const <BookEntry>[];
    final visible = entries.take(_shown).toList();
    final remaining = entries.length - visible.length;
    final month = periodMonthName(data.period);
    final detail = data.detail;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        const Text(
          'Libros de compra y venta',
          style: AppTypography.taskTitle,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text('RIF ${data.taxId}', style: AppTypography.tabSubtitle),
        const SizedBox(height: AppSpacing.lg),
        BookPeriodField(
          options: data.periods,
          selected: data.period,
          onChanged: _selectPeriod,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (loading)
          const BookContentSkeleton()
        else ...[
          if (_problem case (final title, final message)) ...[
            InfoBanner.error(
              key: const Key('books_problem'),
              title: title,
              message: message,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          // El resumen solo se ve si hay con que calcularlo; contra el core
          // no hay cierre del mes, asi que tampoco su aviso.
          if (detail != null) ...[
            if (!data.detailFromBooks) ...[
              BookStatusBanner(
                detail: detail,
                closing: _closing,
                onClose: () => _close(detail),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            BookDeclarationCard(
              detail: detail,
              fromBooks: data.detailFromBooks,
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          if (data.forma99030 case final form?) ...[
            Forma99030Card(form: form),
            const SizedBox(height: AppSpacing.md),
            VatDeclarationCard(form: form),
            const SizedBox(height: AppSpacing.xl),
          ],
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.sm,
            children: [
              const Text('Asientos', style: AppTypography.tabSectionTitle),
              if (entries.isNotEmpty)
                Text(
                  entriesLabelCapitalized(entries.length),
                  style: AppTypography.cardDescription.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedChoice<BookKind>(
            options: const [
              (BookKind.sales, 'Ventas'),
              (BookKind.purchases, 'Compras'),
            ],
            selected: _kind,
            onSelected: _selectKind,
            keyOf: (kind) => 'books_tab_${kind.name}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(bookDescription(_kind), style: AppTypography.cardDescription),
          const SizedBox(height: AppSpacing.sm),
          if (_kind == BookKind.purchases) ...[
            Form35TxtCard(period: data.period),
            const SizedBox(height: AppSpacing.sm),
            Form35DeclarationCard(period: data.period),
            const SizedBox(height: AppSpacing.sm),
          ] else ...[
            IgtfDeclarationCard(period: data.period),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (book == null)
            InfoBanner.info(
              key: const Key('books_unavailable'),
              title: 'Libro de ${_kind.path} aún no disponible',
              message: switch (data.purchasesFailure) {
                final failure? when _kind == BookKind.purchases =>
                  failure.message,
                _ =>
                  'Por ahora solo está el libro de ventas con lo que '
                      'emites en la app.',
              },
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) => AppButton.secondary(
                      key: const Key('books_excel_button'),
                      label: 'Excel',
                      icon: LucideIcons.download,
                      size: AppButtonSize.md,
                      onPressed: () => _exportExcel(context, data),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Builder(
                    builder: (context) => AppButton.secondary(
                      key: const Key('books_pdf_button'),
                      label: 'PDF',
                      icon: LucideIcons.fileText,
                      size: AppButtonSize.md,
                      isLoading: _downloadingPdf,
                      onPressed: _downloadingPdf
                          ? null
                          : () => _exportPdf(context, data),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (entries.isEmpty)
              AppCard(
                showBorder: true,
                showShadow: false,
                padding: EdgeInsets.zero,
                child: EmptyStateView(
                  key: const Key('books_empty'),
                  icon: LucideIcons.bookOpen,
                  iconColor: AppColors.textSecondary,
                  title: 'Sin ${_kind.path} en $month',
                  message: '',
                ),
              )
            else ...[
              AppCard(
                padding: EdgeInsets.zero,
                showBorder: true,
                showShadow: false,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  child: Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.neutral100,
                          ),
                        BookEntryRow(
                          key: Key('book_entry_${visible[i].id}'),
                          entry: visible[i],
                          onTap:
                              visible[i].entryClass == BookEntryClass.document
                              ? () => widget.onDocument?.call(visible[i].id)
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (remaining > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                ShowMoreButton(
                  key: const Key('books_more_button'),
                  remaining: remaining,
                  pageSize: _pageSize,
                  onPressed: () => setState(() => _shown += _pageSize),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              BookTotalsSection(book: book),
            ],
            if (book.forma30 case final forma30?
                when _kind == BookKind.sales) ...[
              const SizedBox(height: AppSpacing.xl),
              Forma30Card(forma30: forma30, period: data.period),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          const Text(booksLegalNote, style: AppTypography.cardDescription),
        ],
      ],
    );
  }
}

class _ErrorView extends ConsumerWidget {
  const _ErrorView({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: 'No pudimos cargar los libros',
          message: failure.message,
        ),
        AppButton.primary(
          key: const Key('books_retry_button'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(booksProvider),
        ),
      ],
    );
  }
}
