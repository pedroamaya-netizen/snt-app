import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'certificate_module_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Donde se guarda el certificado del telefono de cada cuenta.
@Riverpod(keepAlive: true)
DeviceCertificateStore deviceCertificateStore(Ref ref) =>
    DeviceCertificateStore(ref.watch(secureStorageProvider));

/// El RIF (sin guiones, en mayusculas) al que van la llave y el certificado
/// del telefono de la sesion: el de la cuenta activa (ver `deviceKeyScope`,
/// con la brecha conocida de un telefono compartido). `null` si todavia no
/// se sabe.
///
/// Con la cuenta de una empresa (cambio de cuenta) es el de la PERSONA que
/// entro: la empresa no tiene telefono propio y cada autorizado firma con el
/// certificado de su alta personal (decision del 26/11/2026).
///
/// Observa la cuenta y el origen: un cambio de identidad o de perfil la
/// recalcula.
String? deviceKeyRifOf(Ref ref) {
  final taxId = ref.watch(invoicingAccountProvider)?.taxId;
  if (taxId == null || !isCompanyRif(taxId)) return taxId;
  final person = ref.watch(sessionLinksProvider).origin?.rif;
  return signingRifFor(taxId, person);
}

/// El RIF con el que firma la cuenta [taxId]: el suyo, o el de [personRif]
/// (quien entro con el cambio de cuenta) si es una empresa.
String signingRifFor(String taxId, String? personRif) {
  if (!isCompanyRif(taxId) || personRif == null) return taxId;
  final person = rawRif(personRif);
  return person.isEmpty || isCompanyRif(person) ? taxId : person;
}

/// El alias de la llave del telefono de [rif] que respalda al certificado, o
/// `null` si este telefono no la tiene.
///
/// - Con puntero (llave adoptada al 202), es esa llave, si sigue en el
///   AndroidKeyStore. El puntero manda: no se cae a la heredada.
/// - Sin puntero, es la llave heredada de la version anterior
///   (`seniat_invoicing_<RIF>`, ver `deviceKeyScope`), si existe. Se usa tal
///   cual, con su PEM: pedir el certificado de nuevo es caro.
Future<String?> resolveDeviceKeyAlias({
  required DeviceCertificateStore store,
  required SigningKeyService keys,
  required String rif,
}) async {
  final alias = await store.keyAlias(rif) ?? deviceKeyScope(rif);
  return switch (await keys.exists(alias)) {
    Success(value: true) => alias,
    _ => null,
  };
}

/// El alias de la llave del telefono con la que firma la sesion, o `null`
/// si este telefono no la tiene (otro telefono, reinstalacion).
///
/// Solo cuenta la llave que el core acepto o la heredada (ver
/// [resolveDeviceKeyAlias]) y que de verdad sigue en el AndroidKeyStore.
/// `keepAlive`: se lee desde las hojas de firma, que no la escuchan; se
/// recalcula sola al cambiar la cuenta y con `ref.invalidate` cuando se
/// adopta una llave nueva.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
Future<String?> deviceSigningKey(Ref ref) async {
  final rif = deviceKeyRifOf(ref);
  if (rif == null) return null;
  return resolveDeviceKeyAlias(
    store: ref.watch(deviceCertificateStoreProvider),
    keys: ref.watch(signingKeyServiceProvider),
    rif: rif,
  );
}

/// Si la cuenta activa firma con la llave del telefono: lo que dice el core,
/// no lo que haya guardado aqui.
///
/// El core exige la firma del telefono cuando el alta llevo CSR, y solo
/// entonces manda `estadoDispositivo` (`deviceCertificateStatus != null`);
/// con eso el `pin` ya no autoriza la conversion. Es la unica fuente para
/// decidir entre la llave del telefono y la clave.
///
/// `keepAlive` para que no se descarte a mitad de una lectura de
/// `.future`; observa la identidad y el perfil, asi que se vuelve a leer al
/// cambiar de sesion, y se invalida al pedir el certificado y cuando el core
/// contesta `FIRMA_DISPOSITIVO_REQUERIDA`. Si el modulo no se puede leer y
/// este telefono tiene la llave, cuenta como que si; si tampoco, lanza.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
Future<bool> hasDeviceCertificate(Ref ref) async {
  requireInvoicingAccount(ref);
  ref.watch(sessionUsernameProvider);
  switch (await ref.watch(invoicingModuleCacheProvider).read()) {
    case Success(:final value):
      return value.deviceCertificateStatus != null;
    case Error(:final failure):
      if (await ref.watch(deviceSigningKeyProvider.future) != null) {
        return true;
      }
      throw FailureException(failure);
  }
}

/// El modulo de facturacion de la cuenta, para la pantalla del certificado.
///
/// Lee solo `modulo-facturacion` (no los documentos del inicio), de la
/// lectura compartida (`InvoicingModuleCache`): abrir la pantalla no
/// sincroniza nada. La sincronizacion con el ente certificador es [sync],
/// que la persona pide con «Actualizar» (y que corre tras revocar).
@Riverpod(retry: _noAutoRetry)
class CertificateModule extends _$CertificateModule {
  /// Lee el modulo de la cuenta activa.
  @override
  Future<InvoicingModule> build() async {
    requireInvoicingAccount(ref);
    final module = switch (await ref
        .watch(invoicingModuleCacheProvider)
        .read()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
    await _recoverDeviceCertificate(module);
    return module;
  }

  /// Si el certificado del telefono esta activo en el core, deja guardado
  /// aqui el mismo PEM, siempre que este telefono tenga la llave. Un fallo se
  /// ignora: se reintenta la proxima vez que se abra la pantalla.
  ///
  /// Si no hay llave adoptada pero quedo una en espera (la respuesta del alta
  /// se perdio), la adopta: el certificado activo salio de esa solicitud.
  Future<void> _recoverDeviceCertificate(InvoicingModule module) async {
    if (module.deviceCertificateStatus != CertificateStatus.active) return;
    final rif = deviceKeyRifOf(ref);
    if (rif == null) return;
    await _adoptPending(rif);
    if (!await _hasKey(rif)) {
      // Un PEM sin su llave no sirve para firmar y confundiria al resto.
      await ref.read(deviceCertificateStoreProvider).deletePem(rif);
      return;
    }
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    if (await repository.certificate() case Success(:final value)) {
      await _storeDeviceCertificate(rif, value);
    }
  }

  /// Guarda el PEM del telefono cuando esta activo y es distinto del que
  /// habia: uno viejo (otra serie u otra huella) se reemplaza. Solo con la
  /// llave en el telefono.
  Future<void> _storeDeviceCertificate(
    String rif,
    CertificateEnrollment enrollment,
  ) async {
    final device = enrollment.device;
    if (device == null || !device.hasActivePem) return;
    if (!await _hasKey(rif)) return;
    final store = ref.read(deviceCertificateStoreProvider);
    if (await store.read(rif) == device.pem) return;
    await store.save(rif, device.pem!);
    if (ref.mounted) ref.invalidate(deviceSigningKeyProvider);
  }

  /// Sin llave adoptada en [rif], adopta la que quedo en espera (si sigue
  /// en el telefono). Solo se llama con el certificado del telefono activo.
  Future<void> _adoptPending(String rif) async {
    final store = ref.read(deviceCertificateStoreProvider);
    if (await store.keyAlias(rif) != null) return;
    final pending = await store.pending(rif);
    if (pending == null || !await _keyExists(pending.alias)) return;
    await store.setKeyAlias(rif, pending.alias);
    await store.clearPending(rif);
    if (ref.mounted) ref.invalidate(deviceSigningKeyProvider);
  }

  /// Si [rif] tiene una llave adoptada o heredada que sigue en el telefono.
  Future<bool> _hasKey(String rif) async =>
      await resolveDeviceKeyAlias(
        store: ref.read(deviceCertificateStoreProvider),
        keys: ref.read(signingKeyServiceProvider),
        rif: rif,
      ) !=
      null;

  Future<bool> _keyExists(String alias) async =>
      switch (await ref.read(signingKeyServiceProvider).exists(alias)) {
        Success(value: true) => true,
        _ => false,
      };

  /// Sincroniza el certificado con el ente certificador y vuelve a leer el
  /// modulo. Devuelve el fallo a mostrar, o `null` si todo salio bien.
  ///
  /// El modulo que ya se ve no pasa por "cargando": la pantalla solo cambia
  /// cuando llega el nuevo.
  ///
  /// Descarta la lectura compartida del modulo antes de empezar: aunque la
  /// sincronizacion falle, el core pudo cambiar (una revocacion ya
  /// registrada) y nadie debe seguir viendo el modulo de antes.
  Future<Failure?> sync() async {
    requireInvoicingAccount(ref);
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    final modules = ref.read(invoicingModuleCacheProvider)..invalidate();
    final rif = deviceKeyRifOf(ref);
    switch (await repository.syncCertificate()) {
      case Error(:final failure):
        return failure;
      case Success(:final value):
        if (rif != null && (value.device?.hasActivePem ?? false)) {
          await _adoptPending(rif);
          await _storeDeviceCertificate(rif, value);
        }
    }
    final refreshed = await modules.read();
    // Salio de la pantalla mientras tanto: ya no hay a quien mostrarlo.
    if (!ref.mounted) return null;
    switch (refreshed) {
      case Error(:final failure):
        return failure;
      case Success(:final value):
        state = AsyncData(value);
    }
    // El aviso del certificado en el inicio tambien cambia, y con el
    // estado del telefono, como se firma.
    ref
      ..invalidate(invoicingHomeProvider)
      ..invalidate(hasDeviceCertificateProvider);
    return null;
  }
}
