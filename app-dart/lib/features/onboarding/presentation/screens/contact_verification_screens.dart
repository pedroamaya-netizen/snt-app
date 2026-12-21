import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/markup_text.dart';
import 'package:seniat/core/widgets/otp_field.dart';
import 'package:seniat/core/widgets/phone_mask_formatter.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Que canal se esta verificando.
///
/// Correo y telefono son ocho maquetas del diseno, pero **una sola pantalla
/// cada mitad**: cambian el teclado, el icono y las palabras, no la mecanica.
/// Este enum concentra esas diferencias para que el resto sea el mismo codigo.
enum ContactChannel {
  /// Correo electronico.
  email(
    step: OnboardingStep.email,
    title: 'Confirma tu correo electrónico',
    fieldLabel: 'Correo electrónico',
    fieldHint: 'Ej. nombre@correo.com',
    icon: LucideIcons.mail,
    changeLabel: 'Cambiar correo',
    sentLabel: 'Código enviado a',
    verifiedBanner: 'Correo confirmado correctamente',
    v3Title: '¿Cuál es tu correo?',
    v3Subtitle: 'Te enviamos un código para confirmarlo.',
    v3Label: 'Correo personal',
    v3SubmitLabel: 'Enviar código',
    v3Verified: 'Correo verificado',
  ),

  /// Telefono movil.
  phone(
    step: OnboardingStep.phone,
    title: 'Confirma tu teléfono móvil',
    fieldLabel: 'Número de teléfono móvil',
    fieldHint: 'Ej. 0414 123 4567',
    icon: LucideIcons.phone,
    changeLabel: 'Cambiar teléfono',
    sentLabel: 'Código enviado a',
    verifiedBanner: 'Teléfono confirmado correctamente',
    v3Title: '¿Cuál es tu teléfono?',
    v3Subtitle: 'Te enviaremos un SMS con un código.',
    v3Label: 'Teléfono celular',
    v3Helper: 'Debe estar a tu nombre.',
    v3SubmitLabel: 'Enviar SMS',
    v3Verified: 'Teléfono verificado',
  );

  const ContactChannel({
    required this.step,
    required this.title,
    required this.fieldLabel,
    required this.fieldHint,
    required this.icon,
    required this.changeLabel,
    required this.sentLabel,
    required this.verifiedBanner,
    required this.v3Title,
    required this.v3Subtitle,
    required this.v3Label,
    required this.v3SubmitLabel,
    required this.v3Verified,
    this.v3Helper,
  });

  /// Titulo de la vista v3 (`PasoContacto`).
  final String v3Title;

  /// Subtitulo de la vista v3.
  final String v3Subtitle;

  /// Etiqueta del campo en la vista v3.
  final String v3Label;

  /// Ayuda bajo el campo en la vista v3, si lleva.
  final String? v3Helper;

  /// Boton de envio en la vista v3.
  final String v3SubmitLabel;

  /// Titulo bajo el sello al aceptar el codigo en la vista v3.
  final String v3Verified;

  /// Paso del flujo al que pertenece.
  final OnboardingStep step;

  /// Titulo del encabezado.
  final String title;

  /// Etiqueta del campo.
  final String fieldLabel;

  /// Ejemplo que se ve dentro del campo vacio.
  final String fieldHint;

  /// Icono del campo y del banner de codigo enviado.
  final AppIconData icon;

  /// Texto del boton para corregir el dato.
  final String changeLabel;

  /// Prefijo del banner de codigo enviado.
  final String sentLabel;

  /// Mensaje verde que se muestra al aceptar el codigo, antes de seguir.
  final String verifiedBanner;
}

/// Pide el dato de contacto y el codigo.
///
/// No sabe si el codigo es real o de demo: lo que pasa al enviar lo decide
/// [onSubmit], que el router arma segun el camino.
class ContactInputScreen extends StatefulWidget {
  /// Crea la pantalla.
  const ContactInputScreen({
    required this.process,
    required this.channel,
    required this.onSubmit,
    super.key,
    this.initialValue,
    this.onBack,
    this.onCheckAvailability,
    this.note,
    this.mobileOnly = false,
  });

  /// Punto del proceso: la vista es `PasoContacto` del prototipo v3.
  final ProcessStep process;

  /// Canal a verificar.
  final ContactChannel channel;

  /// Pide el codigo para el dato ingresado.
  ///
  /// Devuelve `null` si se envio (y el router ya navego) o el mensaje a
  /// mostrar bajo el campo.
  final Future<String?> Function(String value) onSubmit;

  /// Pregunta, al salir del campo, si el dato sirve. Devuelve `null` si sirve
  /// o el aviso. Es opcional: los caminos de demo no lo usan.
  final Future<String?> Function(String value)? onCheckAvailability;

  /// Valor con el que arranca el campo. La precarga de demo, si aplica, la
  /// decide el router.
  final String? initialValue;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Aviso que se lee antes de enviar (el cambio de contacto de Perfil
  /// avisa la ventana de 48 h).
  final String? note;

  /// Solo acepta un celular venezolano: 11 digitos que empiezan por `04`.
  /// Lo usa el cambio del telefono principal, que es el destino de los SMS;
  /// un fijo lo rechazaria el servidor y gastaria un intento.
  final bool mobileOnly;

  /// Texto bajo el campo cuando [mobileOnly] y el numero no es un celular.
  static const mobileOnlyMessage =
      'Ingresa un celular de 11 dígitos que empiece por 04.';

  @override
  State<ContactInputScreen> createState() => _ContactInputScreenState();
}

class _ContactInputScreenState extends State<ContactInputScreen> {
  late final _controller = TextEditingController(
    text: widget.channel == ContactChannel.phone
        ? PhoneMaskFormatter.mask(
            PhoneMaskFormatter.digitsOf(widget.initialValue ?? ''),
          )
        : widget.initialValue ?? '',
  );

  /// El valor que se envia: en la vista v3 el telefono va sin la mascara.
  String get _value {
    final value = _controller.text.trim();
    return widget.channel == ContactChannel.phone
        ? PhoneMaskFormatter.digitsOf(value)
        : value;
  }

  final _focusNode = FocusNode();

  String? _error;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Consulta la disponibilidad al salir del campo, no en cada tecla: del
  /// otro lado hay una consulta al padron heredado.
  Future<void> _onFocusChange() async {
    final check = widget.onCheckAvailability;
    // Enviar baja el teclado y saca el foco: el envio ya valida, no hace falta
    // una consulta mas.
    if (_focusNode.hasFocus || check == null || _isSubmitting) return;
    final value = _value;
    if (_localError(value) != null) return;
    final warning = await check(value);
    // Si el dato cambio mientras se consultaba, el aviso ya no aplica.
    if (!mounted || _value != value) return;
    setState(() => _error = warning);
  }

  String? _localError(String value) => switch (widget.channel) {
    // Validacion deliberadamente laxa, como en el resto de la app: la unica
    // autoridad sobre si un correo o un telefono existen es el backend. Aca
    // solo se atajan errores evidentes de tipeo.
    ContactChannel.email =>
      value.contains('@') && value.contains('.')
          ? null
          : 'Ingresa un correo válido.',
    ContactChannel.phone when widget.mobileOnly =>
      RegExp(r'^04\d{9}$').hasMatch(value.replaceAll(RegExp(r'\D'), ''))
          ? null
          : ContactInputScreen.mobileOnlyMessage,
    ContactChannel.phone =>
      value.replaceAll(RegExp(r'\D'), '').length >= 10
          ? null
          : 'Ingresa un número de 11 dígitos con el código de operadora.',
  };

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final value = _value;
    final error = _localError(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    FocusManager.instance.primaryFocus?.unfocus();
    final serverError = await widget.onSubmit(value);
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _error = serverError;
    });
  }

  Widget _v3(ProcessStep process) {
    final channel = widget.channel;
    final isEmail = channel == ContactChannel.email;
    return ProcessScaffold.at(
      process,
      onBack: widget.onBack,
      title: channel.v3Title,
      subtitle: channel.v3Subtitle,
      children: [
        if (isEmail)
          AppTextField.email(
            key: const Key('contact_input_field'),
            label: channel.v3Label,
            hint: channel.fieldHint,
            controller: _controller,
            focusNode: _focusNode,
            prefixIcon: channel.icon,
            errorText: _error,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          )
        else
          AppTextField.phone(
            key: const Key('contact_input_field'),
            label: channel.v3Label,
            hint: channel.fieldHint,
            controller: _controller,
            focusNode: _focusNode,
            prefixIcon: channel.icon,
            helperText: channel.v3Helper,
            errorText: _error,
            inputFormatters: const [PhoneMaskFormatter()],
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          ),
        if (widget.note case final note?) InfoBanner.info(message: note),
        AppButton.primary(
          key: const Key('contact_send_code_button'),
          label: channel.v3SubmitLabel,
          showArrow: true,
          isLoading: _isSubmitting,
          onPressed: _localError(_value) == null ? _submit : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => _v3(widget.process);
}

/// Pide el codigo de seis digitos y lo comprueba.
///
/// La comprobacion la hace [onSubmitCode], contra el servidor. La pantalla
/// solo pinta el resultado y lleva los dos contadores: la espera entre envios
/// y la vigencia del codigo.
///
/// Con [onVerified], aceptar el codigo no abre una pantalla de confirmacion:
/// se muestra el aviso verde de [ContactChannel.verifiedBanner] aca mismo y,
/// pasado [verifiedDelay], se sigue solo. "Continuar" no obliga a esperar.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const OtpVerificationScreen({
    required this.channel,
    required this.destination,
    required this.onSubmitCode,
    super.key,
    this.onResend,
    this.onChangeDestination,
    this.onBack,
    this.onNoCode,
    this.showsStep = true,
    this.expiresAt,
    this.resendCooldown = Duration.zero,
    this.attemptsLeft,
    this.onVerified,
    this.verifiedDelay = defaultVerifiedDelay,
    this.title,
    this.changeLabel,
    this.process,
    this.verifiedValue,
    this.subtitle,
    this.note,
    this.pasteLabel = 'Pegar código',
    this.errorTitle,
    this.resendLabel = 'Reenviar código',
  });

  /// Bajada del titulo. Por defecto, "Lo enviamos a ...".
  final String? subtitle;

  /// Texto del enlace para pegar el codigo (vista del proceso).
  final String pasteLabel;

  /// Con el, el rechazo del codigo va en una alerta con este titulo («Código
  /// inválido») en vez de en la linea roja bajo las casillas (vista del
  /// proceso).
  final String? errorTitle;

  /// Enlace para pedir otro codigo: «Reenviar código», o «Reenviar» al
  /// confirmar un dato registrado (`PasoContacto`).
  final String resendLabel;

  /// Nota bajo las casillas, como "Demo: use 123456.".
  final String? note;

  /// Dato que se muestra bajo el sello al aceptar el codigo, en claro (el
  /// correo o el telefono que escribio la persona). Sin el, el destino.
  final String? verifiedValue;

  /// Cuanto se ve el aviso verde antes de seguir solo.
  static const defaultVerifiedDelay = Duration(milliseconds: 2500);

  /// Proceso del rediseno v3 (las recuperaciones). Con el, la pantalla va
  /// dentro del proceso por pasos y el codigo se verifica solo al completar
  /// los seis digitos.
  final ProcessStep? process;

  /// Canal a verificar.
  final ContactChannel channel;

  /// A donde se envio el codigo. Se muestra en el banner.
  final String destination;

  /// Comprueba el codigo y, si sirve, guarda el dato.
  ///
  /// Mientras espera, el boton sigue cargando: el paso no se da por cumplido
  /// hasta que el dato queda guardado.
  final Future<OtpCheck> Function(String code) onSubmitCode;

  /// Pide un codigo nuevo. Sin el, reenviar solo avisa con un mensaje, como
  /// en la demo.
  final Future<OtpResend> Function()? onResend;

  /// Vuelve a la pantalla de ingreso del dato.
  final VoidCallback? onChangeDestination;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// `false` fuera del onboarding: el asistente "Actualizar RIF" de Perfil
  /// no tiene "Paso 2 de 9".
  final bool showsStep;

  /// Cuando vence el codigo, si se conoce. Muestra la cuenta regresiva.
  final DateTime? expiresAt;

  /// Espera minima entre envios. El servidor real impone 60 s.
  final Duration resendCooldown;

  /// «Reenviar» apagado porque el servidor ya no manda mas codigos por este
  /// canal (`OtpResendFailed.exhausted`).
  static const noMoreResendsLabel = 'Sin más reenvíos';

  /// Intentos que admite el codigo, o `null` si no se sabe. Se avisan bajo
  /// las casillas y se actualizan con cada rechazo y cada reenvio.
  final int? attemptsLeft;

  /// Sigue al proximo paso con el dato ya guardado.
  ///
  /// Sin el, la pantalla no muestra el aviso verde: quien la usa navega por
  /// su cuenta dentro de [onSubmitCode], como "Actualizar RIF" de Perfil.
  final VoidCallback? onVerified;

  /// Espera entre el aviso verde y [onVerified].
  final Duration verifiedDelay;

  /// Titulo del encabezado. Sin el, el del canal ("Confirma tu correo
  /// electronico"). La recuperacion de datos pone el suyo: ahi no se confirma
  /// un contacto, se verifica un codigo.
  final String? title;

  /// Texto del boton que vuelve atras a cambiar el dato. Sin el, el del canal
  /// ("Cambiar correo").
  final String? changeLabel;

  /// «¿No te llegó el código?», bajo los enlaces de la vista del proceso.
  /// Sin el no se muestra. Lo usa «Olvidé mi contraseña»: un `200` del envio
  /// no prueba que el codigo salio (backend, 2026-12-04), asi que la persona
  /// necesita una salida ademas de reenviar.
  final VoidCallback? onNoCode;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _controller = TextEditingController();

  /// Foco de las casillas, para devolverlo tras un codigo errado.
  final _codeFocus = FocusNode();

  bool _isVerifying = false;
  bool _isResending = false;

  /// Por que no se acepto el codigo.
  String? _rejection;

  /// `true` si el intento consumio el codigo y hay que pedir otro.
  ///
  /// Las casillas y "Verificar" se deshabilitan hasta reenviar (Ezequiel,
  /// 2026-11-24): el servidor ya no acepta este codigo. "Reenviar codigo"
  /// pasa a ser la accion principal.
  bool _needsNewCode = false;

  /// `true` si el servidor ya no manda mas codigos por este canal desde aca
  /// ([OtpResendFailed.exhausted]): «Reenviar» queda apagado con
  /// [OtpVerificationScreen.noMoreResendsLabel]. El ultimo codigo, si sigue
  /// vigente, se puede escribir igual.
  bool _resendsExhausted = false;

  /// Intentos que le quedan al codigo, o `null` si no se sabe.
  late int? _attemptsLeft = widget.attemptsLeft;

  /// Por que no se pudo guardar el dato, con el codigo ya aceptado.
  String? _saveError;

  /// `true` con el codigo aceptado y el dato guardado: se ve el aviso verde.
  ///
  /// Se queda asi aunque ya se haya seguido: si la persona vuelve atras, la
  /// pantalla no le pide de nuevo un codigo que ya no sirve.
  bool _verified = false;

  /// Lleva al proximo paso al cumplirse el `verifiedDelay` de la pantalla.
  Timer? _advance;

  /// `true` si ya se siguio al proximo paso. Al volver con el atras, la vista
  /// v3 ofrece "Continuar" en vez de dejar el sello solo.
  bool _advanced = false;

  late String _destination = widget.destination;

  /// Lo que falta para poder reenviar. Se descuenta por ticks y no con el
  /// reloj del sistema: asi la cuenta es la misma en un test con tiempo falso.
  late Duration _resendLeft = widget.resendCooldown;

  /// Lo que le queda al codigo, o `null` si no se informo el vencimiento.
  Duration? _expiryLeft;

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _expiryLeft = _until(widget.expiresAt);
    _startTicker();
  }

  @override
  void didUpdateWidget(covariant OtpVerificationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // El destino enmascarado puede cambiar despues: el router lo observa.
    if (widget.destination != oldWidget.destination) {
      _destination = widget.destination;
    }
  }

  static Duration? _until(DateTime? moment) {
    if (moment == null) return null;
    final left = moment.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  bool get _counting =>
      _resendLeft > Duration.zero ||
      (_expiryLeft ?? Duration.zero) > Duration.zero;

  void _startTicker() {
    _ticker?.cancel();
    if (!_counting) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _resendLeft = _minusSecond(_resendLeft);
        final expiry = _expiryLeft;
        if (expiry != null) _expiryLeft = _minusSecond(expiry);
      });
      if (!_counting) _ticker?.cancel();
    });
  }

  static Duration _minusSecond(Duration value) =>
      value <= const Duration(seconds: 1)
      ? Duration.zero
      : value - const Duration(seconds: 1);

  @override
  void dispose() {
    _ticker?.cancel();
    _advance?.cancel();
    _controller.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  // El vencimiento que se cuenta aca es solo un aviso: no deshabilita el
  // boton. La autoridad es el servidor, y el reloj del telefono puede estar
  // adelantado; ademas, con el codigo ya aceptado y el guardado fallido, lo
  // que se reintenta es el guardado, que no vence.
  bool get _canVerify =>
      _controller.text.length == 6 &&
      !_isVerifying &&
      !_verified &&
      !_needsNewCode;

  /// Si las casillas aceptan el codigo.
  bool get _canType => !_isVerifying && !_verified && !_needsNewCode;

  /// Intentos que se avisan, o `null` si no hay nada que avisar: el mensaje
  /// del rechazo ya los dice.
  int? get _hintedAttempts => _rejection == null ? _attemptsLeft : null;

  /// Vacia las casillas y les devuelve el foco, para escribir otra vez.
  void _retype() {
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _canType) _codeFocus.requestFocus();
    });
  }

  Future<void> _verify() async {
    if (!_canVerify) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isVerifying = true;
      _rejection = null;
      _saveError = null;
    });
    final result = await widget.onSubmitCode(_controller.text);
    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      switch (result) {
        case OtpAccepted():
          if (widget.onVerified != null) {
            _verified = true;
            _advance = Timer(widget.verifiedDelay, _continue);
          }
        case OtpRejected(
          :final message,
          :final needsNewCode,
          :final retype,
          :final attemptsLeft,
        ):
          _rejection = message;
          _needsNewCode = needsNewCode;
          if (needsNewCode) _controller.clear();
          if (retype) {
            _attemptsLeft = attemptsLeft;
            _retype();
          }
        case OtpSaveFailed(:final message):
          _saveError = message;
      }
    });
  }

  /// Sigue al proximo paso. El temporizador y "Continuar" llegan aca, y el
  /// que llegue primero cancela al otro.
  void _continue() {
    _advance?.cancel();
    _advance = null;
    if (!mounted) return;
    setState(() => _advanced = true);
    widget.onVerified?.call();
  }

  Future<void> _resend() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isResending = true);
    final result =
        await (widget.onResend?.call() ??
            Future<OtpResend>.value(const OtpResent()));
    if (!mounted) return;
    setState(() {
      _isResending = false;
      switch (result) {
        case OtpResent(
          :final destination,
          :final expiresAt,
          :final attemptsLeft,
        ):
          _controller.clear();
          _rejection = null;
          _needsNewCode = false;
          _saveError = null;
          _destination = destination ?? _destination;
          _expiryLeft = _until(expiresAt) ?? _expiryLeft;
          _attemptsLeft = attemptsLeft;
          _resendLeft = widget.resendCooldown;
        case OtpResendFailed(:final message, :final exhausted):
          _rejection = message;
          if (exhausted) _resendsExhausted = true;
        case OtpResendCancelled():
          break;
      }
    });
    if (result is OtpResent) {
      _startTicker();
      showAppToast(
        context,
        'Enviamos un código nuevo',
        text: _destination,
      );
    }
  }

  /// «Enviado a …» (correo) o «Código enviado a …» (telefono), como
  /// `PasoContacto`.
  String get _sentTo => widget.channel == ContactChannel.email
      ? 'Enviado a $_destination.'
      : 'Código enviado a $_destination.';

  static String _clock(Duration value) {
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '${value.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final channel = widget.channel;
    final showDemoHelpers =
        AppConfig.demoCodeIncluded && ref.watch(demoHelpersEnabledProvider);
    final small = Theme.of(context).textTheme.bodySmall;

    final process = widget.process;
    // Paso de contacto del alta (`PasoContacto`): sello en el lugar y
    // enlaces. Las recuperaciones, sin `onVerified`, siguen con sus botones.
    if (process != null && widget.onVerified != null) {
      return _contactV3(process);
    }
    if (process != null) {
      return ProcessScaffold.at(
        process,
        onBack: widget.onBack,
        title: widget.title ?? 'Ingresa el código',
        subtitle: widget.subtitle ?? _sentTo,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _body(context, showDemoHelpers, small, inProcess: true),
          ),
        ],
      );
    }

    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: widget.showsStep ? channel.step.indicator : null,
        title: widget.title ?? channel.title,
      ),
      children: _body(context, showDemoHelpers, small, inProcess: false),
    );
  }

  Widget _contactV3(ProcessStep process) {
    final channel = widget.channel;
    final message = _rejection ?? _saveError;
    const small = AppTypography.verifiedMessage;
    return ProcessScaffold.at(
      process,
      onBack: widget.onBack ?? widget.onChangeDestination,
      title: widget.title ?? 'Ingresa el código',
      subtitle: widget.subtitle ?? _sentTo,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OtpField(
              key: const Key('otp_field'),
              note: widget.note,
              pasteLabel: widget.pasteLabel,
              success: _verified,
              onCompleted: (_) {
                if (_canVerify) unawaited(_verify());
              },
              controller: _controller,
              hasError: _rejection != null,
              enabled: _canType,
              focusNode: _codeFocus,
              onChanged: (_) => setState(() {
                if (!_needsNewCode) _rejection = null;
                _saveError = null;
              }),
            ),
            if (message != null && !_verified)
              if (widget.errorTitle case final title?) ...[
                const SizedBox(height: AppSpacing.sm),
                InfoBanner.error(
                  key: const Key('otp_inline_error'),
                  title: title,
                  message: message,
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.xs),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    key: const Key('otp_inline_error'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: AppIcon(
                          LucideIcons.x,
                          size: 14,
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          message,
                          style: AppTypography.fieldMessage.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            if (_expiryLeft case final left? when !_verified) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                left == Duration.zero
                    ? 'El código venció. Pide uno nuevo.'
                    : 'El código vence en ${_clock(left)}',
                key: const Key('otp_expiry'),
                style: small,
              ),
            ],
            // Los mismos avisos que el diseno anterior: sin ellos, tras un
            // codigo gastado la pantalla invitaba a escribir otro.
            if (!_verified && _needsNewCode) ...[
              const SizedBox(height: AppSpacing.xs),
              const MarkupText(
                'Este código ya no sirve: pide otro con **Reenviar**.',
                key: Key('otp_new_code_hint'),
                style: small,
              ),
            ] else if (!_verified)
              if (_hintedAttempts case final left?) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  ContactOtp.attemptsHint(left),
                  key: const Key('otp_attempts_hint'),
                  style: small,
                ),
              ],
          ],
        ),
        if (_verified)
          Column(
            children: [
              const SizedBox(height: AppSpacing.md),
              const VerifiedSeal(),
              const SizedBox(height: AppSpacing.md),
              VerifiedText(
                title: channel.v3Verified,
                message: widget.verifiedValue ?? _destination,
              ),
              if (_advanced) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  key: const Key('otp_continue_button'),
                  label: 'Continuar',
                  showArrow: true,
                  onPressed: _continue,
                ),
              ],
            ],
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              AppTextLink(
                key: const Key('otp_resend_button'),
                label: _resendsExhausted
                    ? OtpVerificationScreen.noMoreResendsLabel
                    : _resendLeft > Duration.zero
                    ? 'Reenviar en ${_resendLeft.inSeconds} s'
                    : widget.resendLabel,
                onPressed: _resendEnabled ? _resend : null,
              ),
              AppTextLink(
                key: const Key('otp_change_destination'),
                label: widget.changeLabel ?? channel.changeLabel,
                onPressed: _isVerifying ? null : widget.onChangeDestination,
              ),
            ],
          ),
          AppButton.primary(
            key: const Key('otp_verify_button'),
            label: 'Verificar',
            showArrow: true,
            isLoading: _isVerifying,
            onPressed: _canVerify ? _verify : null,
          ),
        ],
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    bool showDemoHelpers,
    TextStyle? small, {
    required bool inProcess,
  }) {
    final channel = widget.channel;
    return [
      if (!inProcess) ...[
        InfoBanner.info(
          icon: channel.icon,
          message: '${channel.sentLabel} $_destination',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Código de 6 dígitos',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
      ],
      OtpField(
        success: inProcess && _verified,
        showPaste: inProcess,
        pasteLabel: widget.pasteLabel,
        onCompleted: inProcess
            ? (_) {
                if (_canVerify) unawaited(_verify());
              }
            : null,
        key: const Key('otp_field'),
        controller: _controller,
        hasError: _rejection != null,
        enabled: _canType,
        focusNode: _codeFocus,
        onChanged: (_) => setState(() {
          if (!_needsNewCode) _rejection = null;
          _saveError = null;
        }),
      ),
      if (_verified) ...[
        const SizedBox(height: AppSpacing.sm),
        InfoBanner.success(
          key: const Key('otp_success'),
          message: channel.verifiedBanner,
        ),
      ] else if (_needsNewCode) ...[
        const SizedBox(height: AppSpacing.xs),
        MarkupText(
          'Este código ya no sirve: pide uno nuevo con **Reenviar código**.',
          key: const Key('otp_new_code_hint'),
          style: small,
        ),
      ] else if (_hintedAttempts case final left?) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          ContactOtp.attemptsHint(left),
          key: const Key('otp_attempts_hint'),
          style: small,
        ),
      ],
      if (_expiryLeft case final left? when !_verified) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          left == Duration.zero
              ? 'El código venció. Pide uno nuevo.'
              : 'El código vence en ${_clock(left)}',
          key: const Key('otp_expiry'),
          style: small,
        ),
      ],
      if (AppConfig.demoCodeIncluded && showDemoHelpers && !_verified) ...[
        const SizedBox(height: AppSpacing.xs),
        Center(
          child: Text(
            'Demo: use ${OnboardingDemoSource.demoOtp}.',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ],
      if (_isVerifying && inProcess) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Verificando el código…',
          key: const Key('otp_verifying'),
          style: small,
        ),
      ],
      if (_rejection case final message?) ...[
        const SizedBox(height: AppSpacing.sm),
        InfoBanner.error(
          key: const Key('otp_error'),
          title: widget.errorTitle,
          message: message,
        ),
      ],
      // El codigo estaba bien; lo que fallo fue guardar el dato. Se separa
      // del error de arriba para no mandar a la persona a reescribir un
      // codigo correcto: "Verificar código" vuelve a intentar el guardado.
      if (_saveError case final message?) ...[
        const SizedBox(height: AppSpacing.sm),
        InfoBanner.error(
          key: const Key('otp_save_error'),
          message: message,
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      // Con el dato confirmado ya no hay codigo que reenviar ni dato que
      // cambiar: queda solo seguir, sin esperar al temporizador.
      if (_verified)
        AppButton.success(
          key: const Key('otp_continue_button'),
          label: 'Continuar',
          onPressed: _continue,
        )
      // Las recuperaciones validan solas al completar los seis digitos, sin
      // boton de verificar: quedan los dos enlaces del diseno.
      else if (inProcess)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          children: [
            AppTextLink(
              key: const Key('otp_resend_button'),
              label: _resendLabel,
              onPressed: _resendEnabled ? _resend : null,
            ),
            AppTextLink(
              key: const Key('otp_change_destination'),
              label: widget.changeLabel ?? channel.changeLabel,
              onPressed: _isVerifying ? null : widget.onChangeDestination,
            ),
          ],
        ),
      if (inProcess && !_verified && widget.onNoCode != null) ...[
        const SizedBox(height: AppSpacing.md),
        Center(
          child: AppTextLink(
            key: const Key('otp_no_code'),
            label: '¿No te llegó el código?',
            onPressed: _isVerifying ? null : widget.onNoCode,
          ),
        ),
      ],
      if (!inProcess && !_verified) ...[
        // Con el codigo consumido, reenviar es lo unico que destraba el
        // paso: pasa a ser el boton principal y verificar queda en la fila.
        Row(
          children: [
            Expanded(
              child: _needsNewCode
                  ? _verifyButton(secondary: true)
                  : _resendButton(secondary: true),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton.secondary(
                label: widget.changeLabel ?? channel.changeLabel,
                onPressed: _isVerifying ? null : widget.onChangeDestination,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (_needsNewCode)
          _resendButton(secondary: false)
        else
          _verifyButton(secondary: false),
      ],
    ];
  }

  String get _resendLabel => _resendsExhausted
      ? OtpVerificationScreen.noMoreResendsLabel
      : _resendLeft > Duration.zero
      ? 'Reenviar en ${_resendLeft.inSeconds} s'
      : 'Reenviar código';

  bool get _resendEnabled =>
      !_resendsExhausted &&
      !_isVerifying &&
      !_isResending &&
      _resendLeft == Duration.zero;

  Widget _resendButton({required bool secondary}) {
    final label = _resendLabel;
    // Sin `_isResending`: el boton muestra su propia carga.
    final onPressed =
        _resendsExhausted || _isVerifying || _resendLeft > Duration.zero
        ? null
        : _resend;
    const key = Key('otp_resend_button');
    return secondary
        ? AppButton.secondary(
            key: key,
            label: label,
            isLoading: _isResending,
            onPressed: onPressed,
          )
        : AppButton.primary(
            key: key,
            label: label,
            isLoading: _isResending,
            onPressed: onPressed,
          );
  }

  Widget _verifyButton({required bool secondary}) {
    const label = 'Verificar código';
    final onPressed = _canVerify ? _verify : null;
    const key = Key('otp_verify_button');
    return secondary
        ? AppButton.secondary(
            key: key,
            label: label,
            isLoading: _isVerifying,
            onPressed: onPressed,
          )
        : AppButton.primary(
            key: key,
            label: label,
            isLoading: _isVerifying,
            onPressed: onPressed,
          );
  }
}
