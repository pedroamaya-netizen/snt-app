import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Desenlace de desvincular el telefono, visto por la hoja.
sealed class UnlinkSheetResult {
  const UnlinkSheetResult();
}

/// El telefono quedo desvinculado aqui y en el backend.
final class UnlinkSheetDone extends UnlinkSheetResult {
  /// Crea el desenlace.
  const UnlinkSheetDone();
}

/// La persona cancelo la confirmacion biometrica.
final class UnlinkSheetCancelled extends UnlinkSheetResult {
  /// Crea el desenlace.
  const UnlinkSheetCancelled();
}

/// No se pudo desvincular; [message] se muestra dentro de la hoja.
final class UnlinkSheetError extends UnlinkSheetResult {
  /// Crea el desenlace.
  const UnlinkSheetError(this.message);

  /// Mensaje de error para la persona.
  final String message;
}

/// «Desvincular este teléfono» de Vercel: confirmacion, biometria (pedida por
/// [unlink]) y sello «Teléfono desvinculado» en la misma hoja.
///
/// Devuelve `true` si el telefono quedo desvinculado.
Future<bool> showUnlinkPhoneSheet(
  BuildContext context, {
  required bool fromLogin,
  required Future<UnlinkSheetResult> Function() unlink,
}) async {
  var completed = false;
  final result = await showAppBottomSheet<bool>(
    context,
    child: _UnlinkPhoneSheet(
      fromLogin: fromLogin,
      unlink: unlink,
      onDone: () => completed = true,
    ),
  );
  return completed || (result ?? false);
}

class _UnlinkPhoneSheet extends StatefulWidget {
  const _UnlinkPhoneSheet({
    required this.fromLogin,
    required this.unlink,
    required this.onDone,
  });

  final bool fromLogin;
  final Future<UnlinkSheetResult> Function() unlink;
  final VoidCallback onDone;

  @override
  State<_UnlinkPhoneSheet> createState() => _UnlinkPhoneSheetState();
}

class _UnlinkPhoneSheetState extends State<_UnlinkPhoneSheet> {
  bool _busy = false;
  bool _done = false;
  String? _error;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.unlink();
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case UnlinkSheetDone():
          _done = true;
          widget.onDone();
        case UnlinkSheetCancelled():
          break;
        case UnlinkSheetError(:final message):
          _error = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: VerifiedSeal(size: 88)),
          const SizedBox(height: AppSpacing.md),
          VerifiedText(
            title: 'Teléfono desvinculado',
            message: widget.fromLogin
                ? 'Se borraron los datos guardados. Para volver a usarlo, '
                      'inicia sesión y vincula este teléfono de nuevo.'
                : 'Se borraron los datos guardados. Puedes activarlos de '
                      'nuevo aquí cuando quieras.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            key: const Key('unlink_done'),
            label: widget.fromLogin ? 'Ir al inicio de sesión' : 'Listo',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Desvincular este teléfono',
          style: AppTypography.sheetTitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Este teléfono deja de mostrar tus accesos rápidos y se borra tu '
          'credencial del RIF guardada. Tu cuenta sigue igual en el SENIAT.',
          style: AppTypography.paragraph,
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InfoBanner.error(message: message),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton.error(
          key: const Key('unlink_confirm'),
          label: 'Desvincular',
          isLoading: _busy,
          onPressed: _busy ? null : () => unawaited(_confirm()),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppButton.ghost(
          key: const Key('unlink_cancel'),
          label: 'Cancelar',
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
