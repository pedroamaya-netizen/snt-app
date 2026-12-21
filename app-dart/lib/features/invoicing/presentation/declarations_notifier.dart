import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/declarations_api.dart';
import 'package:seniat/features/invoicing/domain/declarations_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'declarations_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de las declaraciones.
@Riverpod(keepAlive: true)
DeclarationsRepository declarationsRepository(Ref ref) =>
    DeclarationsApi(ref.watch(invoicingDioProvider));

/// La declaracion de IVA de un mes: lo que el core dice de ella y, con
/// [present], la presentacion firmada. `null` si el core todavia no publica
/// el servicio (la tarjeta se oculta).
@Riverpod(retry: _noAutoRetry)
class VatDeclarationNotifier extends _$VatDeclarationNotifier {
  /// Una llave por solicitud (monto y tipo): un reintento tras un fallo la
  /// reusa (el core solo repite declaraciones presentadas con exito) y otra
  /// cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<VatDeclarationState?> build(String period) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(declarationsRepositoryProvider)
        .vat(period)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la biometria del sistema antes de firmar. Con la llave del
  /// telefono no pide nada aqui: el dialogo del sistema sale al firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la declaración de IVA',
  );

  /// Firma y presenta la declaracion con el total [amountCents] que se vio.
  /// Si el core exige la firma del telefono, [key] se ignora y se firma
  /// `vatDeclarationSigningIntent`; si no, autoriza la clave [key], que no
  /// se guarda.
  ///
  /// Al presentarse deja la declaracion en el estado y devuelve
  /// `SignAccepted`. Si el core dice que ya estaba presentada o que los
  /// libros cambiaron, recarga.
  Future<SignResult> present({
    required int amountCents,
    required String key,
    bool substitute = false,
  }) async {
    final period = this.period;
    final scope = '$amountCents|$substitute';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: vatDeclarationSigningIntent(
        period: period,
        amountCents: amountCents,
        substitute: substitute,
        idempotencyKey: usedKey,
      ),
      reconfirmReason: 'Confirma que eres tú para firmar la declaración de IVA',
      prompt: const SigningKeyPrompt(
        title: 'Firmar la declaración de IVA',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(declarationsRepositoryProvider)
        .presentVat(
          period: period,
          amountCents: amountCents,
          substitute: substitute,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        state = AsyncData(VatDeclarationState(period: period).presented(value));
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'DECLARACION_YA_PRESENTADA' ||
            failure.code == 'MONTO_DESACTUALIZADO') {
          ref.invalidateSelf();
        }
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(vatDeclarationFailureMessage(failure)),
        };
    }
  }
}

/// La forma 35 (retenciones de IVA) de una quincena del agente: lo que el
/// core dice de ella y, con [present], la presentacion firmada. `null` si el
/// core todavia no publica el servicio (la tarjeta se oculta); si la cuenta
/// no es agente, el `build` falla con `NO_ES_AGENTE_RETENCION`.
@Riverpod(retry: _noAutoRetry)
class WithholdingDeclarationNotifier extends _$WithholdingDeclarationNotifier {
  /// Una llave por solicitud (cifras y tipo): un reintento tras un fallo la
  /// reusa y otra cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<WithholdingDeclarationState?> build(
    String period,
    Fortnight fortnight,
  ) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(declarationsRepositoryProvider)
        .withholdings(period, fortnight)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la biometria del sistema antes de firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la forma 35',
  );

  /// Firma y presenta la forma 35 con los [voucherCount] comprobantes y lo
  /// [withheldCents] que se vieron. Con la llave del telefono se firma
  /// `withholdingDeclarationSigningIntent`; si no, autoriza la clave [key],
  /// que no se guarda.
  ///
  /// Al presentarse deja la declaracion en el estado y devuelve
  /// `SignAccepted`. Si cambiaron los comprobantes o ya estaba presentada,
  /// recarga.
  Future<SignResult> present({
    required int voucherCount,
    required int withheldCents,
    required String key,
    bool substitute = false,
  }) async {
    final period = this.period;
    final fortnight = this.fortnight;
    final scope = '$voucherCount|$withheldCents|$substitute';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: withholdingDeclarationSigningIntent(
        period: period,
        fortnight: fortnight,
        voucherCount: voucherCount,
        withheldCents: withheldCents,
        substitute: substitute,
        idempotencyKey: usedKey,
      ),
      reconfirmReason: 'Confirma que eres tú para firmar la forma 35',
      prompt: const SigningKeyPrompt(
        title: 'Firmar la forma 35',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(declarationsRepositoryProvider)
        .presentWithholdings(
          period: period,
          fortnight: fortnight,
          voucherCount: voucherCount,
          withheldCents: withheldCents,
          substitute: substitute,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        final current = state.value;
        state = AsyncData(
          (current ??
                  WithholdingDeclarationState(
                    period: period,
                    fortnight: fortnight,
                    voucherCount: voucherCount,
                    withheldCents: withheldCents,
                  ))
              .presented(value),
        );
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'DECLARACION_YA_PRESENTADA' ||
            failure.code == 'MONTO_DESACTUALIZADO') {
          ref.invalidateSelf();
        }
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(withholdingDeclarationFailureMessage(failure)),
        };
    }
  }
}

/// La forma 99021 (IGTF) de una quincena: la planilla que el core arma con
/// las facturas emitidas y, con [present], la presentacion firmada. `null`
/// si el core todavia no publica el servicio; si la cuenta no percibe IGTF,
/// el `build` falla con `NO_PERCIBE_IGTF` (la tarjeta se oculta).
@Riverpod(retry: _noAutoRetry)
class IgtfDeclarationNotifier extends _$IgtfDeclarationNotifier {
  /// Una llave por solicitud (cifras y tipo): un reintento tras un fallo la
  /// reusa y otra cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<IgtfDeclarationState?> build(
    String period,
    Fortnight fortnight,
  ) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(declarationsRepositoryProvider)
        .igtf(period, fortnight)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la biometria del sistema antes de firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la declaración del IGTF',
  );

  /// Firma y presenta la forma 99021 con las [operations] operaciones y el
  /// impuesto [taxCents] que se vieron. Con la llave del telefono se firma
  /// `igtfDeclarationSigningIntent`; si no, autoriza la clave [key], que no
  /// se guarda.
  ///
  /// Al presentarse deja la declaracion en el estado y devuelve
  /// `SignAccepted`. Si cambiaron las facturas o ya estaba presentada,
  /// recarga.
  Future<SignResult> present({
    required int operations,
    required int taxCents,
    required String key,
    bool supplement = false,
  }) async {
    final period = this.period;
    final fortnight = this.fortnight;
    final scope = '$operations|$taxCents|$supplement';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: igtfDeclarationSigningIntent(
        period: period,
        fortnight: fortnight,
        operations: operations,
        taxCents: taxCents,
        supplement: supplement,
        idempotencyKey: usedKey,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar la declaración del IGTF',
      prompt: const SigningKeyPrompt(
        title: 'Firmar la declaración del IGTF',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(declarationsRepositoryProvider)
        .presentIgtf(
          period: period,
          fortnight: fortnight,
          operations: operations,
          taxCents: taxCents,
          supplement: supplement,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        final current = state.value;
        state = AsyncData(
          (current ??
                  IgtfDeclarationState(
                    period: period,
                    fortnight: fortnight,
                    taxCents: taxCents,
                  ))
              .presented(value),
        );
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'DECLARACION_YA_PRESENTADA' ||
            failure.code == 'MONTO_DESACTUALIZADO') {
          ref.invalidateSelf();
        }
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(igtfDeclarationFailureMessage(failure)),
        };
    }
  }
}

/// Si el core ofrece el aporte DPP (forma 99019): responde para el mes
/// anterior. Un fallo o un 404 cuentan como que no: es solo para mostrar u
/// ocultar el acceso.
@Riverpod(retry: _noAutoRetry)
Future<bool> dppAvailable(Ref ref) async {
  try {
    final period = dppPeriods(DateTime.now(), count: 1).first;
    return await ref.watch(dppDeclarationProvider(period).future) != null;
  } on Object {
    return false;
  }
}

/// El calculo del core del aporte DPP para [employees] empleados (y, si se
/// dan, [declaredSalariesCents]) en el mes [period].
@Riverpod(retry: _noAutoRetry)
Future<DppCalculation> dppCalculation(
  Ref ref,
  String period,
  int employees,
  int? declaredSalariesCents,
) async {
  requireInvoicingAccount(ref);
  return switch (await ref
      .watch(declarationsRepositoryProvider)
      .calculateDpp(
        period: period,
        employees: employees,
        declaredSalariesCents: declaredSalariesCents,
      )) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(
      ValidationFailure(
        message: dppDeclarationFailureMessage(failure),
        code: failure.code,
      ),
    ),
  };
}

/// La declaracion del aporte DPP de un mes: lo que el core dice de ella y,
/// con [present], la presentacion firmada. `null` si el core todavia no
/// publica el servicio.
@Riverpod(retry: _noAutoRetry)
class DppDeclarationNotifier extends _$DppDeclarationNotifier {
  /// Una llave por solicitud (cifras): un reintento tras un fallo la reusa y
  /// otra cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<DppDeclarationState?> build(String period) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(declarationsRepositoryProvider)
        .dpp(period)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la biometria del sistema antes de firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la declaración del aporte DPP',
  );

  /// Firma y presenta la forma 99019 con los [employees] empleados, los
  /// [declaredSalariesCents] y el impuesto [taxCents] que se vieron. Con la
  /// llave del telefono se firma `dppDeclarationSigningIntent`; si no,
  /// autoriza la clave [key], que no se guarda.
  ///
  /// Al presentarse deja la declaracion en el estado y devuelve
  /// `SignAccepted`. Si cambio el calculo o ya estaba presentada, recarga.
  Future<SignResult> present({
    required int employees,
    required int? declaredSalariesCents,
    required int taxCents,
    required String key,
  }) async {
    final period = this.period;
    final scope = '$employees|$declaredSalariesCents|$taxCents';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: dppDeclarationSigningIntent(
        period: period,
        employees: employees,
        declaredSalariesCents: declaredSalariesCents,
        taxCents: taxCents,
        idempotencyKey: usedKey,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar la declaración del aporte DPP',
      prompt: const SigningKeyPrompt(
        title: 'Firmar la declaración del aporte DPP',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(declarationsRepositoryProvider)
        .presentDpp(
          period: period,
          employees: employees,
          declaredSalariesCents: declaredSalariesCents,
          taxCents: taxCents,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        state = AsyncData(
          (state.value ?? DppDeclarationState(period: period)).presented(value),
        );
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'DECLARACION_YA_PRESENTADA' ||
            failure.code == 'MONTO_DESACTUALIZADO') {
          ref.invalidateSelf();
        }
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(dppDeclarationFailureMessage(failure)),
        };
    }
  }
}
