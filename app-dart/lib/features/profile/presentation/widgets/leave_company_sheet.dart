import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// «Salir de esta empresa» (B-06): la confirmacion de la `FichaEmpresa` del
/// diseño del 21/11 y su aviso.
///
/// La hoja dice que la empresa deja de verse y como volver, con Empresa, RIF
/// y Tu rol. Sigue abierta mientras el servidor responde, sin poder
/// cerrarse, y se cierra con el resultado. Sin motivo: el diseño no lo pide
/// y la API lo hace opcional. Sin biometria, como las demas confirmaciones
/// de la app (revocar un acceso, rechazar una solicitud).
Future<void> confirmLeaveCompany(
  BuildContext context,
  WidgetRef ref,
  LinkedCompanyDetail company,
) async {
  final result = await showAppBottomSheet<Result<LeaveCompanyOutcome>>(
    context,
    title: 'Salir de esta empresa',
    // Mientras espera no se puede cerrar: ni arrastrando ni por la barrera.
    enableDrag: false,
    isDismissible: false,
    footer: _LeaveFooter(company: company),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner.error(
          message:
              'Dejarás de ver esta empresa en la app. Para volver, pide '
              'acceso otra vez con «Vincular otra empresa».',
        ),
        const SizedBox(height: AppSpacing.sm),
        DataList(
          rows: [
            ('Empresa', company.legalName),
            ('RIF', company.rif),
            if (company.role.trim().isNotEmpty) ('Tu rol', company.role),
          ],
        ),
      ],
    ),
  );
  if (result == null || !context.mounted) return;
  switch (result) {
    case Success(value: LeaveCompanyOutcome.left):
      showAppToast(context, 'Saliste de la empresa', text: company.legalName);
    case Success(value: LeaveCompanyOutcome.notLinked):
      showAppToast(
        context,
        'Ya no estabas en esta empresa',
        text: 'La quitamos de tu lista.',
        tone: AppToastTone.info,
      );
    case Success(value: LeaveCompanyOutcome.onlyLegalRepresentative):
      showAppToast(
        context,
        'No puedes salir de la empresa',
        text:
            'Eres su único representante legal. Antes de salir, tiene que '
            'haber otro.',
        tone: AppToastTone.error,
      );
    case Error(:final failure):
      showAppToast(
        context,
        'No se pudo completar',
        text: failure.message,
        tone: AppToastTone.error,
      );
  }
}

/// Los botones de la hoja: apagados mientras el servidor responde.
class _LeaveFooter extends ConsumerStatefulWidget {
  const _LeaveFooter({required this.company});

  final LinkedCompanyDetail company;

  @override
  ConsumerState<_LeaveFooter> createState() => _LeaveFooterState();
}

class _LeaveFooterState extends ConsumerState<_LeaveFooter> {
  bool _busy = false;

  Future<void> _leave() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await ref
        .read(linkedCompaniesProvider.notifier)
        .leave(widget.company);
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.error(
            key: const Key('leave_company_confirm'),
            label: 'Salir de esta empresa',
            isLoading: _busy,
            onPressed: _busy ? null : () => unawaited(_leave()),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(
            key: const Key('leave_company_cancel'),
            label: 'Cancelar',
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
