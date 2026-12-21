import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/camera_capture_view.dart';
import 'package:seniat/core/widgets/certificate_key_rules.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// Pasos de la solicitud: la cedula, la clave (con ellos el core registra en
/// Apacuana y devuelve el `customerId`) y, solo si esta version trae fe de
/// vida, la fe de vida. El paso de la clave se llama `pin` por el campo del
/// contrato.
///
/// La solicitud va sin fe de vida (decision del 18-nov): sin lanzador de fe
/// de vida (`livenessAvailable` en `false`, lo normal) son DOS pasos, cedula y
/// clave, y al enviar termina. Con la simulacion (`APACUANA_LIVENESS=
/// simulated`) la fe de vida va despues del alta, con el `customerId`. Con la
/// local de la DEMO (`livenessBeforeSubmit`) se muestra antes de enviar, pero
/// la foto se descarta y no viaja: cedula, clave, fe de vida y enviar.
enum _Step { idDocument, pin, liveness }

/// Solicitar el certificado de facturacion, abierta por el QR de la web.
///
/// La clave son las pantallas "Certificado: clave en la app" y "clave lista
/// para enviar" del Figma de facturacion (nodos 6297:768 y 6297:990), con las
/// reglas del core (`ReglasPin`, ce460ee) donde el Figma admite acentos y
/// cualquier simbolo. La foto de la cedula y la fe de vida no estan en el
/// Figma: son los recaudos de Apacuana, adaptados al lenguaje de la pantalla
/// de la clave. Al enviar la clave, la web pasa sola a "en revision"
/// (6297:1226).
///
/// La fe de vida, si hay, la hace [onStartLiveness] con el `customerId`: el
/// SDK de Apacuana cuando llegue y, mientras tanto, la simulacion local
/// (`liveness_simulated/`). Ninguna foto pasa por esta pantalla.
///
/// No navega: [onSubmit] confirma la biometria y pide el certificado;
/// [onDone] decide a donde volver.
class CertificateRequestScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CertificateRequestScreen({
    required this.request,
    required this.onSubmit,
    required this.cameraFactory,
    required this.onStartLiveness,
    super.key,
    this.livenessAvailable = true,
    this.livenessBeforeSubmit = false,
    this.onRetry,
    this.onDone,
    this.onViewStatus,
    this.onBack,
  });

  /// La solicitud que abrio el QR, mientras carga o con su error.
  final AsyncValue<CertificateAppRequest> request;

  /// Pide el certificado. Devuelve el certificado en tramite, con el
  /// `customerId`, o el fallo con el mensaje a mostrar.
  final Future<Result<CertificateEnrollment>> Function(
    CertificateApplication application,
  )
  onSubmit;

  /// Crea la camara de la foto de la cedula. La libera la vista de la camara.
  final CameraFacade Function() cameraFactory;

  /// Hace la fe de vida de Apacuana para el registro `customerId`. Con
  /// [livenessBeforeSubmit] aun no hay registro y `customerId` va vacio.
  final Future<LivenessResult> Function(String customerId) onStartLiveness;

  /// `false` si esta version no trae fe de vida: la solicitud tiene dos
  /// pasos (cedula y clave) y termina al enviar.
  final bool livenessAvailable;

  /// `true` si la fe de vida va ANTES de enviar (la local de la DEMO): el
  /// alta se envia una sola vez, al final, y la foto se descarta. `false`:
  /// se envia tras la clave y la fe de vida va despues, con el `customerId`.
  final bool livenessBeforeSubmit;

  /// "Ver el estado del certificado", con la solicitud ya enviada.
  final VoidCallback? onViewStatus;

  /// Vuelve a leer la solicitud tras un error.
  final VoidCallback? onRetry;

  /// "Ir al inicio", con la solicitud ya enviada o sin nada que hacer.
  final VoidCallback? onDone;

  /// Accion de volver desde el primer paso.
  final VoidCallback? onBack;

  @override
  State<CertificateRequestScreen> createState() =>
      _CertificateRequestScreenState();
}

class _CertificateRequestScreenState extends State<CertificateRequestScreen> {
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();
  _Step _step = _Step.idDocument;
  Uint8List? _idDocument;
  bool _custody = false;

  /// El certificado que dejo el alta. Con el, la clave ya se envio y solo
  /// falta la fe de vida.
  CertificateEnrollment? _enrollment;
  bool _livenessDone = false;
  bool _livenessRunning = false;
  String? _livenessError;

  /// La fe de vida local (solo DEMO) ya se tomo. Solo es una marca: la foto
  /// se descarta apenas termina la captura y nunca se guarda aqui.
  bool _selfieTaken = false;

  /// La camara de la cedula, o `null`. Se crea una por captura: la vista de
  /// la camara la libera al cerrarse.
  CameraFacade? _camera;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  bool get _pinReady =>
      CertificateKeyRule.allSatisfiedBy(_pin.text) &&
      _pin.text == _confirmation.text;

  bool get _canSubmit => !_submitting && _pinReady && _custody;

  void _openCamera() => setState(() {
    _error = null;
    _camera = widget.cameraFactory();
  });

  void _closeCamera() => setState(() => _camera = null);

  void _captured(Uint8List bytes) => setState(() {
    _camera = null;
    // El core rechaza la cedula de 4 MB o mas. No hay con que recomprimir un
    // JPEG sin sumar un paquete: se pide tomarla de nuevo en vez de enviarla.
    if (bytes.length >= CertificateApplication.maxIdDocumentBytes) {
      _idDocument = null;
      _error =
          'La foto de la cédula pesa demasiado (más de 4 MB). Tómala de '
          'nuevo, con la cédula un poco más lejos.';
      return;
    }
    _idDocument = bytes;
  });

  Future<void> _startLiveness() async {
    final before = widget.livenessBeforeSubmit;
    // Antes del alta no hay `customerId`: la fe de vida local no lo usa.
    final customerId = before ? '' : _enrollment?.customerId;
    if (customerId == null || _livenessRunning) return;
    setState(() {
      _livenessRunning = true;
      _livenessError = null;
    });
    final result = await widget.onStartLiveness(customerId);
    if (!mounted) return;
    setState(() {
      _livenessRunning = false;
      switch (result.outcome) {
        case LivenessOutcome.verified when before:
          _selfieTaken = true;
        case LivenessOutcome.verified:
          _livenessDone = true;
        case LivenessOutcome.canceled:
          break;
        case LivenessOutcome.unavailable:
          _livenessError =
              'La verificación de identidad de Apacuana todavía no está '
              'disponible en esta versión de la app.';
        case LivenessOutcome.rejected ||
            LivenessOutcome.expired ||
            LivenessOutcome.failed:
          _livenessError =
              result.message ??
              'No pudimos verificar tu identidad. Inténtalo de nuevo.';
      }
    });
  }

  void _goTo(_Step step) => setState(() {
    _step = step;
    _error = null;
  });

  Future<void> _submit() async {
    final idDocument = _idDocument;
    if (!_canSubmit || idDocument == null) return;
    if (widget.livenessBeforeSubmit && !_selfieTaken) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final result = await widget.onSubmit(
      CertificateApplication(
        idDocument: idDocument,
        pin: _pin.text,
        acceptsCustody: _custody,
      ),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      switch (result) {
        case Success(:final value):
          _enrollment = value;
          // Ni la clave ni la foto se quedan en la pantalla despues del envio.
          _pin.clear();
          _confirmation.clear();
          _idDocument = null;
          _selfieTaken = false;
          if (widget.livenessBeforeSubmit || !widget.livenessAvailable) {
            // Sin fe de vida, o ya hecha: no queda nada por hacer en la app.
            _livenessDone = true;
          } else {
            _step = _Step.liveness;
          }
        case Error(:final failure):
          _error = failure.message;
      }
    });
  }

  // Cualquier error tiene que poder descartarse al editar.
  void _edited(String _) => setState(() => _error = null);

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    if (camera != null) return _cameraView(camera);

    final request = widget.request;
    final value = request.value;
    // Una vez enviada la clave no se vuelve atras: el alta ya existe.
    final canStepBack =
        _enrollment == null &&
        value != null &&
        value.isWaitingForApp &&
        _step != _Step.idDocument;
    return InternalScaffold(
      eyebrow: 'Facturación electrónica',
      title: 'Certificado de facturación',
      subtitle: value == null ? null : _holderLine(value),
      onBack: canStepBack
          ? () => _goTo(_Step.values[_step.index - 1])
          : widget.onBack,
      children: switch (request) {
        AsyncData(:final value)
            when _livenessDone ||
                (_enrollment == null && !value.isWaitingForApp) =>
          _outcome(value),
        AsyncData() => switch (_step) {
          _Step.idDocument => _idDocumentStep(),
          _Step.pin => _pinStep(),
          // Sin fe de vida no hay tercer paso: el envio ya cerro la solicitud.
          _Step.liveness =>
            widget.livenessBeforeSubmit
                ? _localLivenessStep()
                : _livenessStep(),
        },
        AsyncError(:final error) => [
          InfoBanner.error(
            key: const Key('certificate_request_load_error'),
            message: failureOf(error).message,
          ),
          AppButton.secondary(
            key: const Key('certificate_request_retry'),
            label: 'Reintentar',
            onPressed: widget.onRetry,
          ),
        ],
        _ => const [SeniatLoadingView(title: 'Leyendo el código…')],
      },
    );
  }

  String _holderLine(CertificateAppRequest request) {
    final holder = request.holderName;
    return holder == null
        ? 'Para el RIF ${request.taxId}'
        : 'Para $holder · ${request.taxId}';
  }

  Widget _cameraView(CameraFacade camera) => Scaffold(
    backgroundColor: AppColors.overlayDark,
    body: CameraCaptureView(
      key: const Key('certificate_request_id_camera'),
      facade: camera,
      lens: CameraLens.back,
      shape: CameraFrameShape.card,
      caption: 'Encuadra el frente de tu cédula',
      hint: 'Sin reflejos, sobre un fondo liso y con buena luz.',
      captureLabel: 'Tomar la foto',
      onBack: _closeCamera,
      onCaptured: _captured,
    ),
  );

  int get _stepCount => widget.livenessAvailable ? 3 : 2;

  Widget _stepHeader(_Step step, String title) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xxs,
    children: [
      Text(
        'Paso ${step.index + 1} de $_stepCount',
        key: Key('certificate_request_step_${step.index + 1}'),
        style: AppTypography.stepLabel,
      ),
      Text(title, style: AppTypography.sectionTitle),
    ],
  );

  List<Widget> _idDocumentStep() {
    final photo = _idDocument;
    return [
      _stepHeader(_Step.idDocument, 'Foto de tu cédula'),
      const Text(
        'Toma una foto del frente de tu cédula de identidad. Se envía con la '
        'solicitud al ente certificador.',
        style: AppTypography.paragraph,
      ),
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('certificate_request_id_error'),
          message: error,
        ),
      if (photo == null) ...[
        const _Tips(labels: ['Sin reflejos', 'Fondo liso', 'Buena luz']),
        AppButton.primary(
          key: const Key('certificate_request_id_take'),
          label: 'Tomar la foto',
          icon: LucideIcons.camera,
          onPressed: _openCamera,
        ),
      ] else ...[
        _PhotoPreview(
          key: const Key('certificate_request_id_preview'),
          bytes: photo,
          aspectRatio: 1.586,
          semanticLabel: 'Foto de tu cédula',
        ),
        AppButton.primary(
          key: const Key('certificate_request_id_next'),
          label: 'Usar esta foto',
          showArrow: true,
          onPressed: () => _goTo(_Step.pin),
        ),
        AppButton.secondary(
          key: const Key('certificate_request_id_retake'),
          label: 'Tomar otra',
          icon: LucideIcons.camera,
          onPressed: _openCamera,
        ),
      ],
    ];
  }

  List<Widget> _pinStep() => [
    _stepHeader(_Step.pin, 'Clave del certificado'),
    const InfoBanner.success(
      key: Key('certificate_request_biometric_ok'),
      title: 'Identificación biométrica validada',
      message:
          'La app usa tu identificación biométrica del registro: no '
          'tienes que repetirla.',
    ),
    const Text(
      'Tu clave protege tu certificado de facturación electrónica. Para '
      'firmar no la escribes: cada factura, nota o comprobante lo confirmas '
      'en este teléfono, también los del portal, escaneando su código QR.',
      style: AppTypography.paragraph,
    ),
    AppTextField.signingKey(
      key: const Key('certificate_request_pin'),
      label: 'Clave del certificado',
      hint: 'Escribe la clave',
      prefixIcon: LucideIcons.lock,
      controller: _pin,
      enabled: !_submitting,
      textInputAction: TextInputAction.next,
      onChanged: _edited,
    ),
    AppTextField.signingKey(
      key: const Key('certificate_request_pin_confirmation'),
      label: 'Repite la clave',
      hint: 'Escríbela de nuevo',
      prefixIcon: LucideIcons.lock,
      controller: _confirmation,
      enabled: !_submitting,
      onChanged: _edited,
    ),
    PasswordRulesChecklist.certificateKey(
      password: _pin.text,
      confirmation: _confirmation.text,
    ),
    AppCheckbox(
      key: const Key('certificate_request_custody'),
      value: _custody,
      onChanged: _submitting
          ? null
          : (value) => setState(() {
              _custody = value;
              _error = null;
            }),
      label:
          'Acepto que la llave de mi certificado quede guardada en el módulo '
          'interno del SENIAT y que solo se use cuando yo firme con mi clave.',
    ),
    const InfoBanner.warning(
      key: Key('certificate_request_keep_safe'),
      title: 'Guarda bien tu clave',
      message:
          'Nadie más la conoce: no la compartas. La pedimos cada vez que '
          'firmes.',
    ),
    if (_error case final error?)
      InfoBanner.error(
        key: const Key('certificate_request_error'),
        message: error,
      ),
    if (widget.livenessBeforeSubmit)
      AppButton.primary(
        key: const Key('certificate_request_pin_next'),
        label: 'Continuar',
        showArrow: true,
        onPressed: _pinReady && _custody ? () => _goTo(_Step.liveness) : null,
      )
    else
      AppButton.primary(
        key: const Key('certificate_request_submit'),
        label: 'Enviar la solicitud',
        isLoading: _submitting,
        onPressed: _canSubmit ? _submit : null,
      ),
  ];

  /// La fe de vida de la DEMO: se toma antes de enviar y se manda con el alta.
  List<Widget> _localLivenessStep() {
    final taken = _selfieTaken;
    return [
      _stepHeader(_Step.liveness, 'Verificación de identidad'),
      // Constante primero: fuera de dev el compilador descarta la nota.
      if (AppConfig.localLivenessIncluded)
        const InfoBanner.warning(
          key: Key('certificate_request_demo_note'),
          message:
              'Demo: la verificación de identidad se hace con la cámara y se '
              'descarta; la solicitud va sin ella',
        ),
      const Text(
        'La verificación de identidad confirma que eres tú quien solicita el '
        'certificado. Sigue las indicaciones en pantalla: mira de frente, '
        'parpadea y gira la cabeza. Después enviamos tu solicitud.',
        style: AppTypography.paragraph,
      ),
      const _Tips(
        labels: ['Rostro descubierto', 'Sin lentes oscuros', 'Buena luz'],
      ),
      if (taken)
        const InfoBanner.success(
          key: Key('certificate_request_liveness_ok'),
          title: 'Identidad verificada',
          message: 'Ya puedes enviar tu solicitud.',
        ),
      if (_livenessError case final error?)
        InfoBanner.error(
          key: const Key('certificate_request_liveness_error'),
          message: error,
        ),
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('certificate_request_error'),
          message: error,
        ),
      if (!taken)
        AppButton.primary(
          key: const Key('certificate_request_selfie_take'),
          label: _livenessError == null
              ? 'Verificar identidad'
              : 'Intentar de nuevo',
          icon: LucideIcons.camera,
          isLoading: _livenessRunning,
          onPressed: _livenessRunning ? null : _startLiveness,
        )
      else ...[
        AppButton.primary(
          key: const Key('certificate_request_submit'),
          label: 'Enviar la solicitud',
          isLoading: _submitting,
          onPressed: _canSubmit ? _submit : null,
        ),
        AppButton.secondary(
          key: const Key('certificate_request_selfie_retake'),
          label: 'Repetir la verificación',
          icon: LucideIcons.camera,
          onPressed: _submitting || _livenessRunning ? null : _startLiveness,
        ),
      ],
    ];
  }

  List<Widget> _livenessStep() {
    final customerId = _enrollment?.customerId;
    return [
      _stepHeader(_Step.liveness, 'Verificación de identidad'),
      const InfoBanner.success(
        key: Key('certificate_request_sent'),
        title: 'Solicitud registrada',
        message:
            'Recibimos tu cédula y tu clave. Falta verificar tu identidad para '
            'que el ente certificador pueda revisarla.',
      ),
      const Text(
        'La verificación de identidad confirma que eres tú quien solicita el '
        'certificado. Sigue las indicaciones en pantalla: mira de frente, '
        'parpadea y gira la cabeza. Las fotos van directo al ente '
        'certificador.',
        style: AppTypography.paragraph,
      ),
      const _Tips(
        labels: ['Rostro descubierto', 'Sin lentes oscuros', 'Buena luz'],
      ),
      // Solo en debug: es lo que recibira la SDK de Apacuana.
      if (kDebugMode && customerId != null)
        Text(
          'Registro en Apacuana: $customerId',
          key: const Key('certificate_request_customer_id'),
          style: AppTypography.stepLabel,
        ),
      if (_livenessError case final error?)
        InfoBanner.error(
          key: const Key('certificate_request_liveness_error'),
          message: error,
        ),
      AppButton.primary(
        key: const Key('certificate_request_selfie_take'),
        label: _livenessError == null
            ? 'Verificar identidad'
            : 'Intentar de nuevo',
        icon: LucideIcons.camera,
        isLoading: _livenessRunning,
        onPressed: _livenessRunning ? null : _startLiveness,
      ),
    ];
  }

  List<Widget> _outcome(CertificateAppRequest request) {
    final (title, message) = switch (request.status) {
      CertificateAppRequestStatus.approved => (
        'Tu certificado ya está activo',
        'Ya puedes firmar facturas, notas y comprobantes.',
      ),
      CertificateAppRequestStatus.rejected => (
        'La solicitud fue rechazada',
        'Solicita el certificado de nuevo desde la web.',
      ),
      _ when _livenessDone => (
        'Solicitud enviada',
        'El ente certificador revisa la solicitud y te avisamos cuando '
            'esté aprobada. En la web ya la ves en revisión.',
      ),
      _ => (
        'Esta solicitud ya se envió',
        'El ente certificador la está revisando. Te avisamos cuando esté '
            'aprobada.',
      ),
    };
    return [
      const SizedBox(height: AppSpacing.md),
      const Center(child: VerifiedSeal(size: 88)),
      VerifiedText(
        key: const Key('certificate_request_outcome'),
        title: title,
        message: message,
      ),
      AppButton.primary(
        key: const Key('certificate_request_done'),
        label: 'Ir al inicio',
        onPressed: widget.onDone,
      ),
      if (widget.onViewStatus != null)
        AppButton.secondary(
          key: const Key('certificate_request_view_status'),
          label: 'Ver el estado del certificado',
          onPressed: widget.onViewStatus,
        ),
    ];
  }
}

/// Consejos de la captura, como etiquetas.
class _Tips extends StatelessWidget {
  const _Tips({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    runSpacing: AppSpacing.xs,
    children: [
      for (final label in labels)
        StatusTag(label: label, tone: StatusTone.neutral, dot: false),
    ],
  );
}

/// La foto recien tomada, para revisarla antes de usarla.
class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({
    required this.bytes,
    required this.aspectRatio,
    required this.semanticLabel,
    super.key,
  });

  final Uint8List bytes;
  final double aspectRatio;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: aspectRatio,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Image.memory(
        bytes,
        fit: BoxFit.cover,
        semanticLabel: semanticLabel,
        gaplessPlayback: true,
      ),
    ),
  );
}
