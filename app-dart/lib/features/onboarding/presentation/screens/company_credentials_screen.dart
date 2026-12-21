import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Usuario y clave del portal de la empresa, para identificarla sin abrir
/// sesion (camino A). Desde el 12/11 ningun ingreso usa el RIF: siempre
/// usuario y clave.
///
/// No es el login: no hay captcha ni JWT, y quien entra todavia no dice
/// quien es. Con [fixedUsername] pide solo la clave, que es lo que hace falta
/// cuando la identificacion de la empresa vencio a mitad del recorrido, o
/// para activarla despues de entrar con su usuario en el login
/// ([toActivate]).
///
/// «¿Olvidaste la clave de la empresa?» ([onForgotPassword]) abre la
/// recuperacion de su clave; al volver, el usuario escrito se conserva y la
/// clave se vacia.
class CompanyCredentialsScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyCredentialsScreen({
    required this.process,
    required this.onSubmit,
    super.key,
    this.fixedUsername,
    this.toActivate = false,
    this.onBack,
    this.onForgotPassword,
  });

  /// Paso del proceso empresarial que muestra el encabezado.
  final ProcessStep process;

  /// Identifica la empresa. Devuelve el mensaje a mostrar si falla, o `null`
  /// si salio bien (el router ya navego).
  final Future<String?> Function(String username, String password) onSubmit;

  /// Usuario ya conocido: la pantalla solo pide la clave.
  final String? fixedUsername;

  /// `true` si la clave se pide para activar la empresa, y no porque vencio
  /// su identificacion. Solo cambia el texto; requiere [fixedUsername].
  final bool toActivate;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Recupera la clave de la empresa. Devuelve algo no nulo si la cambio, o
  /// `null` si la persona volvio sin hacerlo.
  final Future<String?> Function()? onForgotPassword;

  @override
  State<CompanyCredentialsScreen> createState() =>
      _CompanyCredentialsScreenState();
}

class _CompanyCredentialsScreenState extends State<CompanyCredentialsScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// El usuario de la empresa, sin espacios en los extremos y con su caja: el
  /// backend lo compara exacto.
  String get _usernameValue => widget.fixedUsername ?? _username.text.trim();

  bool get _canSubmit =>
      !_submitting &&
      (widget.fixedUsername?.isNotEmpty ?? _username.text.trim().isNotEmpty) &&
      _password.text.isNotEmpty;

  Future<void> _forgotPassword() async {
    final changed = await widget.onForgotPassword?.call();
    if (changed == null || !mounted) return;
    // La recuperacion devuelve el RIF, que ya no sirve para entrar: el
    // usuario escrito se queda y solo falta la clave nueva.
    setState(() {
      _password.clear();
      _error = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final message = await widget.onSubmit(_usernameValue, _password.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = message;
      // Una clave rechazada no se reusa: se escribe de nuevo.
      if (message != null) _password.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.fixedUsername;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: switch ((fixed, widget.toActivate)) {
        (null, _) => 'Acceso empresarial',
        (_, true) => 'Activa la empresa',
        (_, false) => 'Vuelve a ingresar la clave',
      },
      subtitle: switch ((fixed, widget.toActivate)) {
        (null, _) =>
          'Ingresa con el usuario y la clave de la empresa en el SENIAT.',
        (_, true) =>
          'La empresa todavía no está activa en SeniatApp. Para activarla, '
              'ingresa otra vez la clave de $fixed.',
        (_, false) =>
          'Pasó demasiado tiempo. Ingresa otra vez la clave de $fixed '
              'para seguir donde estabas.',
      },
      children: [
        if (fixed == null) ...[
          const InfoBanner.warning(
            title: 'Acceso transitorio',
            message:
                'Luego deberás indicar qué persona autorizada usa esta '
                'cuenta, para dejar trazabilidad.',
          ),
          AppTextField(
            key: const Key('company_access_username'),
            label: 'Usuario de la empresa',
            hint: 'Usuario de la empresa',
            prefixIcon: LucideIcons.user,
            controller: _username,
            maxLength: 60,
            autocorrect: false,
            autofillHints: const [AutofillHints.username],
            enabled: !_submitting,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() => _error = null),
          ),
        ],
        AppTextField.password(
          key: const Key('company_access_password'),
          label: 'Clave',
          hint: 'Clave de la empresa',
          prefixIcon: LucideIcons.lock,
          controller: _password,
          enabled: !_submitting,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) {
            if (_canSubmit) unawaited(_submit());
          },
        ),
        if (fixed == null && widget.onForgotPassword != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppTextLink(
              key: const Key('company_access_forgot_password'),
              label: '¿Olvidaste la clave de la empresa?',
              onPressed: _submitting ? null : _forgotPassword,
            ),
          ),
        if (_error case final message?) ...[
          InfoBanner.error(message: message),
        ],
        AppButton.primary(
          key: const Key('company_access_submit'),
          label: fixed == null ? 'Acceder' : 'Continuar',
          showArrow: true,
          isLoading: _submitting,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
