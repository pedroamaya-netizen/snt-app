import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/islr_withholding_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Comprobante de retencion de ISLR de un documento recibido (Decreto
/// 1.808): se elige el concepto y el porcentaje que ofrece el core, la
/// pantalla muestra el calculo que el core devuelve (base, porcentaje,
/// sustraendo y retenido) y firma con la hoja compartida [SignSheet].
///
/// La app no calcula nada ni decide quien retiene: con el servicio ausente,
/// o sin designacion, lo explica en vez de ofrecer firmar.
///
/// No navega: [onBack] vuelve.
class IslrWithholdingScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const IslrWithholdingScreen({
    required this.documentId,
    super.key,
    this.onBack,
  });

  /// Id del documento recibido.
  final String documentId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(islrWithholdingProvider(documentId));
    return switch (async) {
      AsyncData(:final value) when value != null => _IslrBody(
        key: ValueKey(documentId),
        data: value,
        documentId: documentId,
        onBack: onBack,
      ),
      AsyncData() => _frame(
        onBack: onBack,
        children: const [
          EmptyStateView(
            key: Key('islr_unavailable'),
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.neutral500,
            title: 'Todavía no disponible',
            message:
                'La retención de ISLR aún no está habilitada en tu cuenta.',
          ),
        ],
      ),
      AsyncError(:final error) => _frame(
        onBack: onBack,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar la retención',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('islr_retry'),
            label: 'Reintentar',
            onPressed: () =>
                ref.invalidate(islrWithholdingProvider(documentId)),
          ),
        ],
      ),
      _ => _frame(
        onBack: onBack,
        children: const [
          Center(key: Key('islr_loading'), child: CircularProgressIndicator()),
        ],
      ),
    };
  }
}

Widget _frame({
  required List<Widget> children,
  VoidCallback? onBack,
  String? subtitle,
}) => withholdingFrame(
  onBack: onBack,
  processName: 'Retención de ISLR',
  title: 'Retención de ISLR',
  subtitle: subtitle,
  children: children,
);

class _IslrBody extends ConsumerStatefulWidget {
  const _IslrBody({
    required this.data,
    required this.documentId,
    required this.onBack,
    super.key,
  });

  final IslrWithholdingState data;
  final String documentId;
  final VoidCallback? onBack;

  @override
  ConsumerState<_IslrBody> createState() => _IslrBodyState();
}

class _IslrBodyState extends ConsumerState<_IslrBody> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  IslrConcept? _concept;
  int? _percentage;

  Future<void> _sign(IslrConcept concept, IslrCalculation calculation) async {
    final notifier = ref.read(
      islrWithholdingProvider(widget.documentId).notifier,
    );
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar el comprobante de ISLR',
      rows: [
        ('Proveedor', nameForSentence(widget.data.beneficiary.name)),
        ('Concepto', concept.description),
        ('Base', formatCents(calculation.baseCents)),
        ('Porcentaje', '${calculation.percentage} %'),
        if (calculation.subtrahendCents > 0)
          ('Sustraendo', formatCents(calculation.subtrahendCents)),
        ('Retenido', formatCents(calculation.withheldCents)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.issue(
        concept: concept.code,
        percentage: calculation.percentage,
        withheldCents: calculation.withheldCents,
        key: key,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final subtitle = data.documentNumber == null
        ? null
        : 'Factura Nº ${data.documentNumber}';
    final beneficiary = data.beneficiary;
    final party = NoteFacts(
      key: const Key('islr_beneficiary'),
      [
        ('Proveedor', nameForSentence(beneficiary.name)),
        if (beneficiary.taxId.isNotEmpty) ('RIF', beneficiary.taxId),
      ],
    );
    final voucher = data.voucher;
    if (voucher != null) {
      return _frame(
        onBack: widget.onBack,
        subtitle: subtitle,
        children: [
          if (data.justIssued)
            InfoBanner.success(
              key: const Key('islr_issued_banner'),
              title: 'Comprobante emitido',
              message:
                  'Lo firmamos con tu certificado. '
                  '${nameForSentence(beneficiary.name)} lo ve en el detalle '
                  'de su documento.',
            ),
          const Text('Comprobante', style: AppTypography.sectionTitle),
          NoteFacts(
            key: const Key('islr_voucher'),
            [
              ('Comprobante Nº', voucher.number),
              ('Fecha', formatShortDate(voucher.issuedAt)),
              ('Proveedor', nameForSentence(voucher.beneficiary.name)),
              ('Concepto', voucher.conceptDescription),
              ('Base', formatCents(voucher.calculation.baseCents)),
              ('Porcentaje', '${voucher.calculation.percentage} %'),
              if (voucher.calculation.subtrahendCents > 0)
                (
                  'Sustraendo',
                  formatCents(voucher.calculation.subtrahendCents),
                ),
              ('Retenido', formatCents(voucher.calculation.withheldCents)),
            ],
            strongLast: true,
          ),
        ],
      );
    }
    if (data.status == IslrStatus.notApplicable) {
      return _frame(
        onBack: widget.onBack,
        subtitle: subtitle,
        children: [
          party,
          InfoBanner.info(
            key: const Key('islr_not_applicable'),
            title: 'Sin retención de ISLR',
            message:
                data.reason ?? 'Este documento no lleva retención de ISLR.',
          ),
        ],
      );
    }
    final concept = _concept;
    final percentage = _percentage;
    return _frame(
      onBack: widget.onBack,
      subtitle: subtitle,
      children: [
        party,
        const Text('Concepto', style: AppTypography.sectionTitle),
        const Text(
          'Elige sobre qué se retiene. El cálculo lo hace el SENIAT.',
          style: AppTypography.cardDescription,
        ),
        for (final item in data.concepts)
          ChoiceRadioCard(
            key: Key('islr_concept_${item.code}'),
            title: item.description,
            selected: concept?.code == item.code,
            onTap: () => setState(() {
              _concept = item;
              _percentage = item.percentages.isEmpty
                  ? null
                  : item.percentages.first;
            }),
          ),
        if (concept != null && concept.percentages.length > 1) ...[
          const Text('Porcentaje', style: AppTypography.sectionTitle),
          SegmentedChoice<int>(
            options: [for (final p in concept.percentages) (p, '$p %')],
            selected: percentage ?? concept.percentages.first,
            onSelected: (value) => setState(() => _percentage = value),
            keyOf: (value) => 'islr_percentage_$value',
          ),
        ],
        if (concept != null && percentage != null)
          _Calculation(
            documentId: widget.documentId,
            concept: concept,
            percentage: percentage,
            onSign: (calculation) =>
                unawaited(_signing.run(() => _sign(concept, calculation))),
          ),
      ],
    );
  }
}

class _Calculation extends ConsumerWidget {
  const _Calculation({
    required this.documentId,
    required this.concept,
    required this.percentage,
    required this.onSign,
  });

  final String documentId;
  final IslrConcept concept;
  final int percentage;
  final ValueChanged<IslrCalculation> onSign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      islrCalculationProvider(documentId, concept.code, percentage),
    );
    return switch (async) {
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text('Cálculo', style: AppTypography.sectionTitle),
          NoteFacts(
            key: const Key('islr_calculation'),
            [
              ('Base', formatCents(value.baseCents)),
              ('Porcentaje', '${value.percentage} %'),
              ('Retención bruta', formatCents(value.grossCents)),
              if (value.subtrahendCents > 0)
                ('Sustraendo', formatCents(value.subtrahendCents)),
              ('Retenido', formatCents(value.withheldCents)),
            ],
            strongLast: true,
          ),
          if (value.withheldCents > 0)
            AppButton.primary(
              key: const Key('islr_sign'),
              label: 'Firmar y emitir',
              icon: LucideIcons.shieldCheck,
              onPressed: () => onSign(value),
            )
          else
            const InfoBanner.info(
              key: Key('islr_zero'),
              title: 'No hay nada que retener',
              message:
                  'Con este concepto y porcentaje el sustraendo cubre la '
                  'retención.',
            ),
        ],
      ),
      AsyncError(:final error) => InfoBanner.error(
        key: const Key('islr_calculation_error'),
        title: 'No pudimos calcular',
        message: failureOf(error).message,
      ),
      _ => const Center(
        key: Key('islr_calculating'),
        child: CircularProgressIndicator(),
      ),
    };
  }
}
