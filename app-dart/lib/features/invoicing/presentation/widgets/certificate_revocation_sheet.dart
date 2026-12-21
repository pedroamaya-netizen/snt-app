import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revocation_flow.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';

/// Pide la revocacion de los dos certificados: elige el motivo del catalogo
/// del ente certificador y confirma.
///
/// Devuelve el resultado del flujo, o `null` si la persona cerro la hoja sin
/// confirmar.
Future<Result<RevocationAttempt>?> showCertificateRevocationSheet(
  BuildContext context, {
  required CertificateRevocationFlow flow,
  required CertificateEnrollment enrollment,
}) => showAppBottomSheet<Result<RevocationAttempt>>(
  context,
  title: 'Revocar el certificado',
  enableDrag: false,
  isDismissible: false,
  child: _RevocationSheet(flow: flow, enrollment: enrollment),
);

class _RevocationSheet extends StatefulWidget {
  const _RevocationSheet({required this.flow, required this.enrollment});

  final CertificateRevocationFlow flow;
  final CertificateEnrollment enrollment;

  @override
  State<_RevocationSheet> createState() => _RevocationSheetState();
}

class _RevocationSheetState extends State<_RevocationSheet> {
  List<RevocationReason>? _reasons;
  String? _loadError;
  RevocationReason? _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final result = await widget.flow.reasons(widget.enrollment);
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Success(:final value):
          _reasons = value;
          _loadError = null;
        case Error(:final failure):
          _loadError = failure.message;
      }
    });
  }

  Future<void> _confirm() async {
    final reason = _selected;
    if (reason == null || _busy) return;
    setState(() => _busy = true);
    final result = await widget.flow.revoke(widget.enrollment, reason);
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final reasons = _reasons;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const Text(
          'Se revoca tu certificado de facturación. No se puede deshacer y, '
          'mientras el ente certificador la procesa, no podrás firmar.',
          key: Key('certificate_revocation_warning'),
          style: AppTypography.paragraph,
        ),
        if (_loadError case final error?) ...[
          InfoBanner.error(
            key: const Key('certificate_revocation_load_error'),
            message: error,
          ),
          AppButton.secondary(
            key: const Key('certificate_revocation_reload'),
            label: 'Reintentar',
            onPressed: () {
              setState(() => _loadError = null);
              unawaited(_load());
            },
          ),
        ] else if (reasons == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          const Text('¿Por qué la pides?', style: AppTypography.sectionTitle),
          for (final reason in reasons)
            ChoiceRadioCard(
              key: Key('certificate_revocation_reason_${reason.code}'),
              title: reason.label,
              selected: _selected?.code == reason.code,
              enabled: !_busy,
              onTap: () => setState(() => _selected = reason),
            ),
          AppButton.error(
            key: const Key('certificate_revocation_confirm'),
            label: 'Revocar el certificado',
            isLoading: _busy,
            onPressed: _selected == null || _busy
                ? null
                : () => unawaited(_confirm()),
          ),
        ],
        AppButton.secondary(
          key: const Key('certificate_revocation_cancel'),
          label: 'Volver',
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
