import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Pide confirmar y cancela [request] (`relationship-requests/me/{id}/cancel`).
///
/// Vive en `core` porque la abren dos features: Solicitudes, en Perfil, y el
/// estado de la solicitud del Inicio. Un fallo se queda en la hoja, con el
/// texto del servidor, para reintentar; el aviso emergente es solo para lo
/// que termino. Devuelve `true` si la solicitud ya no esta pendiente
/// (cancelada, o la empresa la respondio antes), para que quien la abrio
/// salga de una pantalla que ya no tiene sentido.
Future<bool> showCancelPendingRequestSheet(
  BuildContext context,
  WidgetRef ref,
  PendingCompanyRequest request,
) async {
  final done = await showAppBottomSheet<bool>(
    context,
    title: '¿Cancelar esta solicitud?',
    footer: _CancelFooter(
      onConfirm: () =>
          ref.read(pendingCompanyRequestsProvider.notifier).cancel(request),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DataList(
          rows: [
            if (request.legalName case final name?) ('Empresa', name),
            ('RIF', request.rif),
            ('Rol solicitado', request.role),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'La empresa ya no verá tu solicitud. Si cambias de opinión, puedes '
          'pedir el acceso de nuevo.',
          style: AppTypography.cardDescription,
        ),
      ],
    ),
  );
  return done ?? false;
}

/// Botones de la hoja y el error del ultimo intento.
class _CancelFooter extends StatefulWidget {
  const _CancelFooter({required this.onConfirm});

  final Future<Result<CancelRequestOutcome>> Function() onConfirm;

  @override
  State<_CancelFooter> createState() => _CancelFooterState();
}

class _CancelFooterState extends State<_CancelFooter> {
  bool _sending = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await widget.onConfirm();
    if (!mounted) return;
    switch (result) {
      // El aviso antes de cerrar: vive en el `Overlay` raiz y sobrevive a la
      // hoja, pero despues de cerrarla este `context` ya no sirve.
      case Success(value: RequestCancelled()):
        showAppToast(
          context,
          'Solicitud cancelada',
          text: 'La empresa ya no la verá.',
        );
        Navigator.of(context).pop(true);
      case Success(value: RequestNoLongerPending()):
        showAppToast(
          context,
          'Tu solicitud ya no está pendiente',
          text: 'La empresa la respondió antes.',
        );
        Navigator.of(context).pop(true);
      case Error(:final failure):
        setState(() {
          _sending = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error case final message?) ...[
          InfoBanner.error(
            key: const Key('cancel_request_error'),
            message: message,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppButton.error(
          key: const Key('cancel_request_confirm'),
          label: 'Cancelar solicitud',
          isLoading: _sending,
          onPressed: _sending ? null : _confirm,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppButton.secondary(
          key: const Key('cancel_request_back'),
          label: 'Volver',
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
