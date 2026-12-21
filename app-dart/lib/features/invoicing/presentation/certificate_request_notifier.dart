import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/crypto/device_csr.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/certificate_request_repository_impl.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/certificate_request_repository.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/certificate_enrollment_provider.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'certificate_request_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod: este flujo pega a la red.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de la solicitud del certificado por QR.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).
@Riverpod(keepAlive: true)
CertificateRequestRepository certificateRequestRepository(Ref ref) =>
    CertificateRequestRepositoryImpl(ref.watch(invoicingDioProvider));

/// La solicitud que abrio el QR, y el alta del certificado desde la app.
///
/// Es la parte movil del certificado del Figma de facturacion: la web
/// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
/// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
/// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
/// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).
@Riverpod(retry: _noAutoRetry)
class CertificateRequestFlow extends _$CertificateRequestFlow {
  /// Prefijo de la clave de familia de un QR con RIF (`?rif=`).
  ///
  /// La clave distingue los dos tipos de enlace sin otro provider ni otra
  /// familia: el alta (`apply`) y el resto del flujo son los mismos. Un id de
  /// solicitud real nunca lleva `:` (ver `_validId` del repositorio), asi que
  /// no hay choque posible.
  static const rifKeyPrefix = 'rif:';

  /// La clave de familia para el QR con el RIF [rif].
  static String keyForRif(String rif) => '$rifKeyPrefix$rif';

  /// La clave de familia de la solicitud que se pide desde la app, sin QR:
  /// la cuenta es la de la sesion (el core toma el RIF del token).
  static const sessionKey = 'sesion:';

  static final _validRif = RegExp(r'^[VEJGPC]\d{9}$');

  static String _normalizeRif(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  /// Lee la solicitud [requestId], o arma la del QR con RIF.
  @override
  Future<CertificateAppRequest> build(String requestId) async {
    if (requestId == sessionKey) {
      return _fromSession();
    }
    if (requestId.startsWith(rifKeyPrefix)) {
      return _fromQrRif(requestId);
    }
    final repository = ref.watch(certificateRequestRepositoryProvider);
    return switch (await repository.fetch(requestId)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// La solicitud que se pide desde la app, sin QR: la de la cuenta abierta.
  /// No hay consulta de red; el alta la manda `apply`.
  CertificateAppRequest _fromSession() {
    final account = ref.watch(invoicingAccountProvider);
    if (account == null) {
      throw const FailureException(
        ValidationFailure(message: unknownTaxIdMessage),
      );
    }
    return CertificateAppRequest(
      id: sessionKey,
      taxId: _normalizeRif(account.taxId),
      status: CertificateAppRequestStatus.waitingForApp,
      holderName: account.name.isEmpty ? null : account.name,
    );
  }

  /// La solicitud de un QR con RIF (`seniat://app/certificado?rif=<RIF>`).
  ///
  /// TEMPORAL para la demo, hasta que el core guarde la solicitud del QR
  /// (borrador del contrato): no hay ninguna consulta de red. Solo se acepta
  /// si el RIF del QR es el de la sesion, porque el alta se hace con la cuenta
  /// abierta en la app.
  CertificateAppRequest _fromQrRif(String key) {
    final rif = _normalizeRif(key.substring(rifKeyPrefix.length));
    if (!_validRif.hasMatch(rif)) {
      throw const FailureException(
        ValidationFailure(message: invalidCertificateQrMessage),
      );
    }
    final account = ref.watch(invoicingAccountProvider);
    if (account == null) {
      throw const FailureException(
        ValidationFailure(message: unknownTaxIdMessage),
      );
    }
    if (_normalizeRif(account.taxId) != rif) {
      throw FailureException(
        ValidationFailure(
          message:
              'Este código es de otra cuenta (RIF $rif). Inicia sesión con '
              'esa cuenta y vuelve a escanearlo.',
        ),
      );
    }
    return CertificateAppRequest(
      id: key,
      taxId: rif,
      status: CertificateAppRequestStatus.waitingForApp,
      holderName: account.name.isEmpty ? null : account.name,
    );
  }

  /// Pide el certificado al core con la cedula, la clave y la custodia de
  /// [application], confirmando antes que es la persona.
  ///
  /// Con la llave del telefono disponible (persona natural, Android 9 o mas
  /// con biometria fuerte), la confirmacion es el dialogo biometrico del
  /// sistema al firmar el CSR: no se pide otra. Sin ella (empresa, iOS, sin
  /// biometria) se confirma con local_auth y la solicitud va sin CSR.
  ///
  /// La llave nace con un alias temporal y la cuenta solo la adopta cuando el
  /// core acepta (202); un rechazo la borra, y una respuesta perdida la deja
  /// en espera para reutilizarla. Nunca se pisa ni se borra la llave de un
  /// certificado que ya existe, ni la heredada de la version anterior.
  ///
  /// Devuelve el certificado en tramite (con el `customerId`, que solo usa la
  /// fe de vida simulada) o el fallo con el mensaje a mostrar. El RIF sale
  /// del token; la solicitud va sin fe de vida (decision del 18-nov).
  Future<Result<CertificateEnrollment>> apply(
    CertificateApplication application,
  ) async {
    final current = state.value;
    if (current == null) {
      return const Error(
        ValidationFailure(message: 'La solicitud todavía no cargó.'),
      );
    }

    final rif = _normalizeRif(current.taxId);
    final scope = _deviceScope(rif);
    _DeviceCsrResult? device;
    if (scope != null) {
      switch (await _deviceCsr(scope, rif)) {
        case _DeviceCsrStop(:final message):
          return Error(ValidationFailure(message: message));
        case _DeviceCsrSkip():
          device = null;
        case final _DeviceCsrReady ready:
          device = ready;
      }
    }

    final toSend = switch (device) {
      _DeviceCsrReady(:final csr) => application.withDeviceCsr(csr.pem),
      _ => application,
    };
    if (device == null) {
      final biometricProblem = await _bindBiometrics();
      if (biometricProblem != null) {
        return Error(ValidationFailure(message: biometricProblem));
      }
    }

    final repository = ref.read(certificateRequestRepositoryProvider);
    final result = await repository.apply(toSend);
    if (device case final _DeviceCsrReady ready) {
      await _settleKey(rif, ready, result);
    }
    if (result is Success<CertificateEnrollment>) {
      // Con el alta cambia como se firma: el core ya exige el telefono.
      // La pestaña Facturar sigue montada en el shell durante la solicitud
      // y, sin esto, al volver seguiria pidiendo el certificado; la pantalla
      // del certificado y su revision tambien quedarian con el estado viejo.
      ref.read(invoicingModuleCacheProvider).invalidate();
      ref
        ..invalidate(hasDeviceCertificateProvider)
        ..invalidate(deviceSigningKeyProvider)
        ..invalidate(invoicingHomeProvider)
        ..invalidate(certificateModuleProvider)
        ..invalidate(certificateEnrollmentProvider);
      // La solicitud del QR ya no espera a la app: la web la ve en revision.
      state = AsyncData(
        CertificateAppRequest(
          id: current.id,
          taxId: current.taxId,
          status: CertificateAppRequestStatus.inReview,
          holderName: result.value.holderName ?? current.holderName,
          sentAt: current.sentAt,
        ),
      );
    }
    return result;
  }

  /// La base de los alias de la llave para [rif], o `null` si esta cuenta no
  /// lleva llave del telefono: una empresa (el core contesta
  /// `PERSONA_JURIDICA_NO_DISPONIBLE`).
  String? _deviceScope(String rif) =>
      isCompanyRif(rif) ? null : deviceKeyAlias(rif);

  /// Arma el CSR con una llave que todavia no es de la cuenta.
  ///
  /// Si quedo una en espera (respuesta perdida), la reutiliza: el core pudo
  /// haber aceptado su CSR. Si no, crea otra con un alias nuevo y la anota en
  /// espera ANTES de mandar la solicitud.
  Future<_DeviceCsrResult> _deviceCsr(String scope, String rif) async {
    // Antes de leer la llave en espera ni crear otra: un entorno bloqueado
    // no genera la llave del dispositivo.
    if (!await ref
        .read(environmentCheckProvider.notifier)
        .checkBeforeSensitive()) {
      return const _DeviceCsrStop(environmentStoppedMessage);
    }
    final keys = ref.read(signingKeyServiceProvider);
    final store = ref.read(deviceCertificateStoreProvider);
    var previous = await store.pending(rif);
    if (previous != null) {
      final exists = await keys.exists(previous.alias);
      if (exists case Success(value: false) || Error()) {
        await store.clearPending(rif);
        previous = null;
      }
    }
    final alias = previous?.alias ?? newDeviceKeyAlias(scope, DateTime.now());
    final csr = await buildDeviceCsr(
      keys: keys,
      alias: alias,
      commonName: rif,
      prompt: certificateKeyPrompt,
      reconfirm: () async => await _bindBiometrics() == null,
      existingPublicKey: previous?.publicKey,
    );
    switch (csr) {
      case Success(:final value):
        if (previous == null) {
          await store.savePending(
            rif,
            PendingDeviceKey(alias: alias, publicKey: value.publicKey),
          );
        }
        return _DeviceCsrReady(
          csr: value,
          alias: alias,
          reused: previous != null,
        );
      case Error(:final failure):
        // Una llave recien creada que no llego a usarse se borra; una en
        // espera se conserva (su solicitud pudo haber llegado).
        if (previous == null) await keys.delete(alias);
        return switch (failure) {
          DeviceKeyFailure(
            reason: DeviceKeyFailureReason.canceled ||
                DeviceKeyFailureReason.notAuthenticated,
          ) =>
            const _DeviceCsrStop(
              'No pudimos confirmar tu biometría. Inténtalo de nuevo.',
            ),
          _ => const _DeviceCsrSkip(),
        };
    }
  }

  /// Decide que pasa con la llave de la solicitud segun la respuesta.
  ///
  /// - 202: la adopta como la llave de la cuenta. La anterior no se borra
  ///   (pudo tener certificado); solo deja de usarse. El PEM guardado era de
  ///   la anterior y se descarta.
  /// - Rechazo del core: borra la llave nueva. Es lo unico que se borra.
  /// - Respuesta perdida o error del servidor: la deja en espera.
  Future<void> _settleKey(
    String rif,
    _DeviceCsrReady device,
    Result<CertificateEnrollment> result,
  ) async {
    final store = ref.read(deviceCertificateStoreProvider);
    switch (result) {
      case Success():
        await store.setKeyAlias(rif, device.alias);
        await store.clearPending(rif);
        await store.deletePem(rif);
      case Error(:final failure) when _mayHaveArrived(failure, device):
        break;
      case Error():
        await ref.read(signingKeyServiceProvider).delete(device.alias);
        await store.clearPending(rif);
    }
  }

  /// Si la solicitud pudo haber llegado al core aunque la app vea un error.
  static bool _mayHaveArrived(Failure failure, _DeviceCsrReady device) =>
      switch (failure) {
        NetworkFailure() || ServerFailure() || UnknownFailure() => true,
        // Con una llave reutilizada, "ya existe" puede ser su propia solicitud.
        _ => device.reused && failure.code == 'CERTIFICADO_YA_EXISTE',
      };

  /// La base de los alias de la llave del telefono de [rif] (ver
  /// `deviceKeyScope`). Es tambien el alias de la llave heredada de la
  /// version anterior, que este flujo nunca crea, pisa ni borra: las llaves
  /// nuevas llevan siempre un sufijo (`newDeviceKeyAlias`).
  static String deviceKeyAlias(String rif) => deviceKeyScope(rif);

  /// Pide la biometria del sistema. En la demo, un emulador sin huella
  /// registrada la salta: no hay otra forma de recorrer el flujo en el.
  Future<String?> _bindBiometrics() async {
    final biometrics = ref.read(biometricServiceProvider);
    final availability = await biometrics.availability();
    if (availability == BiometricAvailability.available) {
      final result = await biometrics.authenticate(
        reason: 'Confirma que eres tú para proteger tu certificado',
      );
      if (result.confirmed) return null;
      return result.message ??
          'No pudimos confirmar tu biometría. Inténtalo de nuevo.';
    }
    if (AppConfig.demoCodeIncluded && ref.read(demoHelpersEnabledProvider)) {
      return null;
    }
    return 'Registra tu huella o tu rostro en los ajustes del teléfono: '
        'el certificado se protege con tu biometría.';
  }
}

/// El dialogo biometrico del sistema al crear la llave del certificado.
const certificateKeyPrompt = SigningKeyPrompt(
  title: 'Proteger tu certificado',
  subtitle: 'Confirma que eres tú con tu huella o tu rostro',
);

/// Como termino el armado del CSR del telefono.
sealed class _DeviceCsrResult {
  const _DeviceCsrResult();
}

/// Hay CSR: la solicitud lo lleva y no hace falta otra confirmacion.
final class _DeviceCsrReady extends _DeviceCsrResult {
  const _DeviceCsrReady({
    required this.csr,
    required this.alias,
    required this.reused,
  });

  final DeviceCsr csr;
  final String alias;
  final bool reused;
}

/// La persona no confirmo: no se manda nada.
final class _DeviceCsrStop extends _DeviceCsrResult {
  const _DeviceCsrStop(this.message);

  final String message;
}

/// Este telefono no puede tener la llave: la solicitud sigue sin CSR.
final class _DeviceCsrSkip extends _DeviceCsrResult {
  const _DeviceCsrSkip();
}
