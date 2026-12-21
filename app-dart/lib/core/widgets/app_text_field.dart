import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Campo de texto estandar de la app.
///
/// Envuelve [TextFormField] con la decoracion del tema ya aplicada y expone
/// solo lo que las pantallas necesitan configurar. Los constructores con nombre
/// ([AppTextField.email], [AppTextField.password]) existen para que el teclado,
/// los autofill hints y la capitalizacion no se decidan de nuevo —ni se
/// olviden— en cada formulario.
///
/// Es el `Campo` del kit v3: la etiqueta va arriba de la caja ([labelAbove],
/// el default), con asterisco rojo si es obligatorio. Con [labelAbove] en
/// `false` la etiqueta vive dentro del campo y sube al enfocarlo, como en
/// Material; queda para los pocos lugares que no tienen espacio para una
/// linea mas.
class AppTextField extends StatefulWidget {
  /// Campo generico.
  const AppTextField({
    required this.label,
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.showExternalErrorText = true,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.inputFormatters,
    this.prefixIcon,
    this.maxLength,
    this.labelAbove = true,
    this.hideLabel = false,
    this.isRequired = false,
    this.labelDescription,
    this.helperText,
    this.labelGap = 6,
    this.maxLines = 1,
    this.onTap,
    this.suffixIcon,
    this.leadingAction,
    this.trailingAction,
    this.textAlign = TextAlign.start,
  }) : isPassword = false;

  /// Campo de correo, con teclado y autofill de email.
  const AppTextField.email({
    required this.label,
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.showExternalErrorText = true,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.labelAbove = true,
    this.hideLabel = false,
    this.isRequired = false,
    this.labelDescription,
    this.helperText,
    this.labelGap = 6,
  }) : maxLines = 1,
       isPassword = false,
       keyboardType = TextInputType.emailAddress,
       textInputAction = TextInputAction.next,
       autofillHints = const [AutofillHints.email],
       textCapitalization = TextCapitalization.none,
       autocorrect = true,
       inputFormatters = null,
       maxLength = null,
       onTap = null,
       leadingAction = null,
       trailingAction = null,
       textAlign = TextAlign.start,
       suffixIcon = null;

  /// Campo de contrasena, con boton para mostrar u ocultar el texto.
  const AppTextField.password({
    required this.label,
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.showExternalErrorText = true,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.textInputAction = TextInputAction.done,
    this.autofillHints = const [AutofillHints.password],
    this.labelAbove = true,
    this.hideLabel = false,
    this.isRequired = false,
    this.labelDescription,
    this.helperText,
    this.labelGap = 6,
  }) : maxLines = 1,
       isPassword = true,
       keyboardType = null,
       textCapitalization = TextCapitalization.none,
       autocorrect = true,
       inputFormatters = null,
       maxLength = null,
       onTap = null,
       leadingAction = null,
       trailingAction = null,
       textAlign = TextAlign.start,
       suffixIcon = null;

  /// Campo de la clave de firma, oculta, con boton para mostrarla.
  ///
  /// Es la clave del certificado de facturacion: de 8 a 64 caracteres segun
  /// el core. Sirve tambien para firmar, donde los PIN numericos viejos siguen
  /// siendo validos. Por eso no filtra caracteres y solo corta en 64; las
  /// reglas de una clave nueva las muestra `PasswordRulesChecklist`.
  AppTextField.signingKey({
    required this.label,
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.showExternalErrorText = true,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.textInputAction = TextInputAction.done,
    this.labelAbove = true,
    this.hideLabel = false,
    this.isRequired = false,
    this.labelDescription,
    this.helperText,
    this.labelGap = 6,
  }) : maxLines = 1,
       isPassword = true,
       keyboardType = TextInputType.visiblePassword,
       autofillHints = null,
       textCapitalization = TextCapitalization.none,
       inputFormatters = [LengthLimitingTextInputFormatter(64)],
       maxLength = null,
       onTap = null,
       leadingAction = null,
       trailingAction = null,
       textAlign = TextAlign.start,
       suffixIcon = null,
       autocorrect = false;

  /// Campo de telefono, con teclado numerico.
  ///
  /// Existe porque el flujo de onboarding pide el movil en dos pantallas y el
  /// teclado equivocado en un campo de telefono es de las cosas que mas
  /// molestan al completar un formulario.
  const AppTextField.phone({
    required this.label,
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.errorText,
    this.showExternalErrorText = true,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.inputFormatters,
    this.maxLength,
    this.labelAbove = true,
    this.hideLabel = false,
    this.isRequired = false,
    this.labelDescription,
    this.helperText,
    this.labelGap = 6,
  }) : maxLines = 1,
       isPassword = false,
       keyboardType = TextInputType.phone,
       textInputAction = TextInputAction.done,
       autofillHints = const [AutofillHints.telephoneNumber],
       textCapitalization = TextCapitalization.none,
       autocorrect = true,
       onTap = null,
       leadingAction = null,
       trailingAction = null,
       textAlign = TextAlign.start,
       suffixIcon = null;

  /// Etiqueta del campo.
  ///
  /// Segun [labelAbove], se dibuja flotante dentro del campo o como texto
  /// propio por encima.
  final String label;

  /// Controlador del texto.
  final TextEditingController? controller;

  /// Foco del campo, para encadenarlo desde otro campo del formulario.
  final FocusNode? focusNode;

  /// Texto de ayuda dentro del campo.
  final String? hint;

  /// Error que viene de afuera (por ejemplo, del backend).
  ///
  /// Es distinto de [validator]: este se muestra tal cual, sin re-validar.
  final String? errorText;

  /// Si el texto de [errorText] se dibuja debajo de este campo.
  ///
  /// En `false`, el campo conserva su borde de error y el llamador debe pintar
  /// el mensaje en otro lugar. Solo afecta errores externos: los que devuelve
  /// [validator] siguen apareciendo debajo del campo.
  final bool showExternalErrorText;

  /// Si el campo acepta interaccion.
  final bool enabled;

  /// Validacion local, del `Form`.
  final String? Function(String?)? validator;

  /// Se llama en cada cambio del texto.
  final ValueChanged<String>? onChanged;

  /// Se llama al confirmar desde el teclado.
  final ValueChanged<String>? onSubmitted;

  /// Tipo de teclado.
  final TextInputType? keyboardType;

  /// Accion del teclado.
  final TextInputAction? textInputAction;

  /// Pistas de autocompletado del sistema.
  final List<String>? autofillHints;

  /// Capitalizacion automatica.
  final TextCapitalization textCapitalization;

  /// Autocorreccion y sugerencias del teclado. Se apagan en un usuario, que
  /// el teclado no debe "corregir".
  final bool autocorrect;

  /// Formateadores de entrada.
  final List<TextInputFormatter>? inputFormatters;

  /// Icono a la izquierda.
  final AppIconData? prefixIcon;

  /// Largo maximo.
  final int? maxLength;

  /// Si oculta el texto y muestra el boton de visibilidad.
  final bool isPassword;

  /// Dibuja la etiqueta por encima del campo en vez de flotante.
  final bool labelAbove;

  /// No dibuja la etiqueta, aunque la sigue anunciando al lector de
  /// pantalla.
  ///
  /// Para los controles compuestos que ya pintan su propia etiqueta sobre
  /// toda la fila, como la letra y el numero de un documento.
  final bool hideLabel;

  /// Agrega un asterisco rojo a la etiqueta.
  ///
  /// Solo tiene efecto con [labelAbove]. **No valida nada**: marcar un campo
  /// como obligatorio en la UI y no ponerle [validator] es un error silencioso
  /// que el usuario descubre recien al enviar.
  final bool isRequired;

  /// Aclaracion entre la etiqueta y el campo.
  ///
  /// Va *arriba* del campo y no abajo porque es informacion que hace falta
  /// **antes** de escribir ("escribelo exactamente como aparece en el
  /// documento"), no despues. Solo aplica con [labelAbove].
  final String? labelDescription;

  /// Aire entre la etiqueta de arriba y el campo.
  ///
  /// Se puede recortar donde el alto es escaso —el login, que no scrollea— sin
  /// tocar la altura del campo, que si es area tactil. Solo aplica con
  /// [labelAbove].
  final double labelGap;

  /// Aclaracion debajo del campo.
  ///
  /// Para lo que se lee despues de escribir ("Incluye el codigo de operadora").
  /// Se oculta cuando hay un error, para no apilar dos lineas de texto chico.
  final String? helperText;

  /// Cuantas lineas ocupa el campo.
  ///
  /// Uno por defecto. Con mas de uno se convierte en un area de texto: lo
  /// necesitan el motivo de una solicitud de acceso y el de una suspension de
  /// operador, donde la respuesta es una explicacion y no un dato.
  ///
  /// Solo lo expone el constructor generico. Un correo, una clave o un telefono
  /// multilinea no existen, y ofrecer el parametro ahi invitaria al error.
  final int maxLines;

  /// Si se pasa, el campo es de solo lectura y el toque llama aca.
  ///
  /// Es para los datos que se eligen y no se escriben, como una fecha con
  /// calendario: el teclado no se abre y el texto lo pone el llamador en
  /// [controller]. Solo lo expone el constructor generico.
  final VoidCallback? onTap;

  /// Icono a la derecha. Con [onTap], dice que el campo abre algo.
  final AppIconData? suffixIcon;

  /// Boton dentro del campo, a la izquierda (el - de una cantidad). Gana
  /// sobre [prefixIcon]. Solo lo expone el constructor generico.
  final Widget? leadingAction;

  /// Boton dentro del campo, a la derecha (el + de una cantidad). Gana
  /// sobre [suffixIcon]. Solo lo expone el constructor generico.
  final Widget? trailingAction;

  /// Alineacion del texto escrito; centrado entre - y + en una cantidad.
  final TextAlign textAlign;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscure = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      readOnly: widget.onTap != null,
      onTap: widget.onTap,
      obscureText: _obscure,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.autocorrect,
      inputFormatters: widget.inputFormatters,
      maxLength: widget.maxLength,
      maxLines: _obscure ? 1 : widget.maxLines,
      validator: widget.validator,
      // El error externo viaja por `forceErrorText` y no por
      // `decoration.errorText`: asi los dos origenes de error —el del backend y
      // el del validator— terminan en el mismo `field.errorText` y los pinta el
      // mismo `errorBuilder`. Con `decoration.errorText` cada uno tomaria un
      // camino distinto y solo uno de los dos llevaria icono.
      //
      // Efecto secundario buscado: `forceErrorText` tiene prioridad sobre el
      // validator, que es lo correcto para el login (un 401 del backend no debe
      // quedar tapado por una validacion local que ya paso).
      forceErrorText: widget.errorText,
      errorBuilder: widget.errorText != null && !widget.showExternalErrorText
          ? (_, _) => const SizedBox.shrink()
          : _buildError,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      textAlign: widget.textAlign,
      style: AppTypography.fieldInput.copyWith(
        color: widget.enabled ? AppColors.textPrimary : AppColors.neutral500,
      ),
      decoration: InputDecoration(
        // Con la etiqueta arriba, repetirla dentro del campo la duplicaria.
        labelText: widget.labelAbove ? null : widget.label,
        hintText: widget.hint,
        // Con la etiqueta dentro, Flutter esconde la pista hasta enfocar el
        // campo. Se fija la etiqueta arriba para que el ejemplo se vea siempre.
        floatingLabelBehavior: !widget.labelAbove && widget.hint != null
            ? FloatingLabelBehavior.always
            : null,
        helperText: widget.labelAbove ? null : widget.helperText,
        // Con botones adentro, sin el minimo de 48 de Material: la caja
        // queda de la misma altura que un campo comun.
        prefixIconConstraints: widget.leadingAction == null
            ? null
            : const BoxConstraints(minWidth: 40, minHeight: 40),
        suffixIconConstraints: widget.trailingAction == null
            ? null
            : const BoxConstraints(minWidth: 40, minHeight: 40),
        prefixIcon:
            widget.leadingAction ??
            (widget.prefixIcon == null
                ? null
                : AppIcon(widget.prefixIcon!, size: 18)),
        // Se oculta el contador de caracteres: con maxLength, Flutter lo agrega
        // por defecto y descoloca la altura del campo.
        counterText: '',
        suffixIcon: widget.isPassword
            ? _visibilityToggle()
            : widget.trailingAction ??
                  (widget.suffixIcon == null
                      ? null
                      : AppIcon(widget.suffixIcon!, size: 18)),
      ),
    );

    if (!widget.labelAbove) return field;
    if (widget.hideLabel) return Semantics(label: widget.label, child: field);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context),
        if (widget.labelDescription != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            widget.labelDescription!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        SizedBox(height: widget.labelGap),
        field,
        // El error lo dibuja el propio TextFormField, asi que la ayuda se
        // oculta cuando hay uno: dos lineas de texto chico apiladas se leen
        // como una sola y el usuario no distingue cual es el problema.
        if (widget.helperText != null && widget.errorText == null) ...[
          const SizedBox(height: 6),
          Text(
            widget.helperText!,
            style: AppTypography.fieldMessage.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _label(BuildContext context) {
    const style = AppTypography.fieldLabel;

    if (!widget.isRequired) return Text(widget.label, style: style);

    // El asterisco entra al texto accesible como "obligatorio": un lector de
    // pantalla que lee "asterisco" no le dice nada al usuario.
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: widget.label),
          TextSpan(
            text: ' *',
            style: style.copyWith(color: AppColors.error),
          ),
        ],
      ),
      style: style,
      semanticsLabel: '${widget.label}, obligatorio',
    );
  }

  /// Dibuja el error con un icono a la izquierda, como pide el diseno.
  ///
  /// El icono no es decoracion: el color no puede ser el unico portador de la
  /// informacion, asi que un error tiene que distinguirse de una ayuda tambien
  /// para quien no percibe el rojo.
  ///
  /// El icono se excluye de la semantica porque el texto de al lado ya dice lo
  /// mismo, y un lector que anuncia el icono lee el error dos veces.
  Widget _buildError(BuildContext context, String errorText) {
    return AppFieldError(errorText);
  }

  Widget _visibilityToggle() {
    // Boton de 36 y no un IconButton: el de Material mide 48 y estira el campo
    // por encima de los 44 del diseno.
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xxs),
      child: Tooltip(
        message: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
        child: InkWell(
          onTap: () => setState(() => _obscure = !_obscure),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: AppIcon(
                _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                size: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mensaje de error de un campo, con el tratamiento accesible de la app.
///
/// Vive separado de [AppTextField] para los controles compuestos que necesitan
/// mostrar un único error común fuera del ancho de su campo de texto.
class AppFieldError extends StatelessWidget {
  /// Crea un mensaje de error.
  const AppFieldError(this.message, {super.key});

  /// Texto que explica el problema y orienta al usuario.
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.only(top: 1),
            child: AppIcon(
              LucideIcons.circleAlert,
              size: 14,
              color: AppColors.error,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).inputDecorationTheme.errorStyle,
          ),
        ),
      ],
    );
  }
}
