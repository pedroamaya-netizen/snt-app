/// Entidades de la contingencia: facturas emitidas en papel y registradas
/// despues con una foto (chunk B11).
///
/// Los montos van en centimos (`int`), como en el resto del modulo. Todo es
/// de solo lectura y se escribe a mano: domain es Dart puro.
///
/// **La foto nunca viaja**: del archivo solo existe su [PhotoReference]
/// (`nombre`, `tamano` y `sha256`). El servidor no la recibe ni la guarda.
library;

import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Alicuota del IVA de un item: la del papel de la contingencia y la de la
/// factura, la proforma y las notas.
///
/// El orden de [values] es el del selector del prototipo (`ORDEN_ALICUOTAS`):
/// general, reducida, adicional y exento.
enum VatRate {
  /// General, 16 %.
  general('G', 16, '16 %'),

  /// Reducida, 8 %.
  reduced('R', 8, '8 %'),

  /// Adicional, 31 %: la general (16 %) mas la alicuota adicional de 15 %
  /// (Ley del IVA, art. 61), como la llama el formulario oficial del IVA. El
  /// core la calcula como una sola tasa sobre su propia base, igual que aqui.
  additional('A', 31, '16 % + 15 %'),

  /// Exento.
  exempt('E', 0, 'Exento');

  const VatRate(this.code, this.percent, this.label);

  /// Las que se ofrecen en una factura, una proforma o una nota.
  static const List<VatRate> documentRates = [
    general,
    reduced,
    additional,
    exempt,
  ];

  /// El orden del segmentado del IVA en la factura y la proforma (30/11):
  /// de la mas alta a exento, 16 % + 15 %, 16 %, 8 % y Exento.
  static const List<VatRate> pickerRates = [
    additional,
    general,
    reduced,
    exempt,
  ];

  /// Las que se ofrecen al registrar una contingencia: sin la adicional,
  /// porque el registro de contingencias es del mock local y no la conoce
  /// (el core-facturador no tiene contingencias).
  static const List<VatRate> contingencyRates = [general, reduced, exempt];

  /// Codigo que usa el facturador.
  final String code;

  /// Porcentaje del IVA.
  final int percent;

  /// Texto corto para mostrar.
  final String label;

  /// Como la nombra el selector del item: «16 % (general)», «16 % + 15 %
  /// (adicional suntuario)».
  String get optionLabel => switch (this) {
    general => '16 % (general)',
    reduced => '8 % (reducida)',
    additional => '16 % + 15 % (adicional suntuario)',
    exempt => 'Exento (E)',
  };

  /// La alicuota de [code], o `null` si no la conocemos.
  static VatRate? fromCode(String code) {
    for (final rate in values) {
      if (rate.code == code) return rate;
    }
    return null;
  }
}

/// Un dato que leyo el OCR y que tan seguro quedo (0 a 1).
class ReadField<T> {
  /// Crea el dato leido.
  const ReadField({required this.value, required this.confidence});

  /// Un dato que no se leyo: vacio y sin confianza.
  const ReadField.empty(T empty) : value = empty, confidence = 0;

  /// Lo que se leyo.
  final T value;

  /// Certeza de la lectura, de 0 a 1.
  final double confidence;
}

/// Un item que leyo el OCR.
class ReadItem {
  /// Crea el item leido.
  const ReadItem({
    required this.description,
    required this.quantity,
    required this.priceCents,
    required this.vat,
    required this.confidence,
  });

  /// Concepto o descripcion.
  final String description;

  /// Cantidad.
  final int quantity;

  /// Precio unitario sin IVA, en centimos.
  final int priceCents;

  /// Alicuota.
  final VatRate vat;

  /// Certeza de la lectura de la linea.
  final double confidence;
}

/// Lo que el OCR leyo de la foto de una factura en papel.
class PaperReading {
  /// Crea la lectura.
  const PaperReading({
    required this.legible,
    required this.number,
    required this.control,
    required this.date,
    required this.receiverTaxId,
    required this.receiverName,
    required this.issuerTaxId,
    required this.issuerName,
    required this.items,
    required this.paperTotal,
    required this.threshold,
  });

  /// Lectura de una foto que no se pudo leer: todo vacio, para escribir los
  /// datos mirandola.
  const PaperReading.illegible({this.threshold = 0.85})
    : legible = false,
      number = const ReadField.empty(''),
      control = const ReadField.empty(''),
      date = const ReadField.empty(''),
      receiverTaxId = const ReadField.empty(''),
      receiverName = const ReadField.empty(''),
      issuerTaxId = const ReadField.empty(''),
      issuerName = const ReadField.empty(''),
      items = const [],
      paperTotal = const ReadField.empty(0);

  /// `false`: no se pudo leer la foto.
  final bool legible;

  /// Numero de la factura del talonario.
  final ReadField<String> number;

  /// Numero de control preimpreso.
  final ReadField<String> control;

  /// Fecha del papel, `AAAA-MM-DD`.
  final ReadField<String> date;

  /// RIF del receptor.
  final ReadField<String> receiverTaxId;

  /// Nombre del receptor.
  final ReadField<String> receiverName;

  /// RIF del emisor impreso en el talonario.
  final ReadField<String> issuerTaxId;

  /// Nombre del emisor impreso en el talonario.
  final ReadField<String> issuerName;

  /// Los items del papel.
  final List<ReadItem> items;

  /// El total que el papel dice al pie, en centimos.
  final ReadField<int> paperTotal;

  /// Por debajo de esta confianza se pide revisar el dato con la foto.
  final double threshold;
}

/// Lo unico que se envia de una foto: nunca sus bytes.
class PhotoReference {
  /// Crea la referencia.
  const PhotoReference({
    required this.name,
    required this.size,
    required this.sha256,
  });

  /// Nombre del archivo.
  final String name;

  /// Tamano en bytes.
  final int size;

  /// SHA-256 de los bytes, en hexadecimal: la identidad de la foto.
  final String sha256;
}

/// Una hoja de talonario dibujada que el mock ofrece como foto de ejemplo.
class ContingencySample {
  /// Crea la muestra.
  const ContingencySample({
    required this.id,
    required this.svg,
    required this.photo,
    required this.reading,
  });

  /// `clara` o `dificil`.
  final String id;

  /// La hoja dibujada, como cadena SVG.
  final String svg;

  /// Su nombre, tamano y huella.
  final PhotoReference photo;

  /// Lo que el OCR «leyo» de ella.
  final PaperReading reading;
}

/// Por que una factura de papel ya esta registrada.
enum DuplicateReason {
  /// La misma foto.
  photo('foto'),

  /// El mismo numero de control.
  control('control'),

  /// El mismo numero de factura.
  number('numero');

  const DuplicateReason(this.code);

  /// Codigo del facturador.
  final String code;

  /// El motivo de [code], o `null` si no lo conocemos.
  static DuplicateReason? fromCode(String? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// La factura de papel que ya esta registrada.
class ContingencyDuplicate {
  /// Crea el aviso.
  const ContingencyDuplicate({
    required this.reason,
    required this.documentId,
    this.number,
  });

  /// Por que se considera repetida.
  final DuplicateReason reason;

  /// Id del documento que ya existe.
  final String documentId;

  /// Su numero, cuando el servidor lo dice.
  final String? number;
}

/// La lectura de una foto y, si ya estaba registrada, el duplicado.
class PaperReadingResult {
  /// Crea el resultado.
  const PaperReadingResult({required this.reading, this.duplicate});

  /// Lo que leyo el OCR.
  final PaperReading reading;

  /// La factura registrada con esa foto, si la hay.
  final ContingencyDuplicate? duplicate;
}

/// Por que se emitio a mano.
enum ContingencyReason {
  /// No habia electricidad.
  noPower('sin-luz', 'No había electricidad'),

  /// No funcionaba el sistema o internet.
  noSystem('sin-sistema', 'El sistema del SENIAT o internet no funcionaba'),

  /// Otro motivo.
  other('otro', 'Otro motivo');

  const ContingencyReason(this.code, this.label);

  /// Codigo del facturador.
  final String code;

  /// Texto para mostrar.
  final String label;
}

/// Un item de la factura que se registra.
class ContingencyItem {
  /// Crea el item.
  const ContingencyItem({
    required this.description,
    required this.quantity,
    required this.priceCents,
    required this.vat,
  });

  /// Concepto o descripcion.
  final String description;

  /// Cantidad, con hasta 6 decimales (18/12).
  final double quantity;

  /// Precio unitario sin IVA, en centimos.
  final int priceCents;

  /// Alicuota.
  final VatRate vat;

  /// El monto de la linea: cantidad por precio.
  int get amountCents => amountCentsOf(quantity, priceCents);
}

/// Una promocion o regalo de la factura o la proforma (18/12), como en la
/// web: una **linea en negativo** que rebaja lo que se paga. El bien
/// regalado va como un item normal, con su IVA; la promocion no rebaja la
/// base imponible ni el IVA, solo el total. Su monto incluye el IVA y no
/// pasa del precio del bien con su IVA. Solo la factura y la proforma las
/// llevan; las notas no.
class DocumentPromotion {
  /// Crea la promocion.
  const DocumentPromotion({
    required this.description,
    required this.amountCents,
    required this.giftLine,
  });

  /// El texto con que sale en la factura: «Promoción / Regalo: Taza».
  final String description;

  /// Lo que rebaja, en centimos y con IVA.
  final int amountCents;

  /// El numero de la linea (desde 1) del bien regalado.
  final int giftLine;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentPromotion &&
          other.description == description &&
          other.amountCents == amountCents &&
          other.giftLine == giftLine;

  @override
  int get hashCode => Object.hash(description, amountCents, giftLine);
}

/// La factura de papel ya revisada, lista para firmar y registrar.
class ContingencyRequest {
  /// Crea la solicitud.
  const ContingencyRequest({
    required this.issuerTaxId,
    required this.number,
    required this.control,
    required this.date,
    required this.receiverTaxId,
    required this.receiverName,
    required this.items,
    required this.photo,
    required this.paperTotalCents,
    required this.corrected,
    required this.reason,
  });

  /// RIF del emisor (la cuenta con la que se factura), sin guiones.
  final String issuerTaxId;

  /// Numero de factura, ya normalizado a 6 digitos.
  final String number;

  /// Numero de control, ya normalizado: `00-000451`.
  final String control;

  /// Fecha del papel, `AAAA-MM-DD`.
  final String date;

  /// RIF del receptor.
  final String receiverTaxId;

  /// Nombre del receptor.
  final String receiverName;

  /// Los items.
  final List<ContingencyItem> items;

  /// Metadatos de la foto: nunca sus bytes.
  final PhotoReference photo;

  /// El total que dice el papel, en centimos.
  final int paperTotalCents;

  /// Cuantos datos leidos termino cambiando la persona.
  final int corrected;

  /// Motivo de la contingencia.
  final ContingencyReason reason;
}

/// Una firma abierta, a la espera de la clave.
class ContingencySignature {
  /// Crea la firma.
  const ContingencySignature({
    required this.id,
    required this.receiverName,
    required this.receiverTaxId,
    required this.number,
    required this.control,
    required this.totalCents,
  });

  /// Id de la firma.
  final String id;

  /// Receptor, como lo resume el facturador.
  final String receiverName;

  /// RIF del receptor.
  final String receiverTaxId;

  /// Numero de la factura.
  final String number;

  /// Numero de control.
  final String control;

  /// Total a pagar, en centimos.
  final int totalCents;
}

/// La factura de contingencia ya registrada.
class ContingencyRegistered {
  /// Crea el resultado.
  const ContingencyRegistered({
    required this.documentId,
    required this.number,
    required this.control,
  });

  /// Id del documento creado.
  final String documentId;

  /// Numero del papel.
  final String number;

  /// Control del papel.
  final String control;
}

/// Lo que un error del facturador trae ademas del mensaje.
///
/// Viaja en `Failure.cause` de los fallos de este modulo; se lee con
/// `contingencyErrorDetail`.
class ContingencyErrorDetail {
  /// Crea el detalle.
  const ContingencyErrorDetail({
    this.attemptsLeft,
    this.lockedUntil,
    this.duplicate,
  });

  /// `PIN_INVALIDO`: los intentos que quedan antes del bloqueo.
  final int? attemptsLeft;

  /// `PIN_BLOQUEADO`: hasta cuando no se puede firmar.
  final DateTime? lockedUntil;

  /// `CONTINGENCIA_DUPLICADA`: la factura que ya existe.
  final ContingencyDuplicate? duplicate;
}
