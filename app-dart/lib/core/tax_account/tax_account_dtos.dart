import 'package:freezed_annotation/freezed_annotation.dart';

part 'tax_account_dtos.freezed.dart';
part 'tax_account_dtos.g.dart';

/// Una pagina de `tax-account-service`.
///
/// Es la forma de `PaginaDto` del backend: el procedimiento almacenado trae la
/// lista entera y el servicio la pagina en memoria, asi que [totalItems] es el
/// total real y no una estimacion.
///
/// **Escrita a mano y no con freezed**: tiene una `List`, y freezed 3.2.5
/// genera para eso codigo que no compila (seccion 7 de CLAUDE.md).
@immutable
class TaxAccountPageDto<T> {
  /// Crea la pagina.
  const TaxAccountPageDto({
    required this.content,
    required this.page,
    required this.size,
    required this.totalItems,
    required this.totalPages,
  });

  /// Deserializa desde JSON, con [item] para cada elemento de `contenido`.
  ///
  /// Un campo numerico ausente se lee como cero: es lo que devuelve el backend
  /// para una consulta sin resultados, y asi un cambio menor del contrato no
  /// convierte una lista vacia en un error.
  factory TaxAccountPageDto.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    final raw = json['contenido'] as List<dynamic>? ?? const [];
    return TaxAccountPageDto(
      content: [
        for (final element in raw) item(element as Map<String, dynamic>),
      ],
      page: (json['pagina'] as num?)?.toInt() ?? 0,
      size: (json['tamano'] as num?)?.toInt() ?? 0,
      totalItems: (json['totalItems'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPaginas'] as num?)?.toInt() ?? 0,
    );
  }

  /// `contenido`: los elementos de esta pagina.
  final List<T> content;

  /// `pagina`: indice de pagina, base cero.
  final int page;

  /// `tamano`: tamaño de pagina que aplico el backend.
  final int size;

  /// `totalItems`: total de elementos que devolvio el procedimiento.
  final int totalItems;

  /// `totalPaginas`: total de paginas disponibles.
  final int totalPages;

  /// `true` si despues de esta pagina hay otra.
  bool get hasNext => page + 1 < totalPages;
}

/// Un compromiso de pago de `GET /api/compromisos`.
///
/// Refleja `CompromisoPagoDto` del backend con sus nombres. Todo es opcional:
/// los campos salen de un cursor de Oracle y `fechaVencimiento` y
/// `fechaOperacion` llegan `null` en todos los ejemplos publicados.
///
/// `monto` esta en **bolivares vigentes**; el backend no expone el importe
/// historico pre-reconversion.
@freezed
abstract class PaymentCommitmentDto with _$PaymentCommitmentDto {
  /// Crea el DTO.
  const factory PaymentCommitmentDto({
    /// Codigo de impuesto ("30").
    String? impuesto,

    /// Nombre corto del impuesto ("IVA").
    String? renta,

    /// Periodo `MM/YYYY` ("02/2026").
    String? periodo,

    /// Tipo de documento ("Pago Declaracion").
    String? tipoDocumento,

    /// Numero de documento ("2600000101").
    String? nroDocumento,

    /// Concepto ("TOTAL A PAGAR IVA").
    String? concepto,

    /// Vencimiento, ISO `yyyy-MM-dd`.
    String? fechaVencimiento,

    /// Fecha de operacion, ISO `yyyy-MM-dd`.
    String? fechaOperacion,

    /// Canal de origen ("Internet").
    String? origen,

    /// Importe en bolivares vigentes.
    num? monto,

    /// Situacion en texto libre, sin codigo
    /// ("Porcion:  1/1 Pendiente De Cancelacion - Vencido").
    String? situacion,

    /// Id del documento de origen.
    int? idDocumentoOrigen,

    /// Numero de expediente.
    String? noExpediente,

    /// Id del compromiso.
    int? idCompromiso,
  }) = _PaymentCommitmentDto;

  /// Deserializa desde JSON.
  factory PaymentCommitmentDto.fromJson(Map<String, dynamic> json) =>
      _$PaymentCommitmentDtoFromJson(json);
}

/// Un movimiento de `GET /api/estado-cuenta/transacciones`.
///
/// Refleja `TransaccionCuentaDto`. Dos reglas ya vienen aplicadas por el
/// backend: una transaccion en `00` que el compromiso da por conciliada sale en
/// `20`, y las notas de credito (`NC`) no se devuelven.
@freezed
abstract class AccountTransactionDto with _$AccountTransactionDto {
  /// Crea el DTO.
  const factory AccountTransactionDto({
    /// Codigo de impuesto ("30").
    String? impuesto,

    /// Nombre corto del impuesto ("IVA").
    String? renta,

    /// Periodo `MM/YYYY`.
    String? periodo,

    /// Tipo de documento ("Declaracion").
    String? tipoDocumento,

    /// Codigo del tipo de documento ("00").
    String? codTipoDocumento,

    /// Numero de documento.
    String? nroDocumento,

    /// Concepto ("Total A Pagar Iva").
    String? concepto,

    /// Codigo del concepto ("1628").
    String? codConcepto,

    /// Descripcion larga del movimiento.
    String? descripcionTransaccion,

    /// Vencimiento, ISO `yyyy-MM-dd`.
    String? fechaVencimiento,

    /// Fecha de operacion, ISO `yyyy-MM-dd`.
    String? fechaOperacion,

    /// Canal de origen ("Internet").
    String? origen,

    /// Importe en bolivares vigentes.
    num? monto,

    /// Situacion en texto ("Conciliado").
    String? situacion,

    /// Codigo de situacion: `00` pendiente de conciliacion, `20` conciliado.
    String? codSituacion,

    /// Id del documento de origen.
    int? idDocumentoOrigen,

    /// Id de origen de la transaccion.
    int? idOrigen,

    /// Naturaleza del movimiento ("DB").
    String? naturaleza,

    /// Numero de expediente.
    String? noExpediente,

    /// Si la fila ofrece numero de certificado. Lo deriva el backend.
    bool? mostrarNumeroCertificado,
  }) = _AccountTransactionDto;

  /// Deserializa desde JSON.
  factory AccountTransactionDto.fromJson(Map<String, dynamic> json) =>
      _$AccountTransactionDtoFromJson(json);
}

/// Un pago de `GET /api/estado-cuenta/no-conciliados`.
///
/// Refleja `PartidaNoConciliadaDto`: un pago que el contribuyente hizo y que
/// todavia no se concilio contra ningun compromiso. El backend ya repara el
/// periodo a `MM/YYYY`. La referencia del pago es [nroDocumento].
@freezed
abstract class UnreconciledPaymentDto with _$UnreconciledPaymentDto {
  /// Crea el DTO.
  const factory UnreconciledPaymentDto({
    /// Codigo de impuesto.
    String? impuesto,

    /// Nombre corto del impuesto.
    String? renta,

    /// Numero de documento.
    String? nroDocumento,

    /// Periodo `MM/YYYY`.
    String? periodo,

    /// Fecha de recaudacion, ISO `yyyy-MM-dd`.
    String? fechaRecaudacion,

    /// Fecha de operacion, ISO `yyyy-MM-dd`.
    String? fechaOperacion,

    /// Importe en bolivares vigentes.
    num? monto,

    /// Descripcion del pago.
    String? descripcion,

    /// Codigo del banco del pago (`191`), o `null` si el pago no tiene
    /// banco. Desde T6 (develop, 2026-12).
    int? codigoBanco,

    /// Nombre del banco, en mayusculas
    /// («BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA, S.A)»), o `null`.
    String? nombreBanco,
  }) = _UnreconciledPaymentDto;

  /// Deserializa desde JSON.
  factory UnreconciledPaymentDto.fromJson(Map<String, dynamic> json) =>
      _$UnreconciledPaymentDtoFromJson(json);
}

/// Un impuesto de `GET /api/catalogos/impuestos`.
///
/// Refleja `Impuesto` del backend. `descripcion` llega en mayusculas y, en
/// los diez primeros, con el codigo delante («30-IMPUESTO AL VALOR
/// AGREGADO»). Escrito a mano: son dos campos y no hace falta codegen.
@immutable
class TaxCatalogEntryDto {
  /// Crea el DTO.
  const TaxCatalogEntryDto({required this.codigo, required this.descripcion});

  /// Deserializa desde JSON. Un campo ausente se lee vacio.
  factory TaxCatalogEntryDto.fromJson(Map<String, dynamic> json) =>
      TaxCatalogEntryDto(
        codigo: json['codigo'] as String? ?? '',
        descripcion: json['descripcion'] as String? ?? '',
      );

  /// Codigo de impuesto ("30", "20B").
  final String codigo;

  /// Descripcion del portal, en mayusculas.
  final String descripcion;
}

/// Un banco recaudador de `GET /api/compromisos/pago-electronico`.
///
/// Escrito a mano: son tres campos y el padre tiene una `List`.
@immutable
class CollectingBankDto {
  /// Crea el DTO.
  const CollectingBankDto({this.nombre, this.logo, this.url});

  /// Deserializa desde JSON. Un campo ausente o de otro tipo se lee `null`.
  factory CollectingBankDto.fromJson(Map<String, dynamic> json) =>
      CollectingBankDto(
        nombre: _string(json['nombre']),
        logo: _string(json['logo']),
        url: _string(json['url']),
      );

  /// Nombre del banco («Bancamiga»).
  final String? nombre;

  /// URL del logo en el portal del SENIAT. La app no lo usa: el diseño
  /// pinta un icono.
  final String? logo;

  /// Pagina del banco (`https://www.bancamiga.com/`): su inicio, no la
  /// banca en linea con la planilla.
  final String? url;
}

/// Respuesta de `GET /api/compromisos/pago-electronico?idCompromiso=`: la
/// planilla de un compromiso y los bancos donde se paga por internet.
///
/// Es la opcion «Electrónica» de Compromisos de pagos del portal (T6). No
/// exige `PAY_ONLINE`: no paga nada, solo informa. Escrito a mano por la
/// `List` (seccion 7 de CLAUDE.md).
@immutable
class ElectronicPaymentDto {
  /// Crea el DTO.
  const ElectronicPaymentDto({
    required this.bancos,
    this.idCompromiso,
    this.forma,
    this.planilla,
    this.monto,
    this.fechaVencimiento,
  });

  /// Deserializa desde JSON. Un banco que no es un objeto se descarta.
  factory ElectronicPaymentDto.fromJson(Map<String, dynamic> json) {
    final banks = json['bancos'];
    return ElectronicPaymentDto(
      idCompromiso: (json['idCompromiso'] as num?)?.toInt(),
      forma: _string(json['forma']),
      planilla: _string(json['planilla']),
      monto: json['monto'] as num?,
      fechaVencimiento: _string(json['fechaVencimiento']),
      bancos: [
        if (banks is List)
          for (final bank in banks)
            if (bank is Map<String, dynamic>) CollectingBankDto.fromJson(bank),
      ],
    );
  }

  /// Id del compromiso.
  final int? idCompromiso;

  /// Forma de la planilla («99030»).
  final String? forma;

  /// Numero de planilla («2600001165»): el dato que pide el banco.
  final String? planilla;

  /// Importe en bolivares vigentes.
  final num? monto;

  /// Vencimiento, ISO `yyyy-MM-dd`.
  final String? fechaVencimiento;

  /// Bancos recaudadores, en el orden del portal.
  final List<CollectingBankDto> bancos;
}

String? _string(Object? value) => value is String ? value : null;
