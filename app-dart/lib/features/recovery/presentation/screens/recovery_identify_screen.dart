import 'package:flutter/material.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/presentation/widgets/recovery_scaffold.dart';

/// Primer paso de «Olvidé mi contraseña»: usuario y, si el backend lo pidio,
/// captcha («Identificación» en el prototipo del 12/11). El captcha no esta en
/// el diseno: desde el captcha por riesgo (2026-11-23) `identify` lo pide
/// despues de dos intentos fallidos, y la ruta lo indica con [showCaptcha].
///
/// Desde el 12/11 se identifica con el **usuario del SENIAT**, nunca con el
/// RIF: quien no lo recuerda va a «Recuperar mis datos» ([onRecoverData]).
/// Viaja sin espacios en los extremos y con su caja.
///
/// No sabe que pasa al buscar: lo decide [onSubmit], que devuelve `null` si
/// avanzo o el mensaje para mostrar.
///
/// Con [lockedUsername] el usuario llega escrito y no se puede cambiar: es el
/// cambio de clave con la sesion abierta, donde a lo sumo falta el captcha.
///
/// La clave de la empresa usa la misma pantalla con su usuario y los textos de
/// `RecuperarClaveEmpresa`: [heading], [subtitle], [usernameLabel] y
/// [footer].
class RecoveryIdentifyScreen extends StatefulWidget {
  /// Crea la pantalla.
  const RecoveryIdentifyScreen({
    required this.title,
    required this.onSubmit,
    super.key,
    this.onBack,
    this.lockedUsername,
    this.process,
    this.onRecoverData,
    this.heading = 'Identificación',
    this.subtitle,
    this.usernameLabel = 'Usuario',
    this.footer,
    this.showCaptcha = false,
  });

  /// Titulo del encabezado: el del enlace por el que se entro.
  final String title;

  /// Busca la cuenta. Recibe el usuario sin espacios en los extremos y el
  /// codigo del captcha en mayusculas (vacio sin [showCaptcha]).
  final Future<String?> Function(String username, String captchaCode) onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Usuario fijo de quien inicio sesion, o `null` para escribirlo.
  final String? lockedUsername;

  /// Paso del proceso. Por defecto, el primero de [title].
  final ProcessStep? process;

  /// «Recuperar mis datos», para quien no recuerda su usuario. Sin el, el
  /// enlace no aparece.
  final VoidCallback? onRecoverData;

  /// Titulo de la tarea.
  final String heading;

  /// Bajada. Por defecto, la de la persona natural.
  final String? subtitle;

  /// Etiqueta y marcador del campo del usuario.
  final String usernameLabel;

  /// Lo que va debajo del boton. Reemplaza al enlace de [onRecoverData].
  final Widget? footer;

  /// Si el backend pidio el captcha para el proximo intento (`CaptchaGate`).
  /// Al encenderse, el campo aparece bajo el usuario y se lleva el foco.
  final bool showCaptcha;

  @override
  State<RecoveryIdentifyScreen> createState() => _RecoveryIdentifyScreenState();
}

class _RecoveryIdentifyScreenState extends State<RecoveryIdentifyScreen> {
  late final _username = TextEditingController(
    text: widget.lockedUsername ?? '',
  );
  final _captcha = TextEditingController();

  /// Foco del captcha, para llevarlo ahi cuando aparece.
  final _captchaFocus = FocusNode();
  bool _submitting = false;
  String? _error;

  bool get _locked => widget.lockedUsername != null;

  @override
  void initState() {
    super.initState();
    for (final controller in [_username, _captcha]) {
      controller.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void didUpdateWidget(RecoveryIdentifyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showCaptcha && !oldWidget.showCaptcha) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _captchaFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _captcha.dispose();
    _captchaFocus.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_submitting &&
      _username.text.trim().isNotEmpty &&
      (!widget.showCaptcha || _captcha.text.trim().length == 6);

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit(
      _username.text.trim(),
      _captcha.text.trim().toUpperCase(),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
      // El captcha se consume en cada intento: el codigo escrito ya no sirve.
      _captcha.clear();
    });
  }

  void _edited(String _) => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    return RecoveryScaffold(
      process:
          widget.process ?? ProcessStep(name: widget.title, step: 1, total: 4),
      title: widget.heading,
      subtitle:
          widget.subtitle ??
          (_locked
              ? (widget.showCaptcha
                    ? 'Escribe el código de verificación para continuar.'
                    : 'Te enviaremos un código para crear una clave nueva.')
              : 'Ingresa tu usuario del SENIAT. Te enviaremos un código '
                    'para crear una clave nueva.'),
      onBack: widget.onBack,
      action: AppButton.primary(
        key: const Key('recovery_search_button'),
        label: 'Buscar',
        showArrow: true,
        isLoading: _submitting,
        onPressed: _canSubmit ? _submit : null,
      ),
      footer: widget.footer != null || widget.onRecoverData == null
          ? widget.footer
          : Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '¿No recuerdas tu usuario?',
                  textAlign: TextAlign.center,
                  style: AppTypography.cardDescription,
                ),
                AppTextLink(
                  key: const Key('recovery_recover_data'),
                  label: 'Recuperar mis datos',
                  onPressed: _submitting ? null : widget.onRecoverData,
                ),
              ],
            ),
      children: [
        AppTextField(
          key: const Key('recovery_username'),
          label: widget.usernameLabel,
          hint: _locked ? null : _hintFor(widget.usernameLabel),
          prefixIcon: LucideIcons.user,
          controller: _username,
          enabled: !_submitting && !_locked,
          maxLength: 60,
          autocorrect: false,
          autofillHints: const [AutofillHints.username],
          textInputAction: widget.showCaptcha
              ? TextInputAction.next
              : TextInputAction.done,
          onChanged: _edited,
          onSubmitted: widget.showCaptcha
              ? (_) => _captchaFocus.requestFocus()
              : (_) => _submit(),
        ),
        if (widget.showCaptcha)
          CaptchaField(
            controller: _captcha,
            focusNode: _captchaFocus,
            enabled: !_submitting,
            onChanged: _edited,
            onSubmitted: (_) => _submit(),
          ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('recovery_identify_error'),
            message: error,
          ),
      ],
    );
  }

  /// «Tu usuario del SENIAT» para la persona; la empresa repite su etiqueta,
  /// como en el diseno.
  static String _hintFor(String label) =>
      label == 'Usuario' ? 'Tu usuario del SENIAT' : label;
}
