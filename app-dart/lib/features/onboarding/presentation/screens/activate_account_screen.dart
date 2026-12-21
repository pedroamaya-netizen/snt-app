import 'package:flutter/material.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/task_title.dart';

/// Donde se pinta un error de [ActivateAccountScreen].
enum ActivateErrorField {
  /// Bajo la cedula: el documento esta mal o no sirve.
  cedula,

  /// Bajo el captcha: el codigo esta mal o se pide. Si el campo no esta a
  /// la vista, va al aviso.
  captcha,

  /// En el aviso sobre el boton: lo demas (red, inscripcion en curso...).
  form,
}

/// Un error de la cedula de «Activa tu cuenta», con el lugar donde se pinta.
@immutable
class ActivateAccountError {
  /// Crea el error. Sin [field], va al aviso.
  const ActivateAccountError(
    this.message, {
    this.field = ActivateErrorField.form,
  });

  /// Texto para mostrar.
  final String message;

  /// Donde se pinta.
  final ActivateErrorField field;
}

/// «Activa tu cuenta»: la entrada a la activacion, con un solo dato, la
/// cedula (diseno del 26/11, `activar` de `grupos/activar.tsx`).
///
/// Reemplaza a «¿Cómo has usado el SENIAT hasta hoy?»: la persona ya no se
/// clasifica sola. Escribe su cedula y el router decide si reactiva la cuenta
/// que tenia en el portal o crea una nueva. Nada del caso se muestra aqui:
/// el usuario y las empresas salen despues del rostro.
///
/// No navega sola: entrega la cedula a [onContinue] y pinta el error que le
/// devuelvan.
class ActivateAccountScreen extends StatefulWidget {
  /// Crea la pantalla.
  const ActivateAccountScreen({
    required this.requiresCaptcha,
    required this.onContinue,
    required this.onSignIn,
    this.onBack,
    super.key,
  });

  /// `true` si el backend pidio el captcha (captcha por riesgo).
  final bool requiresCaptcha;

  /// Recibe la letra (`V` o `E`), el numero y el captcha en mayusculas (vacio
  /// si no se pidio). Devuelve el error a mostrar, con su lugar, o `null`
  /// si siguio.
  final Future<ActivateAccountError?> Function(
    String letter,
    String number,
    String captcha,
  )
  onContinue;

  /// «Inicia sesión», para quien ya activo su cuenta en la app.
  final VoidCallback onSignIn;

  /// Flecha de volver.
  final VoidCallback? onBack;

  /// Menos digitos que estos no es una cedula completa.
  static const minDigits = 6;

  @override
  State<ActivateAccountScreen> createState() => _ActivateAccountScreenState();
}

class _ActivateAccountScreenState extends State<ActivateAccountScreen> {
  final _number = TextEditingController();
  final _captcha = TextEditingController();
  final _captchaFocus = FocusNode();
  String _letter = 'V';
  bool _searching = false;
  ActivateAccountError? _error;

  @override
  void initState() {
    super.initState();
    _number.addListener(_refresh);
    _captcha.addListener(_refresh);
  }

  @override
  void didUpdateWidget(ActivateAccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requiresCaptcha && !oldWidget.requiresCaptcha) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _captchaFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _number.dispose();
    _captcha.dispose();
    _captchaFocus.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _canContinue =>
      !_searching &&
      _number.text.length >= ActivateAccountScreen.minDigits &&
      (!widget.requiresCaptcha || _captcha.text.trim().length == 6);

  Future<void> _continue() async {
    if (!_canContinue) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    // Antes del `await`: la respuesta puede encender el captcha.
    final withCaptcha = widget.requiresCaptcha;
    final error = await widget.onContinue(
      _letter,
      _number.text,
      withCaptcha ? _captcha.text.trim().toUpperCase() : '',
    );
    if (!mounted) return;
    setState(() {
      _searching = false;
      _error = error;
      // Cada intento gasta el desafio: el codigo escrito ya no sirve.
      _captcha.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_searching) {
      return const Scaffold(
        backgroundColor: AppColors.neutral50,
        body: Center(
          child: SeniatLoadingView(
            key: Key('activate_searching'),
            title: 'Buscando tu cuenta',
            message: 'Un momento, por favor.',
          ),
        ),
      );
    }
    final error = _error;
    final cedulaError = error?.field == ActivateErrorField.cedula
        ? error?.message
        : null;
    // El del captcha va bajo su campo solo si esta a la vista.
    final captchaError =
        error?.field == ActivateErrorField.captcha && widget.requiresCaptcha
        ? error?.message
        : null;
    final bannerError =
        error == null || cedulaError != null || captchaError != null
        ? null
        : error.message;
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        bottom: false,
        // El enlace de «Inicia sesión» va abajo, sobre la barra, como la
        // `ayuda` del diseno; si el contenido no cabe, baja con el scroll.
        // Solo el enlace va en el relleno: medir el resto pediria la altura
        // intrinseca del captcha, que no la tiene.
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    TaskTitle(
                      title: 'Activa tu cuenta',
                      subtitle:
                          'Escribe tu cédula. Con ella encontramos tu '
                          'cuenta y te llevamos al paso que te toca.',
                      onBack: widget.onBack,
                    ),
                    DocumentNumberField(
                      key: const Key('activate_cedula'),
                      numberKey: const Key('activate_number'),
                      label: 'Cédula de identidad',
                      type: _letter,
                      onTypeChanged: (letter) => setState(() {
                        _letter = letter;
                        _error = null;
                      }),
                      controller: _number,
                      types: const ['V', 'E'],
                      maxLength: 8,
                      enabled: !_searching,
                      errorText: cedulaError,
                      helperText:
                          'Si tienes empresa, también empiezas aquí, con tu '
                          'cédula.',
                      onChanged: (_) => setState(() => _error = null),
                      textInputAction: widget.requiresCaptcha
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: (_) => _continue(),
                    ),
                    if (widget.requiresCaptcha)
                      CaptchaField(
                        controller: _captcha,
                        focusNode: _captchaFocus,
                        enabled: !_searching,
                        errorText: captchaError,
                        onChanged: (_) => setState(() => _error = null),
                        onSubmitted: (_) => _continue(),
                      ),
                    if (bannerError != null)
                      InfoBanner.error(
                        key: const Key('activate_error'),
                        message: bannerError,
                      ),
                    const GroupedList(
                      rows: [
                        ListRow(
                          icon: LucideIcons.userRound,
                          title: 'Si ya tenías usuario en el portal',
                          description: 'Lo conservas y creas tu clave nueva.',
                        ),
                        ListRow(
                          icon: LucideIcons.keyRound,
                          title: 'Si es tu primera vez',
                          description: 'Creas tu usuario y tu clave.',
                        ),
                        ListRow(
                          icon: LucideIcons.building2,
                          title: 'Si eres accionista o representante',
                          description:
                              'Tus empresas aparecen vinculadas a tu cuenta.',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _SignIn(onSignIn: widget.onSignIn),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        children: [
          AppButton.primary(
            key: const Key('activate_continue'),
            label: 'Continuar',
            showArrow: true,
            onPressed: _canContinue ? _continue : null,
          ),
        ],
      ),
    );
  }
}

/// «¿Ya activaste tu cuenta en SeniatApp? Inicia sesión».
class _SignIn extends StatelessWidget {
  const _SignIn({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          '¿Ya activaste tu cuenta en SeniatApp?',
          style: AppTypography.linkPrompt,
          textAlign: TextAlign.center,
        ),
        AppTextLink(
          key: const Key('activate_sign_in'),
          label: 'Inicia sesión',
          onPressed: onSignIn,
        ),
      ],
    );
  }
}
