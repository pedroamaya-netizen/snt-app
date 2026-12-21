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
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

/// «Declarar las retenciones (forma 35)»: para el agente de retencion, la
/// quincena elegida del mes [period] con sus comprobantes y lo retenido, y
/// «Presentar la forma 35» con la hoja de firma compartida ([SignSheet]).
/// Presentada, muestra su estado, planilla y fecha.
///
/// La app no decide nada fiscal: cuantos comprobantes entran, si la quincena
/// se puede presentar o sustituir y por que no, lo dice el core. Se oculta si
/// la cuenta no es agente ([isWithholdingAgentProvider]), si el core todavia
/// no publica el servicio o si la consulta falla (el TXT de arriba sigue).
class Form35DeclarationCard extends ConsumerStatefulWidget {
  /// Crea la tarjeta.
  const Form35DeclarationCard({required this.period, super.key});

  /// El mes del libro que se ve (`AAAAMM`).
  final String period;

  @override
  ConsumerState<Form35DeclarationCard> createState() =>
      _Form35DeclarationCardState();
}

class _Form35DeclarationCardState extends ConsumerState<Form35DeclarationCard> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  Fortnight _fortnight = Fortnight.first;

  Future<void> _present(
    WithholdingDeclarationState state, {
    required bool substitute,
  }) async {
    final notifier = ref.read(
      withholdingDeclarationProvider(state.period, state.fortnight).notifier,
    );
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la forma 35',
      rows: [
        ('Declaración', 'Retenciones de IVA · forma 35'),
        ('Mes', periodName(state.period)),
        ('Quincena', state.fortnight.label),
        ('Tipo', substitute ? 'Sustitutiva' : 'Original'),
        ('Comprobantes', '${state.voucherCount}'),
        ('Total retenido', formatCents(state.withheldCents)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.present(
        voucherCount: state.voucherCount,
        withheldCents: state.withheldCents,
        key: key,
        substitute: substitute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = ref.watch(isWithholdingAgentProvider).value ?? false;
    if (!agent) return const SizedBox.shrink();
    final state = ref
        .watch(withholdingDeclarationProvider(widget.period, _fortnight))
        .value;
    return AppCard(
      key: const Key('form35_declaration_card'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const Text(
            'Declarar las retenciones (forma 35)',
            style: AppTypography.cardTitle,
          ),
          const Text(
            'Se presenta por quincena, con los comprobantes que emitiste.',
            style: AppTypography.cardDescription,
          ),
          SegmentedChoice<Fortnight>(
            options: const [
              (Fortnight.first, '1 al 15'),
              (Fortnight.second, '16 al fin'),
            ],
            selected: _fortnight,
            onSelected: (value) => setState(() => _fortnight = value),
            keyOf: (value) => 'form35_declaration_choice_${value.value}',
          ),
          if (state != null) ..._body(state),
        ],
      ),
    );
  }

  List<Widget> _body(WithholdingDeclarationState state) {
    final declaration = state.declaration;
    return [
      if (state.justPresented)
        const InfoBanner.success(
          key: Key('form35_declaration_presented'),
          title: 'Forma 35 presentada',
          message: 'La firmamos con tu certificado y quedó registrada.',
        ),
      NoteFacts(
        key: const Key('form35_declaration_facts'),
        [
          if (declaration != null) ...[
            ('Estado', declaration.status.label),
            if (declaration.formNumber case final number?)
              ('Planilla Nº', number),
            if (declaration.isSubstitute) ('Tipo', 'Sustitutiva'),
            ('Presentada', formatShortDate(declaration.submittedAt)),
          ],
          ('Comprobantes', '${state.voucherCount}'),
          ('Total retenido', formatCents(state.withheldCents)),
        ],
        strongLast: true,
      ),
      if (declaration == null && !state.canPresent)
        if (state.reason case final reason?)
          InfoBanner.info(
            key: const Key('form35_declaration_reason'),
            title: 'Todavía no se puede presentar',
            message: reason,
          ),
      if (declaration == null && state.canPresent)
        AppButton.primary(
          key: const Key('form35_declaration_present'),
          label: 'Presentar la forma 35',
          icon: LucideIcons.shieldCheck,
          onPressed: () => unawaited(
            _signing.run(() => _present(state, substitute: false)),
          ),
        ),
      if (declaration != null && state.canSubstitute)
        AppButton.secondary(
          key: const Key('form35_declaration_substitute'),
          label: 'Presentar una sustitutiva',
          icon: LucideIcons.shieldCheck,
          onPressed: () =>
              unawaited(_signing.run(() => _present(state, substitute: true))),
        ),
    ];
  }
}
