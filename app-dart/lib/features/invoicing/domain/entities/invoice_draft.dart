import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

/// Forma de pago de un documento: la moneda en que se paga.
enum PaymentForm {
  /// Bolivares.
  bolivares('BOLIVARES'),

  /// Divisas: se suma el IGTF sobre todo el total.
  foreign('DIVISAS'),

  /// Una parte en bolivares y otra en divisas: el IGTF se suma solo sobre la
  /// parte en divisas (`montoDivisas`, en dolares).
  mixed('MIXTO');

  const PaymentForm(this.code);

  /// Codigo que usa el facturador.
  final String code;

  /// Si se cobra IGTF y, por eso, hace falta la tasa BCV del dia.
  bool get needsRate => this != bolivares;
}

/// Condicion de pago de un documento.
enum PaymentCondition {
  /// De contado.
  cash('CONTADO'),

  /// A credito, con dias de plazo.
  credit('CREDITO');

  const PaymentCondition(this.code);

  /// Codigo que usa el facturador.
  final String code;
}

/// Como se paga: la forma, la condicion y, segun cuales, el plazo del
/// credito o lo pagado en divisas del pago mixto.
class PaymentChoice {
  /// Crea la eleccion.
  const PaymentChoice({
    required this.form,
    required this.condition,
    this.creditDays,
    this.foreignPaidCents,
  });

  /// Bolivares, divisas o mixto.
  final PaymentForm form;

  /// Contado o credito.
  final PaymentCondition condition;

  /// Dias de credito; solo cuenta a credito.
  final int? creditDays;

  /// Centimos de dolar pagados en divisas; solo cuenta en el pago mixto.
  final int? foreignPaidCents;
}

/// Recorta [text] a [max] caracteres, el limite del core para ese campo (un
/// texto mas largo se rechaza con 400). No parte un par sustituto.
String limitText(String text, int max) {
  if (text.length <= max) return text;
  var end = max;
  final last = text.codeUnitAt(end - 1);
  if (last >= 0xD800 && last <= 0xDBFF) end--;
  return text.substring(0, end);
}

/// El RIF con que el core identifica al cliente de la factura general.
const generalClientTaxId = '-1';

/// El cliente de la factura general: quien no da sus datos. El core lo
/// fija igual (`Contribuyente.clienteGeneral`); aca sirve para mostrarlo.
const generalClient = FiscalParty(
  taxId: generalClientTaxId,
  name: 'Cliente',
  special: false,
);

/// Si [party] es el cliente de la factura general.
bool isGeneralClient(FiscalParty party) =>
    party.taxId.trim() == generalClientTaxId;

/// Largo maximo del domicilio que acepta el core.
const maxAddressLength = 250;

/// Si [rif] es de una persona juridica: empieza por `J`, `G` o `C`, con o
/// sin guiones ni espacios.
bool isLegalEntityRif(String rif) =>
    RegExp('^[JGC]', caseSensitive: false).hasMatch(rif.trim());

/// El domicilio del cliente que va en el documento (08/12): solo el de una
/// persona juridica y si esta escrito; de una persona natural, `null` (el
/// core lo descarta).
String? receiverAddressOf(FiscalParty receiver) {
  final address = (receiver.address ?? '').trim();
  return isLegalEntityRif(receiver.taxId) && address.isNotEmpty
      ? address
      : null;
}

/// Lo que se manda al core para crear una proforma
/// (`POST /api/invoicing/proformas`).
///
/// La factura nueva sale de ella: se crea la proforma y se convierte. El RIF
/// del emisor no viaja: el core lo toma del token. Se escribe a mano porque
/// tiene una lista (freezed no compila con ellas).
class ProformaRequest {
  /// Crea la solicitud.
  const ProformaRequest({
    required this.issuer,
    required this.receiver,
    required this.place,
    required this.items,
    required this.form,
    required this.condition,
    this.creditDays,
    this.validityDays,
    this.bcvRate,
    this.foreignPaidCents,
    this.reference,
    this.dispatchGuide,
    this.promotions = const [],
  });

  /// Las promociones y regalos (18/12): lineas en negativo que viajan en
  /// `promociones`, cada una con su monto (con IVA) y la linea del bien
  /// regalado. Vacia sin ellas.
  final List<DocumentPromotion> promotions;

  /// Quien emite; solo viajan su nombre, domicilio, correo y telefono.
  final FiscalParty issuer;

  /// A quien se le emite: [generalClient] en la factura general.
  final FiscalParty receiver;

  /// Lugar de emision.
  final String place;

  /// Los items, con el precio sin IVA y, si tienen, su promocion o regalo
  /// (uno por item).
  final List<ContingencyItem> items;

  /// Forma de pago.
  final PaymentForm form;

  /// Condicion de pago.
  final PaymentCondition condition;

  /// Dias de credito, solo a credito.
  final int? creditDays;

  /// Dias de vigencia de la proforma; una factura nueva no la manda.
  final int? validityDays;

  /// La tasa BCV vigente del core (`GET /api/invoicing/exchange-rate`), tal
  /// cual: el core la valida. `null` si hoy no hay; entonces no viaja y solo
  /// se puede emitir en bolivares.
  final double? bcvRate;

  /// Solo con [PaymentForm.mixed]: lo que se paga en divisas, en centimos de
  /// dolar. El core calcula el IGTF sobre esa parte.
  final int? foreignPaidCents;

  /// La moneda de referencia elegida con la tasa que se mostro (11/12):
  /// viaja como `monedaReferencia` y `tasaReferencia`, y el core compara la
  /// tasa. `null`: no viaja ninguna y el core usa USD con su tasa.
  final ExchangeRate? reference;

  /// El despacho (orden o guia, flujo unico) que cita la factura o la
  /// proforma: viaja su id como `despachoReferido` (el nombre nuevo) y como
  /// `guiaReferida` (el que entiende el core anterior; con el mismo id el
  /// nuevo los acepta juntos). El numero y la fecha son para la vista
  /// previa. Tiene que ser propio, vigente y pendiente de facturar.
  final DispatchDocumentRef? dispatchGuide;

  static String _rif(String taxId) => limitText(
    taxId.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase(),
    15,
  );

  static String? _cap(String? text, int max) =>
      text == null ? null : limitText(text, max);

  /// El cuerpo exacto que espera el core. Los textos se recortan a los
  /// limites del core: nombre 150, domicilio 250, correo 100, telefono 30 y
  /// descripcion del item 250.
  ///
  /// Las promociones y regalos (18/12) viajan aparte de los items, en
  /// `promociones`: `descripcion`, `monto` (con IVA) y `lineaRegalo` (la linea
  /// del bien, desde 1). Sin ellas no viaja la lista. El bien regalado va como
  /// un item normal.
  ///
  /// Del cliente viajan RIF, nombre, si es especial y, solo si es persona
  /// juridica, su domicilio fiscal (obligatorio desde el 08/12; sin el, el
  /// core responde `DOMICILIO_RECEPTOR_REQUERIDO`). Correo y telefono no
  /// viajan. La factura general manda `clienteGeneral` en vez del receptor.
  Map<String, dynamic> toJson() => {
    'emisor': {
      'nombre': limitText(issuer.name, 150),
      'domicilio': ?_cap(issuer.address, 250),
      'correo': ?_cap(issuer.email, 100),
      'telefono': ?_cap(issuer.phone, 30),
    },
    if (isGeneralClient(receiver))
      'clienteGeneral': true
    else
      'receptor': {
        'rif': _rif(receiver.taxId),
        'nombre': limitText(receiver.name, 150),
        'domicilio': ?_cap(receiverAddressOf(receiver), maxAddressLength),
        'especial': receiver.special ?? false,
      },
    'lugarEmision': limitText(place, 80),
    'items': [
      for (final item in items)
        {
          'descripcion': limitText(item.description, 250),
          'cantidad': itemQuantityJson(item.quantity),
          'precio': item.priceCents / 100,
          'alicuota': item.vat.code,
        },
    ],
    if (promotions.isNotEmpty)
      'promociones': [
        for (final promotion in promotions)
          {
            'descripcion': limitText(promotion.description.trim(), 250),
            'monto': promotion.amountCents / 100,
            'lineaRegalo': promotion.giftLine,
          },
      ],
    'preciosIncluyenIva': false,
    'formaPago': form.code,
    'condicionPago': condition.code,
    if (condition == PaymentCondition.credit) 'diasCredito': ?creditDays,
    'tasaBcv': ?bcvRate,
    if (form == PaymentForm.mixed && foreignPaidCents != null)
      'montoDivisas': foreignPaidCents! / 100,
    'vigenciaDias': ?validityDays,
    if (reference case final r?) ...{
      'monedaReferencia': r.currency,
      'tasaReferencia': r.rate,
    },
    'guiaReferida': ?dispatchGuide?.id,
    'despachoReferido': ?dispatchGuide?.id,
  };
}
