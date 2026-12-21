import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/skeleton.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/contingency_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_row.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';

/// Contingencia: las facturas que se emitieron a mano cuando no hubo luz ni
/// sistema y se registraron despues con su foto.
///
/// Explica el proceso y lista las que registro la cuenta activa (la ultima
/// primero). Es el `Contingencia.tsx` del prototipo web (captura 067).
///
/// No navega: [onNew] abre el registro de una factura en papel y
/// [onDocument] abre una ya registrada.
class ContingencyScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const ContingencyScreen({
    super.key,
    this.onBack,
    this.onNew,
    this.onDocument,
  });

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// «Registrar factura en papel».
  final VoidCallback? onNew;

  /// Abre una factura registrada, con su id.
  final ValueChanged<String>? onDocument;

  static const _steps = [
    (
      'Factura en tu talonario',
      'Sin luz o sin sistema, factura a mano y entrega el original.',
    ),
    (
      'Toma la foto al volver el servicio',
      'Leemos los datos de la hoja y tú los revisas.',
    ),
    (
      'Confirma con tu biometría',
      'Queda registrada con el número del papel, sin duplicarse.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(invoicingAccountProvider);
    final list = ref.watch(contingencyListProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: (account?.name.isNotEmpty ?? false)
                ? account!.name
                : 'Facturas de contingencia',
            onBack: onBack,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
                AppSpacing.screenHorizontal,
                AppSpacing.xl,
              ),
              children: [
                const Text('Contingencia', style: AppTypography.taskTitle),
                if (account != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'RIF ${account.taxId}',
                    style: AppTypography.tabSubtitle,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                const InfoBanner.info(
                  title: 'Sin luz o sin sistema, sigues facturando',
                  message:
                      'Factura en tu talonario. Al volver el servicio, la '
                      'registras aquí con una foto. No es una factura nueva.',
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text('Cómo funciona', style: AppTypography.sectionTitle),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.md,
                    children: [
                      for (final (i, (title, text)) in _steps.indexed)
                        _Step(number: i + 1, title: title, text: text),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ..._registered(context, ref, list),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              AppButton.primary(
                key: const Key('contingency_new'),
                label: 'Registrar factura en papel',
                icon: LucideIcons.plus,
                onPressed: onNew,
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _registered(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<FiscalDocument>> list,
  ) {
    const title = Text(
      'Las que registraste',
      style: AppTypography.sectionTitle,
    );
    return switch (list) {
      AsyncData(:final value) when value.isEmpty => const [
        title,
        SizedBox(height: AppSpacing.sm),
        AppCard(
          child: EmptyStateView(
            key: Key('contingency_empty'),
            icon: LucideIcons.camera,
            iconColor: AppColors.neutral500,
            title: 'Aún no has registrado facturas',
            message: 'Aquí aparecen las que emitas en papel y registres.',
          ),
        ),
      ],
      AsyncData(:final value) => [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            title,
            Text(_count(value.length), style: AppTypography.cardDescription),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ContingencyRegisteredList(documents: value, onDocument: onDocument),
      ],
      AsyncError(:final error) => [
        title,
        const SizedBox(height: AppSpacing.sm),
        InfoBanner.error(
          key: const Key('contingency_error'),
          message: failureOf(error).message,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.secondary(
          key: const Key('contingency_retry'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(contingencyListProvider),
        ),
      ],
      _ => const [
        title,
        SizedBox(height: AppSpacing.sm),
        Skeleton(
          label: 'Cargando tus facturas registradas',
          child: DocumentRowsSkeleton(),
        ),
      ],
    };
  }

  static String _count(int n) {
    const words = [
      'cero',
      'una',
      'dos',
      'tres',
      'cuatro',
      'cinco',
      'seis',
      'siete',
      'ocho',
      'nueve',
      'diez',
    ];
    final text = '${n <= 10 ? words[n] : n} ${n == 1 ? 'factura' : 'facturas'}';
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }
}

/// Las contingencias registradas, de a [pageSize] con «Ver más».
///
/// Antes se pintaban todas de una vez: una cuenta con muchas registradas
/// armaba cientos de filas al abrir la pantalla. Es el mismo «Ver más» de la
/// lista de documentos del inicio.
class ContingencyRegisteredList extends StatefulWidget {
  /// Crea la lista.
  const ContingencyRegisteredList({
    required this.documents,
    super.key,
    this.onDocument,
    this.pageSize = 15,
  });

  /// Las registradas, la ultima primero.
  final List<FiscalDocument> documents;

  /// Abre una, con su id.
  final ValueChanged<String>? onDocument;

  /// Cuantas se agregan por toque.
  final int pageSize;

  @override
  State<ContingencyRegisteredList> createState() =>
      _ContingencyRegisteredListState();
}

class _ContingencyRegisteredListState extends State<ContingencyRegisteredList> {
  late int _shown = widget.pageSize;

  @override
  Widget build(BuildContext context) {
    final visible = widget.documents.take(_shown).toList();
    final remaining = widget.documents.length - visible.length;
    final onDocument = widget.onDocument;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, d) in visible.indexed) ...[
                if (i > 0) const Divider(height: 1),
                DocumentRow(
                  key: Key('contingency_row_${d.id}'),
                  document: d,
                  received: false,
                  onTap: onDocument == null ? null : () => onDocument(d.id),
                ),
              ],
            ],
          ),
        ),
        if (remaining > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          ShowMoreButton(
            key: const Key('contingency_more_button'),
            remaining: remaining,
            pageSize: widget.pageSize,
            onPressed: () => setState(() => _shown += widget.pageSize),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.text});

  final int number;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      CircleAvatar(
        radius: 13,
        backgroundColor: AppColors.brand50,
        child: Text('$number', style: AppTypography.stepTipNumber),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.cardTitle),
            Text(text, style: AppTypography.cardDescription),
          ],
        ),
      ),
    ],
  );
}
