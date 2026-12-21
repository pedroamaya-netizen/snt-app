import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/tax_account/billboard_dtos.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_api.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';

/// Cuenta tributaria de quien inicio sesion.
///
/// La consumen la Cartelera (cartelera), el Calendario y el Inicio
/// (calendario de obligaciones) y Mis Pagos (estado de cuenta), y por eso
/// vive en `core` (regla 6 de CLAUDE.md). Devuelve DTOs dentro de un
/// [Result]: **aca muere el `DioException`**, y cada feature mapea a su entity
/// en su `data/`.
///
/// **Cada metodo devuelve la lista completa**, no una pagina: una Cartelera
/// partida mostraria un total que no cuadra con lo que se ve.
///
/// **Nunca lanza.**
abstract interface class TaxAccountSource {
  /// `GET /api/compromisos`: la deuda viva.
  Future<Result<List<PaymentCommitmentDto>>> commitments();

  /// `GET /api/obligaciones/calendario`: lo que vence hasta dentro de 12
  /// meses. Con [from], tambien lo pasado de IVA e ISLR desde ese dia, con
  /// su `pagado` y su `vencida`.
  Future<Result<ObligationCalendarDto>> obligationCalendar({DateTime? from});

  /// `GET /api/obligaciones/cartelera`: lo que vence o vencio en 30 dias y
  /// lo pagado en los ultimos 30.
  Future<Result<TaxBillboardDto>> billboard();

  /// `GET /api/estado-cuenta/transacciones` entre [from] y [to].
  Future<Result<List<AccountTransactionDto>>> transactions({
    required DateTime from,
    required DateTime to,
  });

  /// `GET /api/catalogos/impuestos`: la lista de impuestos del portal.
  Future<Result<List<TaxCatalogEntryDto>>> taxCatalog();

  /// `GET /api/compromisos/pago-electronico`: la planilla del compromiso
  /// [commitmentId] y los bancos donde pagarla por internet.
  Future<Result<ElectronicPaymentDto>> electronicPayment(int commitmentId);

  /// `GET /api/estado-cuenta/no-conciliados` entre [from] y [to].
  Future<Result<List<UnreconciledPaymentDto>>> unreconciled({
    required DateTime from,
    required DateTime to,
  });
}

/// Implementacion real sobre [TaxAccountApi].
///
/// Pide paginas del tamaño maximo que acepta el backend y las recorre todas.
/// El backend trae la lista entera del procedimiento en cada request y pagina
/// en memoria, asi que pedir de a 200 es lo que menos veces ejecuta la
/// consulta en Oracle.
///
/// Sin cache: la deuda cambia cuando el contribuyente paga, y una pantalla que
/// sigue mostrando un compromiso ya pagado genera la consulta que la app
/// deberia evitar.
class ApiTaxAccountSource implements TaxAccountSource {
  /// Crea la fuente.
  const ApiTaxAccountSource(this._api);

  final TaxAccountApi _api;

  /// Tamaño de pagina: el maximo que acepta el backend.
  static const pageSize = 200;

  /// Tope de paginas, por si el backend informara un `totalPaginas` que nunca
  /// se alcanza. 50 paginas de 200 son 10.000 filas: mas que eso no se puede
  /// mostrar en un telefono de todos modos.
  static const maxPages = 50;

  @override
  Future<Result<List<PaymentCommitmentDto>>> commitments() => _all(
    (page) => _api.commitments(page: page, size: pageSize),
    PaymentCommitmentDto.fromJson,
  );

  @override
  Future<Result<ObligationCalendarDto>> obligationCalendar({
    DateTime? from,
  }) => _one(
    () => _api.obligationCalendar(
      from: switch (from) {
        final day? => toIsoDate(day),
        null => null,
      },
    ),
    ObligationCalendarDto.fromJson,
  );

  @override
  Future<Result<TaxBillboardDto>> billboard() =>
      _one(_api.billboard, TaxBillboardDto.fromJson);

  @override
  Future<Result<List<AccountTransactionDto>>> transactions({
    required DateTime from,
    required DateTime to,
  }) => _all(
    (page) => _api.transactions(
      from: toIsoDate(from),
      to: toIsoDate(to),
      page: page,
      size: pageSize,
    ),
    AccountTransactionDto.fromJson,
  );

  @override
  Future<Result<List<UnreconciledPaymentDto>>> unreconciled({
    required DateTime from,
    required DateTime to,
  }) => _all(
    (page) => _api.unreconciled(
      from: toIsoDate(from),
      to: toIsoDate(to),
      page: page,
      size: pageSize,
    ),
    UnreconciledPaymentDto.fromJson,
  );

  @override
  Future<Result<ElectronicPaymentDto>> electronicPayment(int commitmentId) =>
      _one(
        () => _api.electronicPayment(commitmentId: commitmentId),
        ElectronicPaymentDto.fromJson,
      );

  @override
  Future<Result<List<TaxCatalogEntryDto>>> taxCatalog() async {
    try {
      final json = await _api.taxCatalog() as List<dynamic>;
      return Success([
        for (final item in json)
          TaxCatalogEntryDto.fromJson(item as Map<String, dynamic>),
      ]);
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// Una respuesta que no se pagina: el objeto entero.
  Future<Result<T>> _one<T>(
    Future<dynamic> Function() fetch,
    T Function(Map<String, dynamic>) read,
  ) async {
    try {
      return Success(read(await fetch() as Map<String, dynamic>));
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  Future<Result<List<T>>> _all<T>(
    Future<dynamic> Function(int page) fetch,
    T Function(Map<String, dynamic>) item,
  ) async {
    try {
      final items = <T>[];
      for (var page = 0; page < maxPages; page++) {
        final json = await fetch(page) as Map<String, dynamic>;
        final result = TaxAccountPageDto.fromJson(json, item);
        items.addAll(result.content);
        if (!result.hasNext) break;
      }
      return Success(items);
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un cambio de contrato revienta en el `fromJson` con un `TypeError`, no
      // con un `DioException`. Dejarlo escapar seria un crash.
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Implementacion en memoria para `USE_FAKE_AUTH`.
///
/// **No inventa datos**: devuelve los ejemplos de respuesta publicados en la
/// coleccion de backend (export del 2026-09-23), tal cual, sin mirar el rango
/// de fechas pedido. Asi la app en modo demo muestra lo que el servicio
/// devuelve de verdad, incluidas sus rarezas: fechas `null`, una transaccion
/// pendiente de conciliacion y la lista de no conciliados vacia.
class FakeTaxAccountSource implements TaxAccountSource {
  /// Crea el fake.
  const FakeTaxAccountSource({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  /// Ejemplo de "Compromisos de pago (propios)".
  static const commitmentsExample = <Map<String, dynamic>>[
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '02/2026',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000101',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 62000,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325961,
      'noExpediente': '202060000263000000046',
      'idCompromiso': 339737624,
    },
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '01/2025',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000083',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 126341.76,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325943,
      'noExpediente': '202060000263000000038',
      'idCompromiso': 339737613,
    },
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '03/2026',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000091',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 62000,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325951,
      'noExpediente': '202060000263000000042',
      'idCompromiso': 339737618,
    },
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '06/2026',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000080',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 341832,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325940,
      'noExpediente': '202060000263000000037',
      'idCompromiso': 339737611,
    },
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '01/2025',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000084',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 140037.6,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325944,
      'noExpediente': '202060000263000000039',
      'idCompromiso': 339737614,
    },
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '04/2026',
      'tipoDocumento': 'Pago Declaracion',
      'nroDocumento': '2600000090',
      'concepto': 'TOTAL A PAGAR IVA',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 62000,
      'situacion': 'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
      'idDocumentoOrigen': 348325950,
      'noExpediente': '202060000263000000041',
      'idCompromiso': 339737617,
    },
  ];

  /// Ejemplo "example - data" de "Estado de cuenta - transacciones".
  static const transactionsExample = <Map<String, dynamic>>[
    {
      'impuesto': '30',
      'renta': 'IVA',
      'periodo': '03/2025',
      'tipoDocumento': 'Declaracion',
      'codTipoDocumento': '00',
      'nroDocumento': '2500544970',
      'concepto': 'Total A Pagar Iva',
      'codConcepto': '1628',
      'descripcionTransaccion': 'TOTAL A PAGAR IVAOriginal   Periodo: 03/2025',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 337957.23,
      'situacion': 'Pendiente Conciliacion',
      'codSituacion': '00',
      'idDocumentoOrigen': 348191602,
      'idOrigen': 348191602,
      'naturaleza': 'DB',
      'noExpediente': '202060000253000060258',
      'mostrarNumeroCertificado': false,
    },
    {
      'impuesto': '28',
      'renta': 'ISLR',
      'periodo': '12/2025',
      'tipoDocumento': 'Declaracion',
      'codTipoDocumento': '00',
      'nroDocumento': '2500001114',
      'concepto': 'Declaracion Estimada Islr Personas Juridicas',
      'codConcepto': '5259',
      'descripcionTransaccion': 'Declaracion Original.Periodo: 12/2025',
      'fechaVencimiento': null,
      'fechaOperacion': null,
      'origen': 'Internet',
      'monto': 0,
      'situacion': 'Conciliado',
      'codSituacion': '20',
      'idDocumentoOrigen': 348181625,
      'idOrigen': 348181625,
      'naturaleza': 'DB',
      'noExpediente': '202060000252800000019',
      'mostrarNumeroCertificado': true,
    },
  ];

  /// Ejemplo real de "Calendario de obligaciones" (respuesta de dev del
  /// 2026-11-04, publicada en la coleccion de backend).
  static const obligationCalendarExample = <String, dynamic>{
    'cubiertoHasta': '2027-01-15',
    'obligaciones': [
      {
        'impuesto': '30',
        'nombre': '30-IMPUESTO AL VALOR AGREGADO',
        'periodo': '202610',
        'porcion': 1,
        'fechaVencimiento': '2026-11-16',
        'fechaDeclaracion': '2026-11-16',
        'diasRestantes': 13,
        'prioridad': 'MEDIA',
        'montoEstimado': null,
        'pagado': false,
      },
      {
        'impuesto': '30',
        'nombre': '30-IMPUESTO AL VALOR AGREGADO',
        'periodo': '202611',
        'porcion': 1,
        'fechaVencimiento': '2026-12-15',
        'fechaDeclaracion': '2026-12-15',
        'diasRestantes': 42,
        'prioridad': 'BAJA',
        'montoEstimado': null,
        'pagado': false,
      },
      {
        'impuesto': '30',
        'nombre': '30-IMPUESTO AL VALOR AGREGADO',
        'periodo': '202612',
        'porcion': 1,
        'fechaVencimiento': '2027-01-15',
        'fechaDeclaracion': '2027-01-15',
        'diasRestantes': 73,
        'prioridad': 'BAJA',
        'montoEstimado': null,
        'pagado': false,
      },
    ],
  };

  /// Ejemplo de las guias de backend de la cartelera (2026-11-15:
  /// `cartelera-del-contribuyente.md` y `cartelera-mobile.md`), con la forma
  /// nueva (`porPagar`, `id`, `rif`). Armado y no capturado: en dev no hay un
  /// contribuyente con datos vigentes. Supone hoy = 2026-11-03, asi que
  /// `diasRestantes` y `prioridad` son relativos a esa fecha. Se suma el
  /// `PAGO` del IVA que la guia menciona en Bruno, y la `DECLARACION` es del
  /// impuesto 35, porque un `PAGO` oculta la `DECLARACION` del mismo impuesto
  /// y periodo.
  static const billboardExample = <String, dynamic>{
    'rif': 'J313371661',
    'cubiertoHasta': '2027-01-15',
    'porPagar': [
      {
        'id': 'OBLIGACION-29-202610-1',
        'impuesto': '29',
        'nombre': 'DECLARACION ESTIMADA ISLR PERSONAS NATURALES',
        'periodo': '202610',
        'porcion': 1,
        'fechaVencimiento': '2026-10-15',
        'diasRestantes': -19,
        'estado': 'VENCIDA',
        'prioridad': null,
        'montoEstimado': 1250.00,
      },
      {
        'id': 'OBLIGACION-30-202610',
        'impuesto': '30',
        'nombre': '30-IMPUESTO AL VALOR AGREGADO',
        'periodo': '202610',
        'porcion': null,
        'fechaVencimiento': '2026-11-10',
        'diasRestantes': 7,
        'estado': 'PROXIMA',
        'prioridad': 'ALTA',
        'montoEstimado': null,
      },
    ],
    'pagadas': [
      {
        'id': 'PAGO-339739710',
        'origen': 'PAGO',
        'impuesto': '28',
        'nombre': 'DECLARACION ESTIMADA ISLR PERSONAS JURIDICAS',
        'periodo': '202611',
        'porcion': 1,
        'fecha': '2026-10-30',
        'monto': 840.75,
      },
      {
        'id': 'PAGO-339739655',
        'origen': 'PAGO',
        'impuesto': '30',
        'nombre': '30-IMPUESTO AL VALOR AGREGADO',
        'periodo': '202609',
        'porcion': 1,
        'fecha': '2026-10-15',
        'monto': 53420.00,
      },
      {
        'id': 'DECLARACION-348336239',
        'origen': 'DECLARACION',
        'impuesto': '35',
        'nombre': '35-REGIMEN DE RETENCIONES DE IVA',
        'periodo': '202609',
        'porcion': null,
        'fecha': '2026-10-14',
        'monto': null,
      },
    ],
  };

  @override
  Future<Result<TaxBillboardDto>> billboard() async {
    await Future<void>.delayed(latency);
    return Success(TaxBillboardDto.fromJson(billboardExample));
  }

  @override
  Future<Result<ObligationCalendarDto>> obligationCalendar({
    DateTime? from,
  }) async {
    await Future<void>.delayed(latency);
    return Success(ObligationCalendarDto.fromJson(obligationCalendarExample));
  }

  @override
  Future<Result<List<PaymentCommitmentDto>>> commitments() async {
    await Future<void>.delayed(latency);
    return Success([
      for (final json in commitmentsExample)
        PaymentCommitmentDto.fromJson(json),
    ]);
  }

  @override
  Future<Result<List<AccountTransactionDto>>> transactions({
    required DateTime from,
    required DateTime to,
  }) async {
    await Future<void>.delayed(latency);
    return Success([
      for (final json in transactionsExample)
        AccountTransactionDto.fromJson(json),
    ]);
  }

  /// Ejemplo de "Catalogo de impuestos" (export del 2026-09-23), tal cual.
  static const taxCatalogExample = <(String, String)>[
    ('19', '19-DECLARACIÓN ESPECIAL PARA LA PROTECCIÓN DE LAS PENSIONES'),
    ('20', '20-IMPUESTO A LAS GRANDES TRANSACCIONES FINANCIERAS 2%'),
    ('21', '21-IMPUESTO A LAS GRANDES TRANSACCIONES FINANCIERAS 2% Y 3% '),
    ('25', '25-IMPUESTO SOBRE LA RENTA A PERSONAS NATURALES'),
    ('26', '26-IMPUESTO SOBRE LA RENTA A PERSONAS JURÍDICAS'),
    ('30', '30-IMPUESTO AL VALOR AGREGADO'),
    ('32', '32-SUCESIONES, DONACIONES Y DEMAS RAMOS CONEXOS'),
    ('35', '35-REGIMEN DE RETENCIÓN DE IVA'),
    ('44', '44-ANTICIPO IMPUESTO SOBRE LA RENTA'),
    ('57', '57-ANTICIPO IMPUESTO AL VALOR AGREGADO'),
    ('22', 'ACTIVIDADES DE JUEGOS DE ENVITE O AZAR'),
    ('62', 'DECLARACION DE IMPUESTO RETENIDO POR CUENTA DE TERCEROS'),
    ('65', 'DECLARACION DEL IMPUESTO PERCIBIDO EN VENTAS REALIZADAS'),
    ('28', 'DECLARACION ESTIMADA ISLR PERSONAS JURIDICAS'),
    ('29', 'DECLARACION ESTIMADA ISLR PERSONAS NATURALES'),
    ('20B', 'IMPUESTO A LAS TRANSACCIONES FINANCIERAS'),
    ('15', 'IMPUESTO AL VALOR AGREGADO (DIVISA)'),
    ('30G', 'IMPUESTO AL VALOR AGREGADO A ENTES GUBERNAMENTALES'),
    (
      '24',
      'INFORMATIVA DE LAS INVERSIONES EN JURISDICCIONES DE BAJA IMPOSICION '
          'FISCAL',
    ),
    ('34', 'IVA BIENES EXENTOS O EXONERADOS'),
    ('00000', 'OTROS INGRESOS DE ORGANISMOS PUBLICOS '),
    ('500', 'REGIMEN DE ADUANAS'),
    ('18', 'REGIMEN DE RETENCION DE LOTERIA'),
    ('12', 'RET. ISLR  PERSONAS NAT. NO RESIDENTES'),
    ('11', 'RET. ISLR  PERSONAS NAT. RESIDENTES'),
    ('75', 'RETENCION DE DIVIDENDOS Y ACCIONES '),
    ('76', 'RETENCION DE GANANCIAS FORTUITAS'),
    (
      '36',
      'RETENCION DE IVA A LAS TARJETAS DE CREDITO Y DEBITO Y TRANSFERENCIA',
    ),
    ('74', 'RETENCION DE SALARIOS Y OTRAS RETENCIONES'),
    ('14', 'RETENCIÓN DE ISLR A PERSONAS JURIDICAS NO DOMICILIADAS'),
    ('13', 'RETENCIÓN DE ISLR A PERSONAS JURÍDICAS DOMICILIADAS'),
  ];

  @override
  Future<Result<List<TaxCatalogEntryDto>>> taxCatalog() async {
    await Future<void>.delayed(latency);
    return Success([
      for (final (code, description) in taxCatalogExample)
        TaxCatalogEntryDto(codigo: code, descripcion: description),
    ]);
  }

  /// Ejemplo «200 - planilla y los 8 bancos del diseño» de la coleccion
  /// de backend (`Pago electronico de compromiso.yml`), tal cual.
  static const electronicPaymentExample = <String, dynamic>{
    'idCompromiso': 339757845,
    'forma': '99030',
    'planilla': '2600001165',
    'monto': 10000,
    'fechaVencimiento': '2024-05-15',
    'bancos': [
      {
        'nombre': 'Bancamiga',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/Bancamigalogo.png',
        'url': 'https://www.bancamiga.com/',
      },
      {
        'nombre': 'Bancaribe',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/Bancaribe.png',
        'url': 'https://www.bancaribe.com.ve/',
      },
      {
        'nombre': 'Banco de Venezuela',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/BancodeVenezuela.png',
        'url': 'https://www.bancodevenezuela.com/',
      },
      {
        'nombre': 'Banco del Tesoro',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2026/08/bt-logo-new.png',
        'url': 'https://www.bt.com.ve/',
      },
      {
        'nombre': 'Banco Digital de los Trabajadores',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/BancoDigitaldelosTrabajadores.png',
        'url': 'https://www.bdt.com.ve/',
      },
      {
        'nombre': 'Banco Plaza',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/BancoPlaza.png',
        'url': 'https://www.bancoplaza.com/',
      },
      {
        'nombre': 'Banplus',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/Banplus.png',
        'url': 'https://www.banplus.com/site/p_contenido.php',
      },
      {
        'nombre': 'Bancrecer',
        'logo': 'https://seniatenlinea.seniat.gob.ve/wp-content/uploads/2025/02/Bancrecer.png',
        'url': 'https://www.bancrecer.com.ve/',
      },
    ],
  };

  /// Sin mirar [commitmentId]: devuelve el ejemplo publicado.
  @override
  Future<Result<ElectronicPaymentDto>> electronicPayment(
    int commitmentId,
  ) async {
    await Future<void>.delayed(latency);
    return Success(ElectronicPaymentDto.fromJson(electronicPaymentExample));
  }

  /// El unico ejemplo publicado de no conciliados es una pagina vacia.
  @override
  Future<Result<List<UnreconciledPaymentDto>>> unreconciled({
    required DateTime from,
    required DateTime to,
  }) async {
    await Future<void>.delayed(latency);
    return const Success([]);
  }
}
