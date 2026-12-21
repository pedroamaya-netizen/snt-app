import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/upper_case_formatter.dart';

/// Limite de 6 caracteres, el largo del codigo que genera el backend.
///
/// Se aplica por formatter y no con `maxLength`: ese parametro hace que Flutter
/// agregue un contador debajo del campo, y aunque la decoracion lo vacie, la
/// altura reservada sigue ahi. En una pantalla que no debe scrollear eso se
/// nota.
final _maxSixCharacters = LengthLimitingTextInputFormatter(6);

/// Ancho que ocupan los seis caracteres del codigo con la letra normal.
///
/// Se escala con la tipografia del sistema: a 160 % no entrarian en un campo
/// de ancho fijo.
const _codeTextWidth = 70.0;

/// Relleno y borde del campo del codigo.
const _codeFieldChrome = 26.0;

/// Ancho minimo de la imagen. Por debajo el desafio deja de leerse y el campo
/// baja a su propia linea.
const _minImageWidth = 112.0;

/// Codigo de verificacion (captcha) en una linea: el `CodigoSeguridad` del kit
/// v3. La etiqueta va arriba; debajo, la imagen, el boton de refrescar y el
/// campo donde se transcribe.
///
/// La imagen manda sobre el campo: es mas ancha que en el kit porque el backend
/// la genera de 180x50 y el usuario tiene que poder leerla entera. El campo
/// solo necesita seis caracteres. Si con texto grande no caben los dos, el
/// campo baja a una segunda linea en vez de encoger la imagen.
///
/// El login del diseno no lo muestra. Desde el captcha por riesgo
/// (2026-11-23) el login, «Olvidé mi contraseña», «Soy nuevo» y la
/// reactivacion lo muestran solo cuando el backend lo pide (`CaptchaGate`), y
/// «Recuperar mis datos» tambien desde el 2026-11-24. El bloque sigue los
/// tokens del sistema de
/// diseno —misma altura de control, mismo radio, mismo tratamiento de etiqueta
/// que [AppTextField]— para que encaje mientras no exista una maqueta propia.
///
/// La imagen y el campo van juntos en un solo widget a proposito: el codigo
/// pertenece a **esa** imagen, y separarlos invitaria a refrescar una sin
/// limpiar el otro.
class CaptchaField extends ConsumerWidget {
  /// Crea el bloque.
  const CaptchaField({
    required this.controller,
    super.key,
    this.enabled = true,
    this.errorText,
    this.focusNode,
    this.labelGap = 6,
    this.onChanged,
    this.onSubmitted,
  });

  /// Controlador del campo donde se escribe el codigo.
  final TextEditingController controller;

  /// `false` mientras hay un login en vuelo.
  final bool enabled;

  /// Error a pintar bajo la fila completa del captcha.
  final String? errorText;

  /// Foco del campo, para encadenarlo desde el campo anterior.
  final FocusNode? focusNode;

  /// Aire entre la etiqueta y el contenido, para igualar a [AppTextField].
  final double labelGap;

  /// Se invoca cuando **el usuario** edita el codigo.
  ///
  /// No se dispara al limpiar el campo por codigo, que es justo lo que hace la
  /// pantalla despues de cada envio.
  final ValueChanged<String>? onChanged;

  /// Se invoca al confirmar desde el teclado.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = ref.watch(captchaProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExcludeSemantics(
          child: Text(
            'Código de verificación',
            style: AppTypography.fieldLabel,
          ),
        ),
        SizedBox(height: labelGap),
        // Imagen, refrescar y campo van en **una sola fila**, no apilados. El
        // login es la pantalla que no debe scrollear y este bloque no estaba en
        // el comp: apilado agrega unos 130px y la desborda en cualquier
        // telefono. En una fila cuesta el alto de un campo.
        LayoutBuilder(
          builder: (context, constraints) {
            const refreshWidth = AppSizes.captchaImageHeight;
            final minFieldWidth =
                _codeFieldChrome +
                MediaQuery.textScalerOf(context).scale(_codeTextWidth);
            final imageRoom =
                constraints.maxWidth - refreshWidth - (AppSpacing.xs * 2);
            final stacked = imageRoom - minFieldWidth < _minImageWidth;

            final image = _CaptchaImage(
              state: challenge,
              width: (stacked ? imageRoom : imageRoom - minFieldWidth).clamp(
                0.0,
                AppSizes.captchaImageWidth,
              ),
            );
            final refresh = _RefreshButton(
              // Refrescar durante el login cambiaria el desafio bajo los
              // pies de la request en vuelo.
              onPressed: enabled
                  ? () => ref.read(captchaProvider.notifier).refresh()
                  : null,
            );

            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      image,
                      const SizedBox(width: AppSpacing.xs),
                      refresh,
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _codeField(),
                ],
              );
            }

            return Row(
              children: [
                image,
                const SizedBox(width: AppSpacing.xs),
                refresh,
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: _codeField()),
              ],
            );
          },
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          AppFieldError(
            errorText!,
            key: const Key('login_captcha_error_message'),
          ),
        ],
      ],
    );
  }

  Widget _codeField() => AppTextField(
    key: const Key('login_captcha_field'),
    // Corto a proposito: el campo solo tiene ancho para los seis caracteres.
    hint: 'Código',
    label: 'Código de verificación',
    hideLabel: true,
    controller: controller,
    focusNode: focusNode,
    enabled: enabled,
    errorText: errorText,
    // El campo conserva el borde rojo, pero el texto se dibuja debajo de
    // la fila completa para aprovechar el ancho de imagen a campo.
    showExternalErrorText: false,
    // El backend genera el codigo siempre en mayusculas y compara
    // distinguiendo caja. Se fuerza en el teclado ademas de normalizar en
    // el repositorio: asi lo que el usuario ve escrito es lo que se
    // manda.
    textCapitalization: TextCapitalization.characters,
    inputFormatters: [const UpperCaseFormatter(), _maxSixCharacters],
    textInputAction: TextInputAction.done,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    validator: _validate,
  );

  String? _validate(String? value) {
    final code = value?.trim() ?? '';
    if (code.isEmpty) return 'Ingresa el código de la imagen';
    if (code.length < 6) return 'El código tiene 6 caracteres';
    return null;
  }
}

/// Recuadro con la imagen del desafio, y sus estados de carga y error.
class _CaptchaImage extends StatelessWidget {
  const _CaptchaImage({required this.state, required this.width});

  final AsyncValue<CaptchaChallenge> state;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      key: const Key('login_captcha_image_frame'),
      height: AppSizes.captchaImageHeight,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.brand50,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: switch (state) {
        AsyncLoading() => const SizedBox(
          key: Key('login_captcha_loading'),
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        AsyncError(:final error) => Padding(
          key: const Key('login_captcha_error'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            failureOf(error).message,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.error,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // El captcha es informacion visual sin alternativa textual posible: si
        // hubiera un texto que lo describiera, dejaria de ser un captcha. Se
        // marca como decorativo para que el lector de pantalla no anuncie una
        // imagen sin nombre, y el campo de al lado es el que lleva la etiqueta.
        AsyncValue(:final value?) => ExcludeSemantics(
          child: Image.memory(
            value.image,
            key: const Key('login_captcha_image'),
            height: AppSizes.captchaImageHeight,
            width: width,
            // `contain` y no `cover`: el desafio llena casi toda la imagen y
            // recortarla se come el primer y el ultimo caracter.
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ),
      },
    );
  }
}

/// Boton cuadrado que pide un desafio nuevo.
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // Boton plano como el del kit v3: sin borde, el icono gris sobre el
    // fondo. Cuadrado a la altura de la imagen.
    return SizedBox.square(
      dimension: AppSizes.captchaImageHeight,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('login_captcha_refresh'),
          onTap: onPressed,
          child: Tooltip(
            message: 'Otro código',
            child: AppIcon(
              LucideIcons.refreshCw,
              size: 18,
              color: onPressed == null
                  ? AppColors.neutral300
                  : AppColors.neutral500,
              semanticLabel: 'Otro código',
            ),
          ),
        ),
      ),
    );
  }
}
