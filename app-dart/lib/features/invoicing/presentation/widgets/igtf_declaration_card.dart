import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// «IGTF · forma 99021»: la planilla de la quincena elegida del mes [period]
/// (conceptos con su alicuota, operaciones y base imponible, y el impuesto a
/// pagar) y «Presentar la declaración» con la hoja de firma compartida
/// ([SignSheet]). Presentada, muestra su estado, planilla y fecha.
///
/// La app no calcula nada: los renglones salen de las facturas emitidas, y
/// si la quincena se puede presentar o complementar, y por que no, lo dice
/// el core. Se oculta si la cuenta no percibe IGTF, si el core todavia no
/// publica el servicio o si la consulta falla.
class IgtfDeclarationCard extends ConsumerStatefulWidget {
  /// Crea la tarjeta.
  const IgtfDeclarationCard({required this.period, super.key});

  /// El mes del libro que se ve (`AAAAMM`).
  final String period;

  @override
  ConsumerState<IgtfDeclarationCard> createState() =>
      _IgtfDeclarationCardState();
}

class _IgtfDeclarationCardState extends ConsumerState<IgtfDeclarationCard> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  Fortnight _fortnight = Fortnight.first;

  Future<void> _present(
    IgtfDeclarationState state, {
    required bool supplement,
  }) async {
    final notifier = ref.read(
      igtfDeclarationProvider(state.period, state.fortnight).notifier,
    );
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la declaración del IGTF',
      rows: [
        ('Declaración', 'IGTF · forma 99021'),
        ('Mes', periodName(state.period)),
        ('Quincena', state.fortnight.label),
        ('Tipo', supplement ? 'Complementaria' : 'Originaria'),
        ('Operaciones', '${state.operations}'),
        ('Impuesto a pagar', formatCents(state.taxCents)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.present(
        operations: state.operations,
        taxCents: state.taxCents,
        key: key,
        supplement: supplement,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(
      igtfDeclarationProvider(widget.period, _fortnight),
    );
    final state = switch (async) {
      AsyncData(:final value) => value,
      _ => null,
    };
    // Sin servicio, sin percepcion de IGTF o con la consulta caida no hay
    // nada que ofrecer; la tarjeta solo existe si el core la respondio.
    if (state == null && !async.isLoading) return const SizedBox.shrink();
    return AppCard(
      key: const Key('igtf_card'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const Text(
            'IGTF · forma 99021',
            style: AppTypography.cardTitle,
          ),
          const Text(
            'El IGTF de las operaciones cobradas en divisas, por quincena. '
            'Sale de tus facturas emitidas.',
            style: AppTypography.cardDescription,
          ),
          SegmentedChoice<Fortnight>(
            options: const [
              (Fortnight.first, '1 al 15'),
              (Fortnight.second, '16 al fin'),
            ],
            selected: _fortnight,
            onSelected: (value) => setState(() => _fortnight = value),
            keyOf: (value) => 'igtf_choice_${value.value}',
          ),
          if (state != null) ..._body(state),
        ],
      ),
    );
  }

  List<Widget> _body(IgtfDeclarationState state) {
    final declaration = state.declaration;
    return [
      if (state.justPresented)
        const InfoBanner.success(
          key: Key('igtf_presented'),
          title: 'Declaración presentada',
          message: 'La firmamos con tu certificado y quedó registrada.',
        ),
      if (state.items.isNotEmpty)
        NoteFacts(
          key: const Key('igtf_items'),
          [
            for (final item in state.items)
              (
                '${item.description} · ${_rate(item.rate)}',
                '${item.operations} op. · ${formatCents(item.baseCents)}',
              ),
          ],
        ),
      NoteFacts(
        key: const Key('igtf_facts'),
        [
          if (declaration != null) ...[
            ('Estado', declaration.status.label),
            if (declaration.formNumber case final number?)
              ('Planilla Nº', number),
            if (declaration.isSubstitute) ('Tipo', 'Complementaria'),
            ('Presentada', formatShortDate(declaration.submittedAt)),
          ],
          ('Operaciones', '${state.operations}'),
          ('Impuesto a pagar', formatCents(state.taxCents)),
        ],
        strongLast: true,
      ),
      if (declaration == null && !state.canPresent)
        if (state.reason case final reason?)
          InfoBanner.info(
            key: const Key('igtf_reason'),
            title: 'Todavía no se puede presentar',
            message: reason,
          ),
      if (declaration == null && state.canPresent)
        AppButton.primary(
          key: const Key('igtf_present'),
          label: 'Presentar la declaración',
          icon: LucideIcons.shieldCheck,
          onPressed: () =>
              unawaited(_signing.run(() => _present(state, supplement: false))),
        ),
      if (declaration != null && state.canSupplement)
        AppButton.secondary(
          key: const Key('igtf_supplement'),
          label: 'Presentar una complementaria',
          icon: LucideIcons.shieldCheck,
          onPressed: () =>
              unawaited(_signing.run(() => _present(state, supplement: true))),
        ),
    ];
  }

  /// `3` es «3 %»; `1.5`, «1,5 %».
  static String _rate(num rate) {
    final text = rate % 1 == 0 ? '${rate.toInt()}' : '$rate';
    return '${text.replaceAll('.', ',')} %';
  }
}
