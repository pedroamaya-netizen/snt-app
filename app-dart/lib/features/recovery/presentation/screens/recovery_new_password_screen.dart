import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/password_ready_view.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/strong_password_rules.dart';
import 'package:seniat/features/recovery/presentation/widgets/recovery_scaffold.dart';

/// Clave nueva de las dos recuperaciones.
///
/// Las reglas son las del servidor (`StrongPasswordRule`), no las del Figma:
/// una clave que se viera aceptada aca la rechazaria.
///
/// "Aceptar" espera a que se cumplan todas y a que la confirmacion coincida.
///
/// Con [username], arriba va el usuario de siempre de quien ya tenia cuenta
/// («Es el mismo de siempre.»): solo crea la clave. Con [onSaved]
/// el titulo se va y la misma pantalla confirma que la clave sirve en la app
/// y en el portal web ([PasswordReadyView]); sigue con «Continuar».
class RecoveryNewPasswordScreen extends StatefulWidget {
  /// Crea la pantalla.
  const RecoveryNewPasswordScreen({
    required this.onSubmit,
    super.key,
    this.username,
    this.title = 'Crea tu nueva clave',
    this.subtitle,
    this.passwordLabel = 'Nueva clave',
    this.actionLabel = 'Aceptar',
    this.previousStopsWorking = true,
    this.onSaved,
    this.onBack,
    this.process,
  });

  /// Usuario de siempre de quien recupera, o `null` para no mostrarlo.
  final String? username;

  /// Titulo de la tarea.
  final String title;

  /// Bajada. Por defecto, la del usuario y la clave.
  final String? subtitle;

  /// Etiqueta del primer campo.
  final String passwordLabel;

  /// Texto del boton.
  final String actionLabel;

  /// Con [onSaved], suma «Desde ahora entras con esta clave en la app y en el
  /// portal web.» a la confirmacion.
  final bool previousStopsWorking;

  /// Fija la clave. Devuelve `null` si se cambio o el mensaje para mostrar.
  final Future<String?> Function(String password) onSubmit;

  /// «Continuar» de la confirmacion. Sin el, navega [onSubmit].
  final VoidCallback? onSaved;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Paso del proceso. Lo arma el router segun el flujo.
  final ProcessStep? process;

  @override
  State<RecoveryNewPasswordScreen> createState() =>
      _RecoveryNewPasswordScreenState();
}

class _RecoveryNewPasswordScreenState extends State<RecoveryNewPasswordScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitting = false;
  bool _saved = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  bool get _matches =>
      _password.text.isNotEmpty && _password.text == _confirmation.text;

  bool get _canSubmit =>
      !_submitting &&
      StrongPasswordRule.allSatisfiedBy(_password.text) &&
      _matches;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit(_password.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
      _saved = error == null && widget.onSaved != null;
    });
    if (_saved) unawaited(HapticFeedback.lightImpact());
  }

  void _edited(String _) => setState(() => _error = null);

  ProcessStep get _process =>
      widget.process ??
      const ProcessStep(name: 'Recuperación de acceso', step: 4, total: 4);

  @override
  Widget build(BuildContext context) {
    final username = widget.username;

    if (_saved) {
      // Resultado: no se vuelve al formulario de una clave ya guardada.
      return PopScope(
        canPop: false,
        child: ProcessScaffold.at(
          _process,
          footer: AppButton.primary(
            key: const Key('recovery_password_continue'),
            label: 'Continuar',
            showArrow: true,
            onPressed: widget.onSaved,
          ),
          children: [
            const SizedBox(height: AppSpacing.xl),
            PasswordReadyView(
              key: const Key('recovery_password_saved'),
              username: username,
              previousStopsWorking: widget.previousStopsWorking,
            ),
          ],
        ),
      );
    }

    return RecoveryScaffold(
      process: _process,
      title: widget.title,
      subtitle:
          widget.subtitle ??
          'La usarás con tu usuario en la app y en el portal web.',
      onBack: widget.onBack,
      action: AppButton.primary(
        key: const Key('recovery_password_submit'),
        label: widget.actionLabel,
        showArrow: true,
        isLoading: _submitting,
        onPressed: _canSubmit ? _submit : null,
      ),
      children: [
        if (username != null)
          CredentialCard(
            key: const Key('recovery_username_card'),
            value: username,
            label: 'Tu usuario',
            note: 'Es el mismo de siempre.',
          ),
        AppTextField.password(
          key: const Key('recovery_new_password'),
          label: widget.passwordLabel,
          hint: 'Escribe tu clave',
          prefixIcon: LucideIcons.lock,
          controller: _password,
          enabled: !_submitting,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: _edited,
        ),
        AppTextField.password(
          key: const Key('recovery_confirm_password'),
          label: 'Repite la clave',
          hint: 'Escríbela de nuevo',
          prefixIcon: LucideIcons.lock,
          controller: _confirmation,
          enabled: !_submitting,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: _edited,
          onSubmitted: (_) => _submit(),
        ),
        PasswordRulesChecklist.strong(
          password: _password.text,
          confirmation: _confirmation.text,
        ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('recovery_password_error'),
            message: error,
          ),
      ],
    );
  }
}
