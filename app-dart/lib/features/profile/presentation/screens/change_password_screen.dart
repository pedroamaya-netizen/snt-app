import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/current_password_lock_banner.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/password_ready_view.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/strong_password_rules.dart';

/// Cambiar clave desde Seguridad, con la clave actual
/// (`PUT /api/user/password`).
///
/// No navega: [onSubmit] cambia la clave y [onDone] decide a donde volver.
/// Las reglas son las del servidor (`StrongPasswordRule`), las mismas de la
/// recuperacion: una clave que se viera aceptada aca la rechazaria.
///
/// Arriba, «Tu usuario es …» ([username]). Al guardar, el formulario se va y
/// la pantalla confirma que la clave nueva sirve en la app y en la web
/// ([PasswordReadyView]); «Continuar» vuelve ([onDone]).
///
/// Con [blockedMessage] no deja cambiar nada: es la sesion cambiada a una
/// empresa, donde el servidor responde 403 porque la clave no es de quien
/// esta operando.
///
/// Con [lockedUntil] —el freno de la clave actual, compartido con la
/// activacion de la biometria— «Guardar clave nueva» se deshabilita y un
/// aviso cuenta lo que falta, en lugar del error del servidor.
class ChangePasswordScreen extends StatefulWidget {
  /// Crea la pantalla.
  const ChangePasswordScreen({
    required this.onSubmit,
    super.key,
    this.onDone,
    this.onBack,
    this.blockedMessage,
    this.username,
    this.lockedUntil,
  });

  /// Cambia la clave. Devuelve `null` si se cambio o el mensaje para mostrar.
  final Future<String?> Function(String current, String next) onSubmit;

  /// «Continuar», tras el cambio.
  final VoidCallback? onDone;

  /// Usuario de la sesion, o `null` si no se conoce.
  final String? username;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Por que no se puede cambiar la clave aqui, o `null` si se puede.
  final String? blockedMessage;

  /// Hasta cuando la clave actual esta frenada por intentos, o `null`.
  final DateTime? lockedUntil;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitting = false;
  bool _saved = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_submitting &&
      widget.lockedUntil == null &&
      _current.text.isNotEmpty &&
      StrongPasswordRule.allSatisfiedBy(_password.text) &&
      _password.text == _confirmation.text;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit(_current.text, _password.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
      _saved = error == null;
      // Un rechazo no deja la clave actual escrita: se vuelve a escribir.
      if (error != null) _current.clear();
    });
    if (_saved) unawaited(HapticFeedback.lightImpact());
  }

  // Cualquier error del servidor tiene que poder descartarse al editar.
  void _edited(String _) => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final blocked = widget.blockedMessage;
    final username = widget.username;
    final lockedUntil = widget.lockedUntil;

    if (_saved) {
      return Scaffold(
        backgroundColor: AppColors.neutral50,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: PasswordReadyView(
                      key: const Key('change_password_saved'),
                      title: 'Tu clave nueva sirve en la app y en la web',
                      username: username,
                      previousStopsWorking: true,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                child: AppButton.primary(
                  key: const Key('change_password_done'),
                  label: 'Continuar',
                  showArrow: true,
                  onPressed: widget.onDone,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InternalScaffold(
      title: 'Cambiar clave',
      onBack: widget.onBack,
      footer: blocked != null
          ? null
          : AppButton.primary(
              key: const Key('change_password_submit'),
              label: 'Guardar clave nueva',
              isLoading: _submitting,
              onPressed: _canSubmit ? _submit : null,
            ),
      children: [
        if (blocked != null)
          InfoBanner.info(
            key: const Key('change_password_blocked'),
            message: blocked,
          )
        else ...[
          if (username != null)
            Text.rich(
              key: const Key('change_password_username'),
              TextSpan(
                text: 'Tu usuario es ',
                children: [
                  TextSpan(
                    text: username,
                    style: AppTypography.passwordReadyUsername,
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              style: AppTypography.taskSubtitle,
            ),
          AppTextField.password(
            key: const Key('change_password_current'),
            label: 'Clave actual',
            hint: 'Tu clave actual',
            prefixIcon: LucideIcons.lock,
            controller: _current,
            enabled: !_submitting,
            textInputAction: TextInputAction.next,
            onChanged: _edited,
          ),
          AppTextField.password(
            key: const Key('change_password_new'),
            label: 'Clave nueva',
            hint: 'De 8 a 16 caracteres',
            prefixIcon: LucideIcons.lock,
            controller: _password,
            enabled: !_submitting,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: _edited,
          ),
          AppTextField.password(
            key: const Key('change_password_confirm'),
            label: 'Repite la clave nueva',
            hint: 'Escríbela de nuevo',
            prefixIcon: LucideIcons.lock,
            controller: _confirmation,
            enabled: !_submitting,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: _edited,
            onSubmitted: (_) => unawaited(_submit()),
          ),
          PasswordRulesChecklist.strong(
            password: _password.text,
            confirmation: _confirmation.text,
          ),
          if (lockedUntil != null)
            CurrentPasswordLockBanner(until: lockedUntil)
          else if (_error case final error?)
            InfoBanner.error(
              key: const Key('change_password_error'),
              message: error,
            ),
        ],
      ],
    );
  }
}
