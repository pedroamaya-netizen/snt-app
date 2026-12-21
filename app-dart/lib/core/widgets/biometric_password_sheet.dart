import 'package:flutter/material.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';

/// Pide la clave para activar la biometria y llama a [enroll] con ella.
///
/// Sigue abierta mientras la clave sea incorrecta
/// (`USER_INCORRECT_PASSWORD`), con un texto propio que avisa del freno de
/// 3 intentos ([CurrentPasswordLockCodes.wrongPasswordMessage]); cualquier
/// otro desenlace la cierra y se devuelve. El 429 del freno tambien la
/// cierra: la pantalla de abajo muestra la cuenta regresiva. Cerrarla sin
/// activar es [BiometricEnrollCancelled].
///
/// La clave vive solo en el campo de la hoja: no se guarda en ningun lado.
/// La usan Perfil y el paso de biometria de la reactivacion.
Future<BiometricEnrollOutcome> showBiometricPasswordSheet(
  BuildContext context, {
  required Future<BiometricEnrollOutcome> Function(String password) enroll,
}) async {
  final outcome = await showAppBottomSheet<BiometricEnrollOutcome>(
    context,
    title: BiometricPasswordSheet.title,
    child: BiometricPasswordSheet(enroll: enroll),
  );
  return outcome ?? const BiometricEnrollCancelled();
}

/// Cuerpo de [showBiometricPasswordSheet]. Publico para los tests.
class BiometricPasswordSheet extends StatefulWidget {
  /// Crea el cuerpo.
  const BiometricPasswordSheet({required this.enroll, super.key});

  /// Titulo de la hoja.
  static const title = 'Confirma tu clave';

  /// Por que se pide la clave.
  static const message =
      'Para activar la biometría en este teléfono, escribe tu clave de '
      'SeniatApp.';

  /// Campo de la clave.
  static const passwordKey = Key('biometric_password_field');

  /// Boton «Activar».
  static const submitKey = Key('biometric_password_submit');

  /// Registra el equipo con la clave escrita.
  final Future<BiometricEnrollOutcome> Function(String password) enroll;

  @override
  State<BiometricPasswordSheet> createState() => _BiometricPasswordSheetState();
}

class _BiometricPasswordSheetState extends State<BiometricPasswordSheet> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _controller.text;
    if (password.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final outcome = await widget.enroll(password);
    if (!mounted) return;
    if (outcome case BiometricEnrollRejected(:final failure)
        when failure.code == BiometricErrors.wrongPassword) {
      _controller.clear();
      setState(() {
        _submitting = false;
        _error = CurrentPasswordLockCodes.wrongPasswordMessage;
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
        BiometricPasswordSheet.message,
        style: AppTypography.cardDescription,
      ),
      const SizedBox(height: AppSpacing.md),
      AppTextField.password(
        key: BiometricPasswordSheet.passwordKey,
        label: 'Clave',
        controller: _controller,
        errorText: _error,
        enabled: !_submitting,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppButton.primary(
        key: BiometricPasswordSheet.submitKey,
        label: 'Activar',
        icon: LucideIcons.fingerprint,
        isLoading: _submitting,
        onPressed: _submit,
      ),
    ],
  );
}
