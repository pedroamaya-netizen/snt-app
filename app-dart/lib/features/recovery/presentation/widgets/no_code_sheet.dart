import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// «¿No te llegó el código?» de «Olvidé mi contraseña».
///
/// Desde el 2026-12-04 el backend responde igual exista o no el usuario: a
/// quien escribio mal el suyo le abre una sesion senuelo con destinos
/// inventados, y el envio responde `200` sin mandar nada. La app no puede
/// saber si el codigo salio, asi que ofrece las salidas que pide backend:
/// reenviar (en la pantalla, que conoce la espera) y el canal asistido.
///
/// Con [onRecoverData] ofrece tambien «Recuperar mis datos», que valida con
/// la cedula y el rostro y actualiza el correo y el telefono. Cada boton
/// cierra la hoja antes de seguir.
Future<void> showNoCodeSheet(
  BuildContext context, {
  required VoidCallback onAssistedChannel,
  VoidCallback? onRecoverData,
}) => showAppBottomSheet<void>(
  context,
  title: NoCodeSheet.title,
  child: NoCodeSheet(
    onAssistedChannel: onAssistedChannel,
    onRecoverData: onRecoverData,
  ),
);

/// Cuerpo de [showNoCodeSheet]. Publico para los tests.
class NoCodeSheet extends StatelessWidget {
  /// Crea el cuerpo.
  const NoCodeSheet({
    required this.onAssistedChannel,
    this.onRecoverData,
    super.key,
  });

  /// Titulo de la hoja.
  static const title = '¿No te llegó el código?';

  /// Lo primero que conviene revisar.
  static const checkMessage =
      'Puede tardar unos minutos. Revisa la carpeta de spam y que el usuario '
      'esté bien escrito. Después pide otro con «Reenviar código».';

  /// Antes de «Recuperar mis datos».
  static const lostContactsMessage =
      '¿Ya no tienes ese correo ni ese teléfono?';

  /// Antes del canal asistido.
  static const assistedMessage =
      'Si sigue sin llegar, el SENIAT te atiende por el canal asistido.';

  /// Boton «Recuperar mis datos».
  static const recoverDataKey = Key('no_code_recover_data');

  /// Boton del canal asistido.
  static const assistedKey = Key('no_code_assisted');

  /// Lleva al fin «Dirígete al canal asistido».
  final VoidCallback onAssistedChannel;

  /// Abre «Recuperar mis datos», o `null` si no corresponde (una empresa, o
  /// el cambio de clave con la sesion abierta).
  final VoidCallback? onRecoverData;

  @override
  Widget build(BuildContext context) {
    final onRecoverData = this.onRecoverData;
    void closeThen(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(checkMessage, style: AppTypography.cardDescription),
        if (onRecoverData != null) ...[
          const SizedBox(height: AppSpacing.lg),
          const Text(lostContactsMessage, style: AppTypography.cardDescription),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: recoverDataKey,
            label: 'Recuperar mis datos',
            onPressed: () => closeThen(onRecoverData),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const Text(assistedMessage, style: AppTypography.cardDescription),
        const SizedBox(height: AppSpacing.sm),
        AppButton.secondary(
          key: assistedKey,
          label: 'Ir al canal asistido',
          onPressed: () => closeThen(onAssistedChannel),
        ),
      ],
    );
  }
}
