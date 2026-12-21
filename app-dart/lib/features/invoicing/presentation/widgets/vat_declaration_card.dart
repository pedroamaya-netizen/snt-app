import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// «Presentar la declaracion de IVA» del mes: debajo de la planilla, dice si
/// el mes ya esta presentado (con su planilla y estado) o deja firmarla y
/// presentarla con la hoja de firma compartida ([SignSheet]).
///
/// La app no decide nada fiscal: si se puede presentar o sustituir, y por
/// que no, lo dice el core. Se oculta si el core todavia no publica el
/// servicio o si la consulta falla (la planilla de arriba sigue a la vista).
class VatDeclarationCard extends ConsumerStatefulWidget {
  /// Crea la tarjeta para la planilla [form].
  const VatDeclarationCard({required this.form, super.key});

  /// La planilla del mes: de aqui sale el total que se firma.
  final Forma99030 form;

  @override
  ConsumerState<VatDeclarationCard> createState() => _VatDeclarationCardState();
}

class _VatDeclarationCardState extends ConsumerState<VatDeclarationCard> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  Future<void> _present({required bool substitute}) async {
    final form = widget.form;
    final notifier = ref.read(vatDeclarationProvider(form.period).notifier);
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: substitute ? 'Firmar la sustitutiva' : 'Firmar la declaración',
      rows: [
        ('Declaración', 'IVA · forma 99030'),
        ('Mes', periodName(form.period)),
        ('Tipo', substitute ? 'Sustitutiva' : 'Original'),
        ('Total a pagar', formatCents(form.totalToPay)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.present(
        amountCents: form.totalToPay,
        key: key,
        substitute: substitute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(vatDeclarationProvider(widget.form.period));
    final state = async.value;
    if (state == null) return const SizedBox.shrink();
    final declaration = state.declaration;
    return Column(
      key: const Key('vat_declaration_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (state.justPresented)
          const InfoBanner.success(
            key: Key('vat_declaration_presented'),
            title: 'Declaración presentada',
            message: 'La firmamos con tu certificado y quedó registrada.',
          ),
        if (declaration != null) ...[
          const Text('Tu declaración', style: AppTypography.tabSectionTitle),
          NoteFacts(
            key: const Key('vat_declaration_facts'),
            [
              ('Estado', declaration.status.label),
              if (declaration.formNumber case final number?)
                ('Planilla Nº', number),
              if (declaration.isSubstitute) ('Tipo', 'Sustitutiva'),
              ('Presentada', formatShortDate(declaration.submittedAt)),
              ('Total a pagar', formatCents(declaration.amountCents)),
            ],
            strongLast: true,
          ),
        ] else if (!state.canPresent)
          if (state.reason case final reason?)
            InfoBanner.info(
              key: const Key('vat_declaration_reason'),
              title: 'Todavía no se puede presentar',
              message: reason,
            ),
        if (declaration == null && state.canPresent)
          AppButton.primary(
            key: const Key('vat_declaration_present'),
            label: 'Presentar la declaración',
            icon: LucideIcons.shieldCheck,
            onPressed: () =>
                unawaited(_signing.run(() => _present(substitute: false))),
          ),
        if (declaration != null && state.canSubstitute)
          AppButton.secondary(
            key: const Key('vat_declaration_substitute'),
            label: 'Presentar una sustitutiva',
            icon: LucideIcons.shieldCheck,
            onPressed: () =>
                unawaited(_signing.run(() => _present(substitute: true))),
          ),
      ],
    );
  }
}
