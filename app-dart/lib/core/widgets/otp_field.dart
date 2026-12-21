import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Campo para el codigo de verificacion de seis digitos: el
/// `CodigoVerificacion` del kit v3.
///
/// Se ve como seis casillas, pero es **un solo campo de texto** invisible
/// encima de ellas. Con seis campos habria que resolver a mano el foco al
/// escribir, el borrado hacia atras y el pegado del codigo desde el SMS, y
/// cada una de esas tres cosas se rompe facil. Con un campo unico, el autofill
/// del sistema (`AutofillHints.oneTimeCode`) funciona solo.
///
/// "Pegar código" lee el portapapeles real y toma los primeros [length]
/// digitos que encuentre ("Su código es 123456" sirve).
class OtpField extends StatefulWidget {
  /// Crea el campo.
  const OtpField({
    required this.controller,
    super.key,
    this.length = 6,
    this.enabled = true,
    this.hasError = false,
    this.success = false,
    this.note,
    this.showPaste = true,
    this.pasteLabel = 'Pegar código',
    this.onChanged,
    this.onCompleted,
    this.focusNode,
  });

  /// Foco del campo, para que la pantalla lo devuelva tras un codigo errado.
  /// Sin el, uno propio.
  final FocusNode? focusNode;

  /// Controlador del texto.
  final TextEditingController controller;

  /// Cantidad de digitos esperados.
  final int length;

  /// Si acepta interaccion.
  final bool enabled;

  /// Pinta las casillas en rojo. El mensaje de error va aparte, en una
  /// alerta.
  final bool hasError;

  /// Codigo aceptado: casillas en verde y de solo lectura.
  final bool success;

  /// Linea gris a la izquierda de "Pegar código".
  final String? note;

  /// Si ofrece "Pegar código".
  final bool showPaste;

  /// Texto del enlace para pegar. En «Olvidé mi contraseña», «Pega el
  /// código».
  final String pasteLabel;

  /// Se llama en cada cambio.
  final ValueChanged<String>? onChanged;

  /// Se llama cuando se completaron los [length] digitos, al escribir o al
  /// pegar. La pantalla decide si verifica ahi mismo.
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  FocusNode? _ownFocus;
  late FocusNode _focus;
  bool _nothingToPaste = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_redraw);
    _focus = widget.focusNode ?? (_ownFocus = FocusNode());
    _focus.addListener(_redraw);
  }

  @override
  void didUpdateWidget(OtpField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_redraw);
      widget.controller.addListener(_redraw);
    }
    if (old.focusNode != widget.focusNode) {
      _focus.removeListener(_redraw);
      _focus = widget.focusNode ?? (_ownFocus ??= FocusNode());
      _focus.addListener(_redraw);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus.removeListener(_redraw);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  void _changed(String value) {
    if (_nothingToPaste) setState(() => _nothingToPaste = false);
    widget.onChanged?.call(value);
    if (value.length == widget.length) widget.onCompleted?.call(value);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (!mounted) return;
    if (digits.isEmpty) {
      setState(() => _nothingToPaste = true);
      return;
    }
    final code = digits.substring(0, digits.length.clamp(0, widget.length));
    widget.controller.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _changed(code);
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final readOnly = widget.success || !widget.enabled;
    final focused = _focus.hasFocus;

    final boxes = Row(
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _Box(
              digit: i < text.length ? text[i] : '',
              active:
                  focused &&
                  !readOnly &&
                  (i == text.length ||
                      (i == widget.length - 1 && text.length == widget.length)),
              hasError: widget.hasError,
              success: widget.success,
            ),
          ),
        ],
      ],
    );

    // El campo real queda encima, transparente: recibe el foco, el teclado,
    // el autofill y el pegado del sistema. `alwaysIncludeSemantics` lo deja
    // visible para el lector de pantalla, que anuncia la etiqueta, los
    // digitos escritos y permite activarlo.
    final field = Opacity(
      opacity: 0,
      alwaysIncludeSemantics: true,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        readOnly: readOnly,
        enabled: widget.enabled,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        showCursor: false,
        enableInteractiveSelection: false,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(widget.length),
        ],
        onChanged: _changed,
        decoration: InputDecoration(
          // Invisible (el campo es transparente); es lo que lee el lector
          // de pantalla.
          labelText: 'Código de ${widget.length} dígitos',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );

    final note = _nothingToPaste
        ? 'No encontramos un código copiado'
        : widget.note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 56,
          child: Stack(
            children: [
              Positioned.fill(child: ExcludeSemantics(child: boxes)),
              Positioned.fill(child: field),
            ],
          ),
        ),
        if (!widget.success && (note != null || widget.showPaste)) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  note ?? '',
                  style: AppTypography.fieldMessage.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (widget.showPaste)
                TextButton.icon(
                  onPressed: widget.enabled ? _paste : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brand700,
                    textStyle: AppTypography.link,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                    ),
                  ),
                  icon: const AppIcon(LucideIcons.clipboardPaste, size: 16),
                  label: Text(widget.pasteLabel),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.digit,
    required this.active,
    required this.hasError,
    required this.success,
  });

  final String digit;
  final bool active;
  final bool hasError;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final (background, border, width, ink) = success
        ? (AppColors.green50, AppColors.green700, 1.5, AppColors.green700)
        : hasError
        ? (AppColors.surfaceWhite, AppColors.error, 1.5, AppColors.textPrimary)
        : active
        ? (
            AppColors.surfaceWhite,
            AppColors.brand500,
            1.0,
            AppColors.textPrimary,
          )
        : digit.isNotEmpty
        ? (
            AppColors.surfaceWhite,
            AppColors.neutral400,
            1.0,
            AppColors.textPrimary,
          )
        : (
            AppColors.surfaceWhite,
            AppColors.border,
            1.0,
            AppColors.textPrimary,
          );

    return AnimatedContainer(
      key: const Key('otp-box'),
      duration: const Duration(milliseconds: 300),
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: border, width: width),
        boxShadow: active && !hasError
            ? const [BoxShadow(color: AppColors.focusRing, spreadRadius: 4)]
            : null,
      ),
      child: Text(digit, style: AppTypography.otpDigit.copyWith(color: ink)),
    );
  }
}
