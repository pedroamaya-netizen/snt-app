import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/bcs_liveness_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_verification_providers.dart';

/// Paso 3, primera parte: explica la prueba de vida.
///
/// "Validar mi rostro" esta habilitado de entrada, como en el diseno. La
/// casilla "Consiento que el SAIME procese mi imagen..." se quito el
/// 2026-11-19 a pedido del cliente.
class LivenessConsentScreen extends StatefulWidget {
  /// Crea la pantalla.
  const LivenessConsentScreen({
    required this.process,
    required this.onStart,
    super.key,
    this.onBack,
    this.onSkipVerification,
    this.title = 'Verificación de datos',
    this.subtitle =
        'Con la cámara frontal validamos tu rostro con la cédula de '
        'identidad.',
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Titulo: «Verificación de datos» en el registro y «Confirmación de
  /// datos» en «Recuperar mis datos».
  final String title;

  /// Bajada.
  final String subtitle;

  /// Inicia la prueba de vida.
  final VoidCallback onStart;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Atajo de pruebas del flavor dev: da la identidad por verificada sin
  /// abrir la camara (`AppConfig.identityBypassIncluded`).
  ///
  /// Devuelve el mensaje a mostrar si fallo, o `null` si siguio: en ese caso
  /// el router ya navego. Sin el, o fuera de dev, el boton no existe.
  final Future<String?> Function()? onSkipVerification;

  @override
  State<LivenessConsentScreen> createState() => _LivenessConsentScreenState();
}

class _LivenessConsentScreenState extends State<LivenessConsentScreen> {
  /// `true` mientras corre [LivenessConsentScreen.onSkipVerification].
  bool _skipping = false;

  /// Por que fallo el ultimo atajo.
  String? _skipError;

  Future<void> _skip(Future<String?> Function() skip) async {
    setState(() {
      _skipping = true;
      _skipError = null;
    });
    final error = await skip();
    if (!mounted) return;
    setState(() {
      _skipping = false;
      _skipError = error;
    });
  }

  /// Consejos de `PasoPruebaVida`, en orden.
  static const _tips = [
    'Ubica un lugar con buena iluminación',
    'Evita usar lentes oscuros, gorra o tapabocas',
    'Ubica tu rostro en el óvalo y sigue las indicaciones',
  ];

  @override
  Widget build(BuildContext context) => ProcessScaffold.at(
    widget.process,
    onBack: widget.onBack,
    title: widget.title,
    subtitle: widget.subtitle,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, tip) in _tips.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.brand50,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: AppTypography.stepTipNumber,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(tip, style: AppTypography.stepTip)),
              ],
            ),
          ],
        ],
      ),
      const InfoBanner.info(
        message:
            'Tu imagen no será registrada, validaremos la información con el '
            'SAIME.',
      ),
      AppButton.primary(
        key: const Key('liveness_start_button'),
        label: 'Validar mi rostro',
        icon: LucideIcons.camera,
        showArrow: true,
        onPressed: widget.onStart,
      ),
      // La constante va primero: en staging y prod el compilador elimina el
      // boton y su texto.
      if (AppConfig.identityBypassIncluded)
        if (widget.onSkipVerification case final skip?) ...[
          AppButton.ghost(
            key: const Key('liveness_skip_button'),
            label: 'Saltar verificación (solo desarrollo)',
            isLoading: _skipping,
            onPressed: _skipping ? null : () => unawaited(_skip(skip)),
          ),
          if (_skipError case final message?)
            InfoBanner.error(message: message),
        ],
    ],
  );
}

/// Paso 3, segunda parte: la captura en vivo.
///
/// Pide el permiso de camara antes de montar la vista: si se monta primero y el
/// permiso se niega, el usuario ve una pantalla negra y no entiende por que.
class LivenessCaptureScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const LivenessCaptureScreen({
    required this.process,
    required this.onOutcome,
    super.key,
    this.document,
    this.onBack,
    this.onOpenSettings,
    this.onVerified,
    this.verifier,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Cuanto se ve "Identidad validada" antes de seguir (`PasoPruebaVida`).
  static const verifiedFor = Duration(seconds: 2);

  /// Documento con el que se pide la verificacion a SAIME.
  ///
  /// Lo resuelve el router a partir de lo que el flujo ya reunio: la cedula que
  /// la persona escribio, o la de su perfil. Llega armado y no se deduce aca
  /// para que la pantalla se pueda montar en un test sin el flujo entero.
  ///
  /// `null` significa que no se pudo interpretar; la pantalla lo dice en vez de
  /// mandar un documento invalido que el backend rechazaria con un 400 mudo.
  final IdentityDocument? document;

  /// Se llama con el desenlace de la prueba.
  final ValueChanged<LivenessOutcome> onOutcome;

  /// Se llama con la verificacion aprobada, justo antes de [onOutcome].
  ///
  /// Va aparte de [onOutcome] porque solo el camino aprobado trae datos de
  /// SAIME.
  final ValueChanged<FaceVerification>? onVerified;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Abre los Ajustes del sistema, si el permiso quedo denegado para siempre.
  final VoidCallback? onOpenSettings;

  /// De donde salen la transaccion y su desenlace. `null` usa
  /// `identityVerificationRepositoryProvider` (`/api/saime/verifications`).
  ///
  /// La reactivacion lo reemplaza: crea la verificacion con la referencia de
  /// su proceso y pregunta el desenlace al proceso, no al SAIME.
  final IdentityVerificationRepository? verifier;

  @override
  ConsumerState<LivenessCaptureScreen> createState() =>
      _LivenessCaptureScreenState();
}

class _LivenessCaptureScreenState extends ConsumerState<LivenessCaptureScreen> {
  _CaptureState _state = _CaptureState.checkingEnvironment;
  bool _running = false;
  int _flowAttempt = 0;

  /// Mensaje del backend para los estados que lo tienen.
  String? _errorMessage;

  /// Transaccion en curso. Se conserva para repetir la captura sin crear otra.
  String? _transactionCode;

  /// Capturas ya intentadas sobre [_transactionCode].
  ///
  /// El proveedor permite repetir ante `PoorQuality` —ilimitadas dentro de 10
  /// minutos— y ante `NotVerifiable` —hasta 3—. Se toma el limite mas estricto
  /// para las dos: es el unico que no depende de un reloj, y tres capturas
  /// fallidas seguidas ya dicen que el camino no es repetir.
  int _captureAttempts = 0;

  /// Tope de capturas sobre la misma transaccion.
  static const _maxCaptureAttempts = 3;

  /// Espera entre "Identidad validada" y el aviso del desenlace.
  Timer? _verifiedTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_startVerification());
  }

  @override
  void dispose() {
    _verifiedTimer?.cancel();
    super.dispose();
  }

  /// Muestra "Identidad validada" en el lugar y, a los
  /// [LivenessCaptureScreen.verifiedFor], entrega el exito. El prototipo no
  /// tiene pantalla de exito: la confirmacion es el sello sobre el visor.
  void _succeed() {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _state = _CaptureState.verified);
    _verifiedTimer?.cancel();
    _verifiedTimer = Timer(LivenessCaptureScreen.verifiedFor, () {
      if (mounted) widget.onOutcome(LivenessOutcome.success);
    });
  }

  /// Cadencia con la que se consulta el desenlace, y cuanto se insiste.
  ///
  /// El backend no documenta cuanto tarda SAIME en resolver una verificacion,
  /// asi que los numeros son una eleccion nuestra: consultar cada 2 s durante
  /// medio minuto. Es suficiente para un proceso que ya termino de capturar, y
  /// acotado para no dejar a alguien mirando un spinner indefinido.
  static const _pollInterval = Duration(seconds: 2);

  /// Cuantas veces se consulta antes de darse por vencido.
  static const _maxPolls = 15;

  Future<void> _startVerification() async {
    if (_running) {
      _trace('inicio ignorado: ya existe una ejecucion activa');
      return;
    }
    _flowAttempt++;
    _running = true;
    _trace('inicio del flujo');

    if (mounted) {
      setState(() => _state = _CaptureState.checkingEnvironment);
    }

    // Antes de crear nada en SAIME se mira el entorno. Va despues de marcar
    // `_running` para que un doble toque no lance dos consultas. Corre con o
    // sin sesion: la reactivacion pendiente no la frena el router.
    final canContinue = await ref
        .read(environmentCheckProvider.notifier)
        .checkBeforeSensitive();
    if (!mounted) return;
    if (!canContinue) {
      _trace('flujo detenido: el entorno no permite continuar');
      _stopForEnvironment();
      return;
    }

    final document = widget.document;
    if (document == null) {
      _trace('flujo detenido: documento ausente');
      _running = false;
      setState(() => _state = _CaptureState.missingDocument);
      return;
    }

    // 1. Se crea la transaccion en SAIME. El `code` que devuelve es lo que abre
    //    la camara; sin el no hay nada que mostrarle al SDK.
    setState(() => _state = _CaptureState.creatingTransaction);
    final repository = _verifier;
    _trace('backend: solicitando creacion de transaccion con $document');

    final started = await repository.start(document);
    if (!mounted) return;

    final String code;
    switch (started) {
      case Success(:final value):
        code = value.code;
        _transactionCode = code;
        _captureAttempts = 0;
        _trace('backend: transaccion creada; $value');
      case Error(:final failure):
        _trace(
          'backend: no creo la transaccion; '
          'failure=${failure.runtimeType}, message=${failure.message}',
        );
        _running = false;
        setState(() {
          _errorMessage = failure.message;
          _state = _CaptureState.startFailed;
        });
        return;
    }

    // 2. Se abre BCS con ese codigo.
    await _openSdk(code);
  }

  /// Deja la pantalla en el error de inicio con el mensaje de la operacion
  /// frenada, y libera `_running` para que se pueda reintentar.
  void _stopForEnvironment() {
    _running = false;
    setState(() {
      _errorMessage = environmentStoppedMessage;
      _state = _CaptureState.startFailed;
    });
  }

  /// Abre la camara de BCS con [code] y decide segun lo que devuelva.
  ///
  /// Se separa de [_startVerification] porque se invoca dos veces: la primera
  /// tras crear la transaccion, y despues cada vez que SAIME pide repetir la
  /// captura. En el segundo caso **no se crea una transaccion nueva**: el
  /// proveedor deja la misma abierta justamente para eso.
  Future<void> _openSdk(String code) async {
    _running = true;
    // El primer intento ya se miro en `_startVerification`; solo un reintento
    // pedido por SAIME vuelve a consultar el entorno.
    if (_captureAttempts >= 1) {
      final canContinue = await ref
          .read(environmentCheckProvider.notifier)
          .checkBeforeSensitive();
      if (!mounted) return;
      if (!canContinue) {
        _trace('sdk: reintento detenido: el entorno no permite continuar');
        _stopForEnvironment();
        return;
      }
    }
    _captureAttempts++;
    _trace('sdk: apertura solicitada; captureAttempt=$_captureAttempts');
    setState(() => _state = _CaptureState.openingSdk);
    final service = ref.read(bcsLivenessServiceProvider);

    try {
      try {
        _trace('sdk: configurando colores');
        await service.setColors(AppColors.navy, AppColors.textOnDark);
        _trace('sdk: colores configurados');
      } on Object catch (error, stackTrace) {
        _trace(
          'sdk: fallo no bloqueante en setColors: ${error.runtimeType}',
          stackTrace: stackTrace,
        );
        // El estilo es accesorio: un fallo al aplicarlo no debe impedir que la
        // persona complete la prueba de vida.
      }

      _trace('sdk: invocando faceVerify');
      final result = await service.verify(code);
      _trace('sdk: faceVerify termino con result=${result.name}');
      if (!mounted) return;

      switch (result) {
        case BcsVerificationResult.done:
          _trace('sdk: captura terminada; comienza consulta al backend');
          // 3. La captura termino, pero eso **no** dice si SAIME reconocio a la
          //    persona: hay que preguntarlo.
          await _resolveOutcome(code);
          return;
        case BcsVerificationResult.canceled:
          _trace('sdk: captura cancelada por la persona');
          _running = false;
          final onBack = widget.onBack;
          if (onBack != null) {
            onBack();
          } else {
            widget.onOutcome(LivenessOutcome.failed);
          }
          return;
        case BcsVerificationResult.permissionsError:
          _trace('sdk: rechazo por permisos');
          _running = false;
          setState(() => _state = _CaptureState.permissionsDenied);
          return;
        case BcsVerificationResult.connectionError:
          _trace('sdk: error de conexion reportado por BCS');
          _running = false;
          widget.onOutcome(LivenessOutcome.unavailable);
          return;
        case BcsVerificationResult.transactionNotFound:
          _trace('sdk: transaccion no encontrada o vencida');
          _running = false;
          setState(() => _state = _CaptureState.transactionNotFound);
          return;
      }
    } on Object catch (error, stackTrace) {
      _trace(
        'sdk: excepcion al abrir BCS: ${error.runtimeType}',
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      _running = false;
      setState(() => _state = _CaptureState.sdkError);
    }
  }

  /// Vuelve a empezar tras un fallo.
  ///
  /// Limpia el cerrojo y el mensaje: `_startVerification` corta de entrada si
  /// `_running` sigue en `true`, y sin esto el boton "Reintentar" no haria
  /// nada. Empieza de cero a proposito —incluida la transaccion— porque la
  /// anterior quedo en un estado que no se pudo confirmar.
  void _retry() {
    _trace('usuario solicito reiniciar el flujo');
    setState(() => _errorMessage = null);
    unawaited(_startVerification());
  }

  /// Consulta el desenlace hasta que SAIME deje de responder `PENDING`.
  ///
  /// **Un estado que no se reconoce nunca se toma como aprobado.** Es una
  /// verificacion de identidad: si el backend devuelve algo que esta app no
  /// entiende, la respuesta correcta es no dejar pasar. Lo mismo si se agota la
  /// espera: sale como `unavailable`, que le ofrece reintentar, y no como
  /// `failed`, que afirmaria que la persona no es quien dice.
  Future<void> _resolveOutcome(String code) async {
    setState(() => _state = _CaptureState.checkingResult);
    _trace('backend: comienza polling del resultado');

    for (var attempt = 0; attempt < _maxPolls; attempt++) {
      _trace('backend: polling intento ${attempt + 1}/$_maxPolls');
      final result = await _verifier.status(code);
      if (!mounted) return;

      switch (result) {
        case Success(:final value):
          _trace('backend: polling respondio $value');
          // SAIME pide repetir la captura: la transaccion sigue abierta y se
          // reutiliza. Se ofrece el reintento en vez de reabrir la camara sola,
          // que seria una camara apareciendo sin que nadie la pidiera.
          if (value.allowsAnotherCapture) {
            _trace('backend: solicita repetir la captura');
            _running = false;
            setState(() {
              _errorMessage = _retryReason(value.result);
              _state = _captureAttempts >= _maxCaptureAttempts
                  ? _CaptureState.retriesExhausted
                  : _CaptureState.retryableCapture;
            });
            return;
          }

          if (!value.isPending) {
            _trace(
              'backend: resultado definitivo; approved=${value.isApproved}',
            );
            _running = false;
            if (value.isApproved) {
              widget.onVerified?.call(value);
              _succeed();
            } else {
              widget.onOutcome(LivenessOutcome.failed);
            }
            return;
          }
        case Error(:final failure):
          _trace(
            'backend: fallo al consultar resultado; '
            'failure=${failure.runtimeType}, message=${failure.message}',
          );
          _running = false;
          setState(() {
            _errorMessage = failure.message;
            _state = _CaptureState.resultFailed;
          });
          return;
      }

      await Future<void>.delayed(_pollInterval);
      if (!mounted) return;
    }

    _running = false;
    _trace('backend: polling agotado sin resultado definitivo');
    widget.onOutcome(LivenessOutcome.unavailable);
  }

  IdentityVerificationRepository get _verifier =>
      widget.verifier ?? ref.read(identityVerificationRepositoryProvider);

  void _trace(String message, {StackTrace? stackTrace}) {
    debugLog(
      'identity.flow',
      'flow=$_flowAttempt $message',
      stackTrace: stackTrace,
    );
  }

  /// Por que SAIME pide repetir la captura, en palabras del usuario.
  ///
  /// Los dos motivos se corrigen de forma distinta: uno es la luz, el otro la
  /// posicion de la cara. Un mensaje unico dejaria a la persona repitiendo el
  /// mismo error.
  String _retryReason(FaceVerificationResult result) => switch (result) {
    FaceVerificationResult.poorQuality =>
      'La imagen no tuvo calidad suficiente. Busca un lugar con buena luz y '
          'evita el contraluz.',
    _ =>
      'No pudimos verificar la captura. Mantén el rostro dentro del marco '
          'y sigue las indicaciones en pantalla.',
  };

  /// Repite la captura sobre la transaccion que ya existe.
  ///
  /// **No crea una transaccion nueva**: ante `PoorQuality` y `NotVerifiable` el
  /// proveedor deja la misma abierta justamente para permitir otro intento, y
  /// crear otra desperdiciaria los intentos que esa todavia tiene.
  void _retryCapture() {
    // Una apertura en curso (doble toque mientras se revisa el entorno): el
    // segundo toque no abre otra camara.
    if (_running) return;
    final code = _transactionCode;
    if (code == null) {
      _retry();
      return;
    }

    setState(() => _errorMessage = null);
    unawaited(_openSdk(code));
  }

  /// Lo que dice la pantalla en cada estado, para las dos vistas.
  _CaptureStatus get _status => switch (_state) {
    _CaptureState.checkingEnvironment => const _CaptureStatus(
      title: 'Preparando prueba de vida',
      message: 'Estamos comprobando tu teléfono.',
      loading: true,
    ),
    _CaptureState.openingSdk => const _CaptureStatus(
      title: 'Abriendo la cámara',
      message: 'La validación segura aparecerá en unos segundos.',
      loading: true,
    ),
    _CaptureState.creatingTransaction => const _CaptureStatus(
      title: 'Preparando la verificación',
      message: 'Estamos registrando tu solicitud ante el SAIME.',
      loading: true,
    ),
    _CaptureState.checkingResult => const _CaptureStatus(
      icon: LucideIcons.refreshCw,
      title: 'Captura completada',
      message:
          'Estamos confirmando el resultado con el SAIME. '
          'Puede tardar unos segundos.',
      loading: true,
    ),
    _CaptureState.verified => const _CaptureStatus(
      icon: LucideIcons.circleCheck,
      title: 'Identidad validada',
      message: 'Tu rostro coincide con tu cédula.',
    ),
    _CaptureState.missingDocument => _CaptureStatus(
      icon: LucideIcons.idCard,
      title: 'Falta tu documento de identidad',
      message:
          'No pudimos determinar tu cédula para iniciar la verificación. '
          'Vuelve atrás y revisa los datos.',
      onBack: widget.onBack,
    ),
    _CaptureState.startFailed => _CaptureStatus(
      icon: LucideIcons.cloudOff,
      title: 'No pudimos iniciar la verificación',
      message: _errorMessage ?? 'Inténtalo de nuevo en unos minutos.',
      onRetry: _retry,
      onBack: widget.onBack,
    ),
    _CaptureState.resultFailed => _CaptureStatus(
      icon: LucideIcons.cloudOff,
      title: 'No pudimos confirmar el resultado',
      message: _errorMessage ?? 'Inténtalo de nuevo en unos minutos.',
      onRetry: _retry,
      onBack: widget.onBack,
    ),
    // El reintento vuelve a abrir la camara sobre la **misma** transaccion:
    // es lo que el proveedor habilita al dejarla en `InProgress`.
    _CaptureState.retryableCapture => _CaptureStatus(
      icon: LucideIcons.scan,
      title: 'Repitamos la captura',
      message: _errorMessage ?? 'Vuelve a intentarlo.',
      onRetry: _retryCapture,
      onBack: widget.onBack,
    ),
    _CaptureState.retriesExhausted => _CaptureStatus(
      icon: LucideIcons.circleMinus,
      title: 'Agotamos los intentos de captura',
      message:
          'Probamos varias veces y no fue posible completar la prueba. '
          'Intenta más tarde, desde un lugar con mejor luz.',
      onBack: widget.onBack,
    ),
    _CaptureState.permissionsDenied => _CaptureStatus(
      icon: LucideIcons.cameraOff,
      title: 'Necesitamos cámara y micrófono',
      message:
          'La prueba de vida necesita los dos permisos. Habilítalos desde los '
          'Ajustes del teléfono y vuelve a intentarlo.',
      onOpenSettings: widget.onOpenSettings,
      onBack: widget.onBack,
    ),
    // Reintentar arranca de cero con una transaccion nueva: la que BCS no
    // encontro no sirve para un segundo intento.
    _CaptureState.transactionNotFound => _CaptureStatus(
      icon: LucideIcons.circleAlert,
      title: 'No se pudo completar la verificación',
      message:
          'Intenta nuevamente. Si el error continúa, comunícate con el '
          'personal de soporte.',
      onRetry: _retry,
      onBack: widget.onBack,
    ),
    _CaptureState.sdkError => _CaptureStatus(
      icon: LucideIcons.circleAlert,
      title: 'No pudimos abrir la cámara',
      message: 'Inténtalo de nuevo en unos segundos.',
      onRetry: _retry,
      onBack: widget.onBack,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final status = _status;
    return _CaptureV3(
      process: widget.process,
      status: status,
      verified: _state == _CaptureState.verified,
      onClose: widget.onBack,
    );
  }
}

/// Lo que dice la captura en un estado.
class _CaptureStatus {
  const _CaptureStatus({
    required this.title,
    required this.message,
    this.icon,
    this.loading = false,
    this.onRetry,
    this.onBack,
    this.onOpenSettings,
  });

  final String title;
  final String message;
  final AppIconData? icon;
  final bool loading;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final VoidCallback? onOpenSettings;
}

/// Vista v3 de la captura (`PasoPruebaVida` con la camara): pantalla clara y
/// solo el visor oscuro, con el ovalo, el arco amarillo de avance y, al
/// validar, el sello encima.
class _CaptureV3 extends StatelessWidget {
  const _CaptureV3({
    required this.process,
    required this.status,
    required this.verified,
    this.onClose,
  });

  final ProcessStep process;
  final _CaptureStatus status;
  final bool verified;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final progress = verified ? 1.0 : (status.loading ? 0.62 : 0.18);
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Paso ${process.step} de ${process.total}',
                style: AppTypography.stepLabel,
              ),
              const SizedBox(height: AppSpacing.lg),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.headerCurve),
                child: AspectRatio(
                  aspectRatio: 382 / 500,
                  child: ColoredBox(
                    color: AppColors.neutral900,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AppIcon(
                          LucideIcons.user,
                          size: 150,
                          color: AppColors.textOnDark.withValues(
                            alpha: verified ? 0.25 : 0.15,
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: 0.65,
                          heightFactor: 0.66,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            decoration: ShapeDecoration(
                              shape: OvalBorder(
                                side: BorderSide(
                                  color: verified
                                      ? Colors.transparent
                                      : AppColors.textOnDark.withValues(
                                          alpha: 0.55,
                                        ),
                                  width: 2,
                                ),
                              ),
                              color: verified
                                  ? AppColors.success.withValues(alpha: 0.15)
                                  : AppColors.textOnDark.withValues(
                                      alpha: 0.05,
                                    ),
                            ),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: 0.70,
                          heightFactor: 0.69,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: progress),
                            duration: const Duration(milliseconds: 1600),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) => CustomPaint(
                              painter: _ArcPainter(
                                progress: value,
                                verified: verified,
                              ),
                            ),
                          ),
                        ),
                        if (verified)
                          const Positioned.fill(
                            child: ColoredBox(
                              color: AppColors.scrim,
                              child: Center(child: VerifiedSeal(size: 88)),
                            ),
                          ),
                        if (!verified && onClose != null)
                          Positioned(
                            top: AppSpacing.sm,
                            left: AppSpacing.sm,
                            child: AppBackButton(
                              onPressed: onClose!,
                              tone: AppBackButtonTone.dark,
                              close: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (verified)
                VerifiedText(title: status.title, message: status.message)
              else
                Semantics(
                  liveRegion: true,
                  child: Column(
                    children: [
                      Text(
                        status.title,
                        textAlign: TextAlign.center,
                        style: AppTypography.captureTitle,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        status.message,
                        textAlign: TextAlign.center,
                        style: AppTypography.verifiedMessage,
                      ),
                    ],
                  ),
                ),
              if (status.onOpenSettings != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  label: 'Abrir ajustes',
                  onPressed: status.onOpenSettings,
                ),
              ],
              if (status.onRetry != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  label: 'Intentar de nuevo',
                  showArrow: true,
                  onPressed: status.onRetry,
                ),
              ],
              if (!verified && !status.loading && status.onBack != null) ...[
                const SizedBox(height: AppSpacing.xs),
                AppButton.ghost(label: 'Volver', onPressed: status.onBack),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Arco del ovalo: avanza en amarillo y se completa en verde al validar.
class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress, required this.verified});

  final double progress;
  final bool verified;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = verified ? 3 : 2
      ..color = verified ? AppColors.statusOnDark : AppColors.yellow;
    // Empieza arriba, como el `strokeDashoffset` del prototipo.
    canvas.drawArc(
      Offset.zero & size,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0, 1),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress || old.verified != verified;
}

/// Desenlace fallido de la prueba de vida (`ob-saime-result`): solo para
/// fallas. El exito se confirma en la propia captura.
class LivenessFailureView extends StatelessWidget {
  /// Crea la vista.
  const LivenessFailureView({
    required this.process,
    required this.outcome,
    required this.onRetry,
    super.key,
    this.onBack,
    this.forUpdate = false,
    this.onClaim,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Como fallo: `unavailable` (el SAIME no respondio) o `failed`.
  final LivenessOutcome outcome;

  /// Vuelve a la camara.
  final VoidCallback onRetry;

  /// Vuelve a explicar la prueba, cuando el SAIME respondio que no coincide.
  final VoidCallback? onBack;

  /// "Generar un reclamo", en "Recuperar mis datos" (`rd-resultado`).
  final VoidCallback? onClaim;

  /// `true` en "ya tengo usuario" (`ob-ex-saime-result`): sus propios textos,
  /// sin el numero de paso. La validacion es solo con el SAIME: los botones de
  /// "Validacion asistida" del prototipo no van.
  final bool forUpdate;

  @override
  Widget build(BuildContext context) {
    final unavailable = outcome == LivenessOutcome.unavailable;
    final onBack = this.onBack;
    return ProcessScaffold.at(
      process,
      showsStepLabel: !forUpdate,
      children: [
        OutcomeView(
          tone: unavailable ? OutcomeTone.pending : OutcomeTone.error,
          title: switch ((forUpdate, unavailable)) {
            (true, true) => 'Servicio del SAIME no disponible',
            (true, false) => 'No hubo coincidencia',
            (false, true) => 'El SAIME no responde',
            (false, false) => 'Validación incorrecta',
          },
          message: switch ((forUpdate, unavailable)) {
            (true, true) =>
              'No está disponible en este momento. Intenta más tarde.',
            (true, false) =>
              'La prueba de vida no pudo verificar tu identidad con el SAIME.',
            (false, true) when onClaim != null =>
              'Intenta de nuevo en unos minutos.',
            (false, true) =>
              'Tu avance quedó guardado. Intenta de nuevo en unos minutos.',
            (false, false) =>
              'Tu rostro no coincide con la cédula de identidad. Inténtalo '
                  'nuevamente.',
          },
        ),
        AppButton.primary(
          key: const Key('liveness_failure_retry'),
          label: forUpdate && !unavailable ? 'Reintentar' : 'Intentar de nuevo',
          showArrow: true,
          onPressed: onRetry,
        ),
        if (forUpdate && !unavailable && onBack != null)
          AppButton.ghost(
            key: const Key('liveness_failure_back'),
            label: 'Volver',
            onPressed: onBack,
          ),
        if (onClaim case final onClaim?)
          AppButton.secondary(
            key: const Key('liveness_failure_claim'),
            label: 'Generar un reclamo',
            onPressed: onClaim,
          ),
      ],
    );
  }
}

enum _CaptureState {
  checkingEnvironment,
  verified,
  creatingTransaction,
  openingSdk,
  checkingResult,
  missingDocument,
  startFailed,
  resultFailed,
  retryableCapture,
  retriesExhausted,
  permissionsDenied,
  transactionNotFound,
  sdkError,
}
