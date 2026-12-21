import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/password_ready_view.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/strong_password_rules.dart';
import 'package:seniat/features/onboarding/domain/entities/username_check.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';

/// Paso 7 del camino "soy nuevo": crear el usuario y la clave (`PasoClave`
/// del prototipo del 12/11).
///
/// Desde el 12/11 el usuario **no es el RIF**: la persona lo elige aca, de 6
/// a 20 letras y numeros, sin su cedula ni su RIF. Cuando cumple las reglas
/// se revisa si esta libre (diseno del 21/11), tras [checkDelay] sin
/// escribir; si no sirve, el error queda bajo el campo con las propuestas del
/// servidor. Es un aviso: decide el cierre. Por eso, si no se pudo revisar,
/// se deja crear, y lo que responda el cierre ([UsernameTakenFeedback],
/// [UsernameInvalidFeedback]) va al mismo lugar.
///
/// La clave sigue las reglas unificadas del backend ([StrongPasswordRule]).
/// Al crear, el titulo se va y la misma pantalla confirma que la clave sirve
/// en la app y en el portal web ([PasswordReadyView]); sigue con
/// «Continuar».
class CreateCredentialsScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CreateCredentialsScreen({
    required this.process,
    required this.onCheckUsername,
    required this.onSubmit,
    required this.onCreated,
    super.key,
    this.documentNumbers = const [],
    this.createdUsername,
    this.onBack,
    this.onGoToLogin,
  });

  /// Punto del proceso "Registro de persona natural".
  final ProcessStep process;

  /// Digitos de la cedula y del RIF de la persona: el usuario no puede
  /// contenerlos.
  final List<String> documentNumbers;

  /// «Continuar» de la clave guardada.
  final VoidCallback onCreated;

  /// Usuario con el que quedo la cuenta, el que confirmo el servidor. Se
  /// muestra al confirmar; `null` mientras no se conozca.
  final String? createdUsername;

  /// Si el usuario sirve, o `null` si no se pudo revisar.
  final Future<UsernameCheck?> Function(String username) onCheckUsername;

  /// Pausa sin escribir antes de revisar el usuario (`pasos.tsx`).
  static const checkDelay = Duration(milliseconds: 600);

  /// Largo minimo y maximo del usuario.
  static const minUsername = 6;

  /// Largo maximo del usuario.
  static const maxUsername = 20;

  /// Crea la cuenta con el usuario y la clave. Devuelve `null` si salio bien
  /// o el aviso a mostrar.
  final Future<IdentityCheckFeedback?> Function(
    String password,
    String username,
  )
  onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Lleva al login a quien ya creo su usuario, por ejemplo si el cierre
  /// salio bien pero la respuesta no llego y reintentar da «ya tiene usuario».
  final VoidCallback? onGoToLogin;

  /// Las reglas del usuario, en el orden del diseno, evaluadas para
  /// [username]. [documentNumbers] son la cedula y el RIF, solo digitos.
  static List<({String label, bool isSatisfied})> usernameRules(
    String username,
    List<String> documentNumbers,
  ) => [
    (
      label: 'De 6 a 20 caracteres',
      isSatisfied:
          username.length >= minUsername && username.length <= maxUsername,
    ),
    (
      label: 'Solo letras y números, sin espacios',
      isSatisfied: RegExp(r'^[a-z0-9]+$').hasMatch(username),
    ),
    (
      label: 'Sin tu cédula ni tu RIF',
      isSatisfied:
          username.isNotEmpty &&
          !documentNumbers.any(
            (number) => number.isNotEmpty && username.contains(number),
          ),
    ),
  ];

  @override
  State<CreateCredentialsScreen> createState() =>
      _CreateCredentialsScreenState();
}

class _CreateCredentialsScreenState extends State<CreateCredentialsScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  bool _isSubmitting = false;
  bool _created = false;
  IdentityCheckFeedback? _feedback;

  /// Lo que el servidor ya dijo de cada usuario: no se vuelve a preguntar,
  /// porque el tope es de 30 consultas por hora.
  final _checks = <String, UsernameCheck>{};

  /// Espera de [CreateCredentialsScreen.checkDelay].
  Timer? _checkTimer;

  /// Usuario que se esta revisando, o `null`.
  String? _checking;

  @override
  void dispose() {
    _checkTimer?.cancel();
    _username.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String get _user => _username.text;

  bool get _usernameReady => CreateCredentialsScreen.usernameRules(
    _user,
    widget.documentNumbers,
  ).every((rule) => rule.isSatisfied);

  bool get _passwordsMatch =>
      _repeat.text.isNotEmpty && _password.text == _repeat.text;

  UsernameCheck? get _check => _usernameReady ? _checks[_user] : null;

  bool get _canSubmit =>
      _usernameReady &&
      _checking == null &&
      _check is! UsernameRejected &&
      StrongPasswordRule.allSatisfiedBy(_password.text) &&
      _passwordsMatch &&
      !_isSubmitting &&
      !_created;

  void _changed(String _) => setState(() => _feedback = null);

  void _usernameChanged(String _) {
    _checkTimer?.cancel();
    final user = _user;
    final check = _usernameReady && !_checks.containsKey(user);
    setState(() {
      _feedback = null;
      _checking = check ? user : null;
    });
    if (check) {
      _checkTimer = Timer(
        CreateCredentialsScreen.checkDelay,
        () => unawaited(_checkUsername(user)),
      );
    }
  }

  Future<void> _checkUsername(String user) async {
    final result = await widget.onCheckUsername(user);
    if (!mounted) return;
    setState(() {
      if (result != null) _checks.putIfAbsent(user, () => result);
      // Una respuesta vieja no termina la revision de lo que se escribio
      // despues; si es de lo que se ve, no hace falta volver a preguntar.
      if (_checking == user) {
        _checking = null;
        _checkTimer?.cancel();
      }
    });
  }

  void _useSuggestion(String suggestion) {
    _username.text = suggestion;
    _usernameChanged(suggestion);
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });
    final feedback = await widget.onSubmit(_password.text, _user);
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      // El cierre decide sobre el usuario: lo que diga va bajo el campo y
      // reemplaza lo que se habia revisado.
      switch (feedback) {
        case UsernameTakenFeedback(:final suggestions):
          _checks[_user] = UsernameRejected(
            UsernameRejection.taken,
            suggestions: suggestions,
          );
        case UsernameInvalidFeedback():
          _checks[_user] = const UsernameRejected(UsernameRejection.invalid);
        case _:
          _feedback = feedback;
          _created = feedback == null;
      }
    });
    if (_created) unawaited(HapticFeedback.lightImpact());
  }

  @override
  Widget build(BuildContext context) {
    final feedback = _feedback;

    // Sin "atras" del sistema: se llega con `go` desde la espera del
    // expediente, y salir de aca por accidente cerraria la app antes de
    // crear la cuenta.
    return PopScope(
      canPop: false,
      child: ProcessScaffold.at(
        widget.process,
        onBack: _created ? null : widget.onBack,
        title: _created ? null : 'Crea tu usuario y tu clave',
        subtitle: _created
            ? null
            : 'Con ellos entras en la app y en el portal web.',
        footer: _created
            ? AppButton.primary(
                key: const Key('credentials_continue'),
                label: 'Continuar',
                showArrow: true,
                onPressed: widget.onCreated,
              )
            : null,
        children: [
          if (_created) ...[
            const SizedBox(height: AppSpacing.xl),
            PasswordReadyView(username: widget.createdUsername),
          ] else ...[
            _usernameSection(),
            AppTextField.password(
              key: const Key('credentials_password_field'),
              label: 'Clave',
              controller: _password,
              enabled: !_isSubmitting,
              hint: 'Escribe tu clave',
              prefixIcon: LucideIcons.lock,
              textInputAction: TextInputAction.next,
              // Se declara como contrasena nueva para que el gestor del
              // sistema ofrezca generarla en vez de autocompletar una vieja.
              autofillHints: const [AutofillHints.newPassword],
              onChanged: _changed,
            ),
            AppTextField.password(
              key: const Key('credentials_repeat_field'),
              label: 'Repite la clave',
              controller: _repeat,
              enabled: !_isSubmitting,
              hint: 'Escríbela de nuevo',
              prefixIcon: LucideIcons.lock,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: _changed,
              onSubmitted: (_) => _submit(),
            ),
            PasswordRulesChecklist.strong(
              password: _password.text,
              confirmation: _repeat.text,
            ),
            if (feedback != null)
              InfoBanner.error(
                key: const Key('credentials_error'),
                message: feedback.message,
              ),
            AppButton.primary(
              key: const Key('create_credentials_submit'),
              label: 'Crear mi cuenta',
              showArrow: true,
              isLoading: _isSubmitting,
              onPressed: _canSubmit ? _submit : null,
            ),
            // Solo como salida de una cuenta ya creada (ACC-08), sin sesion:
            // el diseno no ofrece el login en este paso. Tras otro error,
            // como el correo ocupado, entrar con una cuenta vieja la daria
            // por recien creada (QA, 23/11).
            if (widget.onGoToLogin != null &&
                feedback is AlreadyRegisteredFeedback)
              Center(
                child: AppTextLink(
                  key: const Key('credentials_go_to_login'),
                  label: '¿Ya tienes usuario? Inicia sesión',
                  onPressed: _isSubmitting ? null : widget.onGoToLogin,
                ),
              ),
          ],
        ],
      ),
    );
  }

  /// Usuario: las reglas mientras no se cumplen y despues si esta
  /// disponible. Si no sirve, el error bajo el campo y las propuestas.
  Widget _usernameSection() {
    final rules = CreateCredentialsScreen.usernameRules(
      _user,
      widget.documentNumbers,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        AppTextField(
          key: const Key('credentials_username_field'),
          label: 'Usuario',
          hint: 'Por ejemplo, msalas85',
          prefixIcon: LucideIcons.user,
          controller: _username,
          enabled: !_isSubmitting,
          maxLength: CreateCredentialsScreen.maxUsername,
          autocorrect: false,
          autofillHints: const [AutofillHints.newUsername],
          textInputAction: TextInputAction.next,
          // Como el diseno: en minusculas y sin espacios mientras se escribe.
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
            _LowerCaseFormatter(),
          ],
          errorText: switch (_check) {
            UsernameRejected(:final reason) => _rejectionText(reason),
            _ => null,
          },
          onChanged: _usernameChanged,
        ),
        if (!_usernameReady)
          PasswordRulesChecklist.custom(
            key: const Key('credentials_username_rules'),
            rules: rules,
          )
        else if (_checking != null)
          const _CheckingUsername()
        else
          switch (_check) {
            UsernameFree() => const _UsernameAvailable(),
            UsernameRejected(:final suggestions) when suggestions.isNotEmpty =>
              _Suggestions(
                suggestions: suggestions,
                onPick: _isSubmitting ? null : _useSuggestion,
              ),
            _ => const SizedBox.shrink(),
          },
      ],
    );
  }

  static String _rejectionText(UsernameRejection reason) => switch (reason) {
    UsernameRejection.taken => const UsernameTakenFeedback().message,
    UsernameRejection.invalid => const UsernameInvalidFeedback().message,
    UsernameRejection.containsDocument =>
      'Tu usuario no puede llevar tu cédula. Prueba con otro.',
  };
}

/// Pasa lo escrito a minusculas sin mover el cursor.
class _LowerCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toLowerCase());
}

/// «Revisando si está disponible».
class _CheckingUsername extends StatelessWidget {
  const _CheckingUsername();

  @override
  Widget build(BuildContext context) => Semantics(
    key: const Key('credentials_username_checking'),
    liveRegion: true,
    child: const Row(
      spacing: AppSpacing.xs,
      children: [
        SizedBox.square(
          dimension: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.brand700,
          ),
        ),
        Flexible(
          child: Text(
            'Revisando si está disponible',
            style: AppTypography.cardDescription,
          ),
        ),
      ],
    ),
  );
}

/// «Disponible», en verde.
class _UsernameAvailable extends StatelessWidget {
  const _UsernameAvailable();

  @override
  Widget build(BuildContext context) => Semantics(
    key: const Key('credentials_username_available'),
    liveRegion: true,
    child: Row(
      spacing: AppSpacing.xs,
      children: [
        const AppIcon(
          LucideIcons.circleCheck,
          size: 16,
          color: AppColors.success,
        ),
        Flexible(
          child: Text(
            'Disponible',
            style: AppTypography.cardDescription.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

/// «Prueba con:» y las propuestas, que al tocarlas se escriben en el campo.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.suggestions, required this.onPick});

  final List<String> suggestions;
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) {
    final pick = onPick;
    return Wrap(
      key: const Key('credentials_username_suggestions'),
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Prueba con:', style: AppTypography.cardDescription),
        for (final suggestion in suggestions)
          Material(
            color: AppColors.brand50,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: InkWell(
              key: Key('credentials_suggestion_$suggestion'),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: pick == null ? null : () => pick(suggestion),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      suggestion,
                      style: AppTypography.cardDescription.copyWith(
                        color: AppColors.brand900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
