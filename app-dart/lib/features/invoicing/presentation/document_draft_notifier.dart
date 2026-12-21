import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'document_draft_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Lo que necesita el asistente de una factura o proforma nueva.
class DraftContext {
  /// Crea los datos.
  const DraftContext({
    required this.certificateStatus,
    required this.issuer,
    required this.ownTaxId,
    this.deviceCertificateStatus,
    this.exchangeRate,
    this.referenceRates,
  });

  /// Estado del certificado de la cuenta.
  final CertificateStatus certificateStatus;

  /// Estado del certificado del telefono en el core, o `null` si la cuenta no
  /// firma con el telefono.
  final CertificateStatus? deviceCertificateStatus;

  /// Si el certificado de la cuenta esta activo y puede firmar.
  bool get certificateActive => certificateStatus == CertificateStatus.active;

  /// Si la solicitud del certificado esta en revision («en revisión» del
  /// prototipo).
  bool get certificateInReview =>
      certificateStatus == CertificateStatus.inProcess;

  /// Los datos de la cuenta que emite, del registro del SENIAT, con la
  /// condicion ante el IVA que da hoy el padron (`condicionIva` del modulo)
  /// para la leyenda del formal en la vista previa.
  final FiscalParty issuer;

  /// El RIF de la cuenta, sin guiones.
  final String ownTaxId;

  /// La tasa BCV vigente, o `null` si hoy no hay (o no se pudo leer): entonces
  /// solo se puede emitir en bolivares.
  final ExchangeRate? exchangeRate;

  /// Si se puede emitir en divisas: hace falta la tasa BCV del dia.
  bool get canChargeForeign => exchangeRate != null;

  /// Las tasas vigentes de las monedas de referencia (11/12), o `null` si no
  /// se pudieron leer: entonces solo se ofrece el dolar.
  final List<ExchangeRate>? referenceRates;

  /// Las monedas de referencia que se pueden elegir, el dolar primero si hay
  /// tasa del dia ([referenceOptions]).
  List<ExchangeRate> get referenceChoices =>
      referenceOptions(referenceRates, exchangeRate);

  /// El mismo contexto con otras tasas.
  DraftContext withRates(
    ExchangeRate? rate,
    List<ExchangeRate>? referenceRates,
  ) => DraftContext(
    certificateStatus: certificateStatus,
    deviceCertificateStatus: deviceCertificateStatus,
    issuer: issuer,
    ownTaxId: ownTaxId,
    exchangeRate: rate,
    referenceRates: referenceRates,
  );
}

/// El asistente de la factura (`proforma` falso) o la proforma nueva.
///
/// Carga el modulo (certificado activo; de la lectura compartida, ver
/// `InvoicingModuleCache`) y al emisor. Los datos que se
/// escriben viven en la pantalla; aqui estan las acciones contra el core. La
/// factura se emite en dos pasos: se crea la proforma y se convierte. Las
/// llaves de idempotencia y el id de la proforma creada se guardan mientras
/// la firma falle, para que un reintento solo convierta y nunca cree una
/// segunda proforma.
///
/// Si la conversion termina en un fallo ambiguo (red, tiempo agotado, 5xx:
/// el core pudo emitir la factura sin que lo supieramos), antes de crear
/// otra proforma o de convertir de nuevo se consulta la proforma: si ya esta
/// convertida se recupera su factura en vez de emitir una segunda. Lo
/// guardado solo se olvida tras un resultado definitivo, o cuando los datos
/// cambiaron y se sabe que la proforma no se convirtio.
@Riverpod(retry: _noAutoRetry)
class DocumentDraftNotifier extends _$DocumentDraftNotifier {
  String? _proformaId;
  String? _createKey;
  String? _convertKey;
  String? _saveKey;
  String? _fingerprint;

  /// El cuerpo de la solicitud con que se creo la proforma o se tomo la llave
  /// de creacion: si cambia, ya es otra factura.
  String? _requestBody;

  /// El cuerpo con que se tomo la llave de guardado de la proforma.
  String? _saveBody;

  /// Si el ultimo intento de convertir termino sin saber si el core emitio.
  bool _conversionAmbiguous = false;

  /// Carga el modulo y al emisor.
  @override
  Future<DraftContext> build(bool proforma) async {
    final account = requireInvoicingAccount(ref);
    final repository = ref.watch(fiscalDocumentsRepositoryProvider);
    final (module, issuer, rate, rates) = await (
      ref.watch(invoicingModuleCacheProvider).read(),
      repository.taxpayer(account.taxId),
      repository.exchangeRate(),
      repository.exchangeRates(),
    ).wait;
    final resolvedModule = _valueOrThrow(module);
    return DraftContext(
      certificateStatus: resolvedModule.certificateStatus,
      deviceCertificateStatus: resolvedModule.deviceCertificateStatus,
      // La vista previa avisa lo que el core pondra al emitir: la condicion
      // del padron de hoy, no la del registro del contribuyente.
      issuer: issuerWithCondition(
        _valueOrThrow(issuer),
        resolvedModule.vatCondition,
      ),
      ownTaxId: account.taxId,
      // Las tasas son secundarias: si no se pudo leer la del dolar, solo se
      // factura en bolivares; sin las de referencia, solo se ofrece el dolar.
      exchangeRate: _valueOrNull(rate),
      referenceRates: _valueOrNull(rates),
    );
  }

  static T? _valueOrNull<T extends Object>(Result<T?> result) =>
      switch (result) {
        Success(:final value) => value,
        Error() => null,
      };

  /// Vuelve a leer la tasa BCV y las de referencia (tras
  /// `TASA_BCV_DESACTUALIZADA` o `TASA_REFERENCIA_NO_DISPONIBLE`) sin pasar
  /// la pantalla por «cargando». Si la moneda elegida ya no esta, la
  /// pantalla vuelve a USD y avisa.
  Future<void> refreshExchangeRate() async {
    final current = state.value;
    if (current == null) return;
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    final (rate, rates) = await (
      repository.exchangeRate(),
      repository.exchangeRates(),
    ).wait;
    if (!ref.mounted) return;
    state = AsyncData(
      current.withRates(_valueOrNull(rate), _valueOrNull(rates)),
    );
  }

  /// Si [result] es el rechazo de una tasa vieja o de una moneda de
  /// referencia sin tasa, las vuelve a leer: la pantalla muestra el mensaje
  /// y el reintento ya va con las nuevas.
  Future<void> _refreshIfOutdated(Result<Object?> result) async {
    if (result case Error(:final failure)
        when failure.code == exchangeRateOutdatedCode ||
            failure.code == referenceRateGoneCode) {
      await refreshExchangeRate();
    }
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };

  /// Busca al cliente [rif]. El propio RIF de la cuenta se rechaza.
  Future<Result<FiscalParty>> lookupClient(String rif) {
    final own = requireInvoicingAccount(ref).taxId;
    if (normalizeTaxId(rif) == rawRif(own)) {
      return Future.value(
        const Error(
          ValidationFailure(
            message: 'Es tu propio RIF. No puedes facturarte a ti mismo.',
          ),
        ),
      );
    }
    return ref
        .read(fiscalDocumentsRepositoryProvider)
        .taxpayer(normalizeTaxId(rif));
  }

  /// Guarda la proforma (sin firma). Una llave por borrador: un reintento
  /// tras un fallo de red no la duplica.
  Future<Result<FiscalDocument>> saveProforma(ProformaRequest request) async {
    final body = jsonEncode(request.toJson());
    if (_saveBody != body) _saveKey = null;
    _saveBody = body;
    final result = await ref
        .read(fiscalDocumentsRepositoryProvider)
        .createProforma(request, idempotencyKey: _saveKey ??= _newKey());
    if (result is Success<FiscalDocument>) {
      _saveKey = null;
      ref.invalidate(invoicingHomeProvider);
    }
    await _refreshIfOutdated(result);
    return result;
  }

  /// Emite la factura. Si el core exige la firma del telefono, [key] se
  /// ignora y se autoriza con la firma de la llave del telefono sobre la
  /// huella de la proforma (el dialogo biometrico del sistema sale al
  /// firmar); si no, con la clave [key], que no se guarda. Ver
  /// `conversionAuthorization`.
  ///
  /// Si todavia no hay proforma la crea; luego la convierte. Con una clave
  /// equivocada, bloqueada u otro fallo conserva la proforma y las llaves; un
  /// reintento con el telefono vuelve a firmar la huella de la MISMA proforma.
  Future<SignResult> signInvoice(ProformaRequest request, String key) async {
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    String? fingerprint;
    final body = jsonEncode(request.toJson());
    if (_proformaId != null && _conversionAmbiguous) {
      final recovered = await _checkPending(body);
      if (recovered != null) return recovered;
    } else if (_proformaId != null && _requestBody != body) {
      // Un resultado definitivo previo (no se convirtio) y datos nuevos:
      // otra factura.
      resetPending();
    }
    if (_requestBody != body) {
      _createKey = null;
      _requestBody = body;
    }
    var proformaId = _proformaId;
    if (proformaId == null) {
      final created = await repository.createProforma(
        request,
        idempotencyKey: _createKey ??= _newKey(),
      );
      switch (created) {
        case Success(:final value):
          proformaId = _proformaId = value.id;
          _fingerprint = fingerprint = value.fingerprint;
        case Error(:final failure):
          // Con una tasa vieja la vuelve a leer: el reintento cambia el cuerpo
          // y, con el, la llave de creacion.
          await _refreshIfOutdated(created);
          return SignFailed(failure.message);
      }
    }
    fingerprint ??= _fingerprint;
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: fingerprint,
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await repository.convertProforma(
      proformaId,
      authorization: authorization,
      idempotencyKey: _convertKey ??= _newKey(),
    );
    switch (result) {
      case Success(:final value):
        resetPending();
        ref.invalidate(invoicingHomeProvider);
        return SignDone(value);
      case Error(:final failure):
        _conversionAmbiguous = _isAmbiguous(failure);
        onSigningFailure(ref, failure);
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
          _ => SignFailed(failure.message),
        };
    }
  }

  /// Olvida la proforma creada y las llaves. La pantalla lo llama cuando
  /// empieza otra factura. Editar el borrador no lo necesita: [signInvoice]
  /// compara el cuerpo de la solicitud y decide solo.
  void resetPending() {
    _proformaId = null;
    _createKey = null;
    _convertKey = null;
    _saveKey = null;
    _fingerprint = null;
    _requestBody = null;
    _saveBody = null;
    _conversionAmbiguous = false;
  }

  /// Si [failure] deja dudas de si el core emitio: no hubo respuesta, fue un
  /// 5xx, no se supo qué paso, o el core dice que la proforma ya se convirtio
  /// (quizas por un intento anterior nuestro).
  static bool _isAmbiguous(Failure failure) =>
      failure is NetworkFailure ||
      failure is ServerFailure ||
      failure is UnknownFailure ||
      failure.code == 'PROFORMA_YA_CONVERTIDA';

  /// Consulta la proforma guardada antes de crear o convertir otra vez.
  ///
  /// Devuelve el resultado final si ya esta convertida (`SignDone` con su
  /// factura) o si no se pudo comprobar (`SignFailed`, sin emitir nada). Si
  /// no esta convertida devuelve `null`: se sabe que no hay factura, asi que
  /// la ambiguedad se cierra y, si los datos cambiaron ([body] distinto), se
  /// olvida esa proforma para crear una nueva.
  Future<SignResult?> _checkPending(String body) async {
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    final proformaId = _proformaId!;
    final found = await repository.document(proformaId);
    switch (found) {
      case Error(:final failure) when failure is NotFoundFailure:
        resetPending();
        return null;
      case Error(:final failure):
        return SignFailed(failure.message);
      case Success(:final value):
        if (value.status != FiscalDocumentStatus.proformaConverted) {
          _conversionAmbiguous = false;
          if (_requestBody != body) resetPending();
          return null;
        }
        final invoiceId = value.invoiceId;
        if (invoiceId == null) {
          return const SignFailed(
            'La proforma ya se convirtió en factura. Búscala en tus '
            'documentos emitidos.',
          );
        }
        final invoice = await repository.document(invoiceId);
        switch (invoice) {
          case Success(:final value):
            resetPending();
            ref.invalidate(invoicingHomeProvider);
            return SignDone(value);
          case Error(:final failure):
            return SignFailed(failure.message);
        }
    }
  }

  /// Pide la biometria del sistema para firmar la factura. `null` si se
  /// confirmo; si no, el problema a mostrar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la factura',
  );

  static String _newKey() => newIdempotencyKey();
}
