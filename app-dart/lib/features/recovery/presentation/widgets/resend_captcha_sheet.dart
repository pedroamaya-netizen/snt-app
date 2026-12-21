import 'package:flutter/material.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/recovery_outcome.dart';

/// Pide el captcha antes de mandar otro codigo de «Olvidé mi contraseña» y
/// llama a [send] con lo que se escribio.
///
/// Desde el 2026-11-30 el backend exige un captcha nuevo en cada envio
/// despues del primero correcto de la sesion: el reenvio y el pedido por el
/// otro canal. La hoja sigue abierta mientras el rechazo sea del captcha
/// (no coincide, vencio o ya se uso); cualquier otro desenlace la cierra y se
/// devuelve, para que la pantalla de abajo lo muestre. Cerrarla sin enviar
/// devuelve `null`.
Future<RecoveryOutcome?> showResendCaptchaSheet(
  BuildContext context, {
  required Future<RecoveryOutcome> Function(String captchaCode) send,
}) => showAppBottomSheet<RecoveryOutcome>(
  context,
  title: ResendCaptchaSheet.title,
  child: ResendCaptchaSheet(send: send),
);

/// Cuerpo de [showResendCaptchaSheet]. Publico para los tests.
class ResendCaptchaSheet extends StatefulWidget {
  /// Crea el cuerpo.
  const ResendCaptchaSheet({required this.send, super.key});

  /// Titulo de la hoja.
  static const title = 'Antes de enviar otro código';

  /// Por que se pide el captcha.
  static const message =
      'Por seguridad, escribe el código de verificación de la imagen.';

  /// Se toco «Enviar código» sin escribir nada.
  static const emptyMessage = 'Escribe el código de la imagen.';

  /// Boton «Enviar código».
  static const submitKey = Key('resend_captcha_submit');

  /// Verifica el captcha y manda el codigo.
  final Future<RecoveryOutcome> Function(String captchaCode) send;

  @override
  State<ResendCaptchaSheet> createState() => _ResendCaptchaSheetState();
}

class _ResendCaptchaSheetState extends State<ResendCaptchaSheet> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = ResendCaptchaSheet.emptyMessage);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final outcome = await widget.send(code);
    if (!mounted) return;
    if (outcome case RecoveryStay(
      :final message,
      reason: RecoveryRejection.captcha || RecoveryRejection.captchaRequired,
    )) {
      _controller.clear();
      setState(() {
        _submitting = false;
        _error = message;
      });
      return;
    }
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        ResendCaptchaSheet.message,
        style: AppTypography.cardDescription,
      ),
      const SizedBox(height: AppSpacing.md),
      CaptchaField(
        controller: _controller,
        enabled: !_submitting,
        errorText: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppButton.primary(
        key: ResendCaptchaSheet.submitKey,
        label: 'Enviar código',
        icon: LucideIcons.send,
        isLoading: _submitting,
        onPressed: _submit,
      ),
    ],
  );
}
