import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/contingency_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'contingency_registration_notifier.g.dart';

/// Desde cuantos bytes la huella de la foto se calcula en otro isolate.
///
/// Una foto de la camara pesa varios MB y su sha256 tarda decenas de ms:
/// en el hilo de la interfaz son cuadros perdidos. Por debajo, copiar los
/// bytes al isolate cuesta mas que calcularla aqui.
const int photoHashIsolateThreshold = 256 * 1024;

/// El sha256 de [bytes] en hexadecimal. Con [photoHashIsolateThreshold]
/// bytes o mas corre en otro isolate.
///
/// No es `async` a proposito: el cierre que va al isolate solo captura
/// [bytes], que se puede enviar.
Future<String> photoSha256(Uint8List bytes) =>
    bytes.length < photoHashIsolateThreshold
    ? Future.value(sha256.convert(bytes).toString())
    : Isolate.run(() => sha256.convert(bytes).toString());

/// En que parte del registro va la persona.
enum ContingencyPhase {
  /// Eligiendo la foto (o viendo el aviso de duplicado).
  photo,

  /// El OCR lee la foto: se muestran sus tres etapas.
  reading,

  /// Revisando y corrigiendo los datos leidos.
  review,

  /// La factura quedo registrada.
  done,
}

/// Etapas que se muestran mientras se «lee» la foto (`ETAPAS_OCR`).
const contingencyReadingStages = [
  'Enderezando y limpiando la imagen',
  'Leyendo el texto de la factura',
  'Identificando los datos',
];

/// Cuanto dura cada etapa de la lectura. Los tests lo achican.
@Riverpod(keepAlive: true)
Duration contingencyStageDelay(Ref ref) => const Duration(seconds: 1);

/// El estado del registro de una factura de papel.
///
/// **La foto no sale del telefono**: [photoBytes] solo sirve para mostrarla
/// y viven en memoria; el servidor recibe unicamente [photo] (nombre,
/// tamano y sha256).
class ContingencyFlowState {
  /// Crea el estado.
  const ContingencyFlowState({
    this.phase = ContingencyPhase.photo,
    this.photo,
    this.photoBytes,
    this.sampleSvg,
    this.sampleId,
    this.stage = 0,
    this.reading,
    this.duplicate,
    this.registered,
    this.error,
  });

  /// Parte del registro.
  final ContingencyPhase phase;

  /// Nombre, tamano y huella de la foto elegida.
  final PhotoReference? photo;

  /// Bytes de la foto para mostrarla; nunca se envian.
  final Uint8List? photoBytes;

  /// La hoja dibujada de una muestra demo.
  final String? sampleSvg;

  /// `clara` o `dificil` si la foto es una muestra demo.
  final String? sampleId;

  /// Etapa de la lectura que se esta mostrando (0 a 2).
  final int stage;

  /// Lo que leyo el OCR.
  final PaperReading? reading;

  /// La factura ya registrada que choca con esta.
  final ContingencyDuplicate? duplicate;

  /// La factura registrada.
  final ContingencyRegistered? registered;

  /// Mensaje de un fallo que la pantalla muestra.
  final String? error;

  /// Copia con cambios. `clearDuplicate`/`clearError` ponen el campo en
  /// `null`.
  ContingencyFlowState copyWith({
    ContingencyPhase? phase,
    PhotoReference? photo,
    Uint8List? photoBytes,
    String? sampleSvg,
    String? sampleId,
    int? stage,
    PaperReading? reading,
    ContingencyDuplicate? duplicate,
    ContingencyRegistered? registered,
    String? error,
    bool clearDuplicate = false,
    bool clearError = false,
  }) => ContingencyFlowState(
    phase: phase ?? this.phase,
    photo: photo ?? this.photo,
    photoBytes: photoBytes ?? this.photoBytes,
    sampleSvg: sampleSvg ?? this.sampleSvg,
    sampleId: sampleId ?? this.sampleId,
    stage: stage ?? this.stage,
    reading: reading ?? this.reading,
    duplicate: clearDuplicate ? null : (duplicate ?? this.duplicate),
    registered: registered ?? this.registered,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Resultado de abrir la firma.
sealed class SignStart {
  const SignStart();
}

/// La firma esta abierta: falta la clave.
final class SignReady extends SignStart {
  /// Crea el resultado.
  const SignReady(this.signature);

  /// El resumen que firma la persona.
  final ContingencySignature signature;
}

/// No se pudo abrir la firma (biometria o validacion): [message] se muestra.
final class SignRefused extends SignStart {
  /// Crea el resultado.
  const SignRefused(this.message);

  /// Que paso, en español.
  final String message;
}

/// La factura ya estaba registrada: se cierra la hoja y se avisa.
final class SignDuplicate extends SignStart {
  /// Crea el resultado.
  const SignDuplicate(this.duplicate);

  /// La factura que ya existe.
  final ContingencyDuplicate duplicate;
}

/// Resultado de confirmar con la clave de firma.
sealed class PinResult {
  const PinResult();
}

/// La factura quedo registrada.
final class PinAccepted extends PinResult {
  /// Crea el resultado.
  const PinAccepted(this.registered);

  /// La factura creada.
  final ContingencyRegistered registered;
}

/// Clave de firma equivocada.
final class PinWrong extends PinResult {
  /// Crea el resultado.
  const PinWrong({required this.message, this.attemptsLeft});

  /// Mensaje del facturador.
  final String message;

  /// Intentos que quedan antes del bloqueo.
  final int? attemptsLeft;
}

/// Firma bloqueada por intentos fallidos.
final class PinLocked extends PinResult {
  /// Crea el resultado.
  const PinLocked({required this.message, this.until});

  /// Mensaje del facturador.
  final String message;

  /// Hasta cuando.
  final DateTime? until;
}

/// Otro fallo (red, firma vencida...).
final class PinFailed extends PinResult {
  /// Crea el resultado.
  const PinFailed(this.message);

  /// Que paso, en español.
  final String message;
}

/// La factura resulto repetida al confirmar.
final class PinDuplicate extends PinResult {
  /// Crea el resultado.
  const PinDuplicate(this.duplicate);

  /// La factura que ya existe.
  final ContingencyDuplicate duplicate;
}

/// Desactiva el reintento automatico de Riverpod: este flujo pega a la red.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// El registro de una factura de papel: foto, lectura, revision y firma.
///
/// Es la maquina de estados del flujo; los campos del formulario viven en la
/// pantalla y le llegan como [ContingencyRequest]. **La foto nunca se
/// envia**: se calcula su sha256 y solo viajan `nombre`, `tamano` y `sha256`.
///
/// La firma es la version minima local del chunk B11 (biometria y luego
/// clave); el chunk A3 la reemplaza por la hoja de firma compartida.
@Riverpod(retry: _noAutoRetry)
class ContingencyRegistration extends _$ContingencyRegistration {
  ContingencySignature? _signature;

  /// Empieza en la eleccion de la foto.
  @override
  ContingencyFlowState build() => const ContingencyFlowState();

  /// Las muestras demo solo existen en una build con el codigo de
  /// demostracion y con los ayudantes de demo encendidos.
  bool get _demo =>
      AppConfig.demoCodeIncluded && ref.read(demoHelpersEnabledProvider);

  String? get _taxId => ref.read(invoicingAccountProvider)?.taxId;

  static const _noAccount =
      'No pudimos identificar tu RIF. Vuelve a iniciar '
      'sesión.';

  /// Cuenta las fotos elegidas: si llegan dos seguidas, la huella de la
  /// primera, que termina despues, no pisa a la segunda.
  int _photoGeneration = 0;

  /// Elige la foto tomada o escogida de la galeria. Calcula su sha256 (en
  /// otro isolate si la foto es grande, ver [photoSha256]); los [bytes]
  /// solo se guardan para mostrarla. El estado cambia al terminar.
  Future<void> usePhoto({
    required Uint8List bytes,
    required String name,
  }) async {
    final generation = ++_photoGeneration;
    final hash = await photoSha256(bytes);
    if (!ref.mounted || generation != _photoGeneration) return;
    state = ContingencyFlowState(
      photo: PhotoReference(name: name, size: bytes.length, sha256: hash),
      photoBytes: bytes,
    );
  }

  /// Elige la foto de ejemplo [id] (`clara` o `dificil`). Solo demo.
  Future<void> useSample(String id) async {
    final taxId = _taxId;
    if (!_demo || taxId == null) return;
    switch (await ref.read(contingencyRepositoryProvider).sample(taxId, id)) {
      case Success(:final value):
        state = ContingencyFlowState(
          photo: value.photo,
          sampleSvg: value.svg,
          sampleId: value.id,
        );
      case Error(:final failure):
        state = state.copyWith(error: failure.message);
    }
  }

  /// Elige la foto de la ultima contingencia ya registrada, para ver el
  /// aviso de duplicado. Solo demo.
  Future<void> useRegisteredSample() async {
    final taxId = _taxId;
    if (!_demo || taxId == null) return;
    final result = await ref
        .read(contingencyRepositoryProvider)
        .lastRegisteredPhoto(taxId);
    switch (result) {
      case Success(:final value) when value != null:
        state = ContingencyFlowState(photo: value);
      case Success():
        state = state.copyWith(error: 'Todavía no has registrado facturas.');
      case Error(:final failure):
        state = state.copyWith(error: failure.message);
    }
  }

  /// Descarta la foto elegida.
  void clearPhoto() => state = const ContingencyFlowState();

  /// Lee la foto elegida: muestra las tres etapas (cada una dura
  /// [contingencyStageDelayProvider]) mientras el facturador responde.
  Future<void> read() async {
    final photo = state.photo;
    final taxId = _taxId;
    if (photo == null || state.phase == ContingencyPhase.reading) return;
    if (taxId == null) {
      state = state.copyWith(error: _noAccount);
      return;
    }
    // Ya leida y sin cambios: no se vuelve a leer.
    if (state.reading != null && state.duplicate == null) {
      state = state.copyWith(phase: ContingencyPhase.review);
      return;
    }
    state = state.copyWith(
      phase: ContingencyPhase.reading,
      stage: 0,
      clearError: true,
      clearDuplicate: true,
    );
    final delay = ref.read(contingencyStageDelayProvider);
    final request = ref
        .read(contingencyRepositoryProvider)
        .read(taxId, photo, sampleId: state.sampleId);
    for (var i = 0; i < contingencyReadingStages.length; i++) {
      state = state.copyWith(stage: i);
      await Future<void>.delayed(delay);
    }
    switch (await request) {
      case Success(:final value) when value.duplicate != null:
        state = state.copyWith(
          phase: ContingencyPhase.photo,
          duplicate: value.duplicate,
        );
      case Success(:final value):
        state = state.copyWith(
          phase: ContingencyPhase.review,
          reading: value.reading,
        );
      case Error(:final failure):
        state = state.copyWith(
          phase: ContingencyPhase.photo,
          error: failure.message,
        );
    }
  }

  /// Vuelve de la revision a la eleccion de la foto.
  void backToPhoto() => state = state.copyWith(
    phase: ContingencyPhase.photo,
    clearError: true,
    clearDuplicate: true,
  );

  /// Pide la biometria del sistema. En la demo, un emulador sin huella
  /// registrada la salta: no hay otra forma de recorrer el flujo en el.
  Future<String?> _bindBiometrics() async {
    final biometrics = ref.read(biometricServiceProvider);
    final availability = await biometrics.availability();
    if (availability == BiometricAvailability.available) {
      final result = await biometrics.authenticate(
        reason: 'Confirma que eres tú para registrar la factura',
      );
      if (result.confirmed) return null;
      return result.message ??
          'No pudimos confirmar tu biometría. Inténtalo de nuevo.';
    }
    if (_demo) return null;
    return 'Registra tu huella o tu rostro en los ajustes del teléfono: '
        'la factura se firma con tu biometría.';
  }

  /// Confirma la biometria y abre la firma de [request]. Sin biometria no
  /// llama al facturador.
  Future<SignStart> startSigning(ContingencyRequest request) async {
    state = state.copyWith(clearDuplicate: true, clearError: true);
    final problem = await _bindBiometrics();
    if (problem != null) return SignRefused(problem);
    final result = await ref
        .read(contingencyRepositoryProvider)
        .startSignature(request);
    switch (result) {
      case Success(:final value):
        _signature = value;
        return SignReady(value);
      case Error(:final failure):
        final duplicate = contingencyErrorDetail(failure.cause)?.duplicate;
        if (duplicate != null) {
          state = state.copyWith(duplicate: duplicate);
          return SignDuplicate(duplicate);
        }
        return SignRefused(failure.message);
    }
  }

  /// Confirma la firma abierta con la clave [pin]. No se guarda ni se
  /// registra en ningun lado.
  Future<PinResult> confirmPin(String pin) async {
    final signature = _signature;
    if (signature == null) {
      return const PinFailed('La firma venció. Vuelve a empezar.');
    }
    final result = await ref
        .read(contingencyRepositoryProvider)
        .confirmWithPin(signature.id, pin);
    switch (result) {
      case Success(:final value):
        _signature = null;
        state = state.copyWith(
          phase: ContingencyPhase.done,
          registered: value,
        );
        ref.invalidate(contingencyListProvider);
        return PinAccepted(value);
      case Error(:final failure):
        final detail = contingencyErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => PinWrong(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => PinLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          'CONTINGENCIA_DUPLICADA' when detail?.duplicate != null => () {
            state = state.copyWith(duplicate: detail!.duplicate);
            return PinDuplicate(detail.duplicate!);
          }(),
          _ => PinFailed(failure.message),
        };
    }
  }

  /// Empieza otro registro.
  void reset() {
    _signature = null;
    state = const ContingencyFlowState();
  }
}
