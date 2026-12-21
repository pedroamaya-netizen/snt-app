import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

/// JSON de la contingencia del facturador (hoy el mock local) y su mapeo a
/// las entities. Los nombres son los del servidor.
abstract final class ContingencyDto {
  static ReadField<String> _text(Object? json) {
    final map = json! as Map<String, dynamic>;
    return ReadField(
      value: (map['valor'] as String?) ?? '',
      confidence: (map['confianza']! as num).toDouble(),
    );
  }

  static int _cents(num amount) => (amount * 100).round();

  /// `lectura` del facturador.
  static PaperReading reading(Map<String, dynamic> json) {
    final threshold = (json['umbralConfianza'] as num?)?.toDouble() ?? 0.85;
    if (json['legible'] != true) {
      return PaperReading.illegible(threshold: threshold);
    }
    final total = json['totalPapel']! as Map<String, dynamic>;
    return PaperReading(
      legible: true,
      number: _text(json['numero']),
      control: _text(json['control']),
      date: _text(json['fecha']),
      receiverTaxId: _text(json['rifReceptor']),
      receiverName: _text(json['nombreReceptor']),
      issuerTaxId: _text(json['rifEmisor']),
      issuerName: _text(json['nombreEmisor']),
      items: [
        for (final raw in json['items']! as List<dynamic>)
          _item(raw as Map<String, dynamic>),
      ],
      paperTotal: ReadField(
        value: _cents(total['valor']! as num),
        confidence: (total['confianza']! as num).toDouble(),
      ),
      threshold: threshold,
    );
  }

  static ReadItem _item(Map<String, dynamic> json) => ReadItem(
    description: json['descripcion']! as String,
    quantity: (json['cantidad']! as num).toInt(),
    priceCents: _cents(json['precio']! as num),
    vat: VatRate.fromCode(json['alicuota']! as String) ?? VatRate.general,
    confidence: (json['confianza']! as num).toDouble(),
  );

  /// Respuesta de `GET /contingencias/muestras/{id}`.
  static ContingencySample sample(Map<String, dynamic> json) {
    final svg = json['svg']! as String;
    return ContingencySample(
      id: json['id']! as String,
      svg: svg,
      photo: PhotoReference(
        name: json['nombre']! as String,
        size: svg.length,
        sha256: json['sha256']! as String,
      ),
      reading: reading(json['lectura']! as Map<String, dynamic>),
    );
  }

  /// Respuesta de `POST /contingencias/lecturas`.
  static PaperReadingResult readingResult(Map<String, dynamic> json) {
    final duplicate = json['duplicado'];
    return PaperReadingResult(
      reading: reading(json['lectura']! as Map<String, dynamic>),
      duplicate: duplicate is Map<String, dynamic>
          ? _duplicate(duplicate)
          : null,
    );
  }

  static ContingencyDuplicate? _duplicate(Map<String, dynamic> json) {
    final reason = DuplicateReason.fromCode(json['motivo'] as String?);
    final id = json['documentoId'];
    if (reason == null || id is! String) return null;
    return ContingencyDuplicate(
      reason: reason,
      documentId: id,
      number: json['numero'] as String?,
    );
  }

  /// El duplicado de un error `CONTINGENCIA_DUPLICADA`.
  static ContingencyDuplicate? duplicateOfError(Map<String, dynamic> body) =>
      _duplicate(body);

  /// `foto` del cuerpo: solo nombre, tamano y huella.
  static Map<String, dynamic> photo(PhotoReference photo) => {
    'nombre': photo.name,
    'tamano': photo.size,
    'sha256': photo.sha256,
  };

  /// Cuerpo de `POST /contingencias/lecturas`.
  static Map<String, dynamic> readingBody(
    String taxId,
    PhotoReference photo,
    String? sampleId,
  ) => {
    'emisorRif': taxId,
    'foto': ContingencyDto.photo(photo),
    'muestra': ?sampleId,
  };

  /// Cuerpo de `POST /firmas` para `REGISTRAR_CONTINGENCIA`.
  static Map<String, dynamic> signatureBody(ContingencyRequest r) => {
    'operacion': 'REGISTRAR_CONTINGENCIA',
    'solicitud': {
      'emisorRif': r.issuerTaxId,
      'numero': r.number,
      'control': r.control,
      'fecha': r.date,
      'receptor': {'rif': r.receiverTaxId, 'nombre': r.receiverName},
      'items': [
        for (final i in r.items)
          {
            'descripcion': i.description,
            'cantidad': itemQuantityJson(i.quantity),
            'precio': i.priceCents / 100,
            'alicuota': i.vat.code,
          },
      ],
      'foto': photo(r.photo),
      'totalPapel': r.paperTotalCents / 100,
      'corregidos': r.corrected,
      'motivo': r.reason.code,
    },
  };

  /// Vista de la firma abierta.
  static ContingencySignature signature(Map<String, dynamic> json) {
    final summary = json['resumen']! as Map<String, dynamic>;
    return ContingencySignature(
      id: json['id']! as String,
      receiverName: summary['receptorNombre']! as String,
      receiverTaxId: summary['receptorRif']! as String,
      number: summary['numero']! as String,
      control: summary['numeroControl']! as String,
      totalCents: _cents(summary['totalPagar']! as num),
    );
  }

  /// Vista de la firma confirmada.
  static ContingencyRegistered registered(Map<String, dynamic> json) {
    final summary = json['resumen']! as Map<String, dynamic>;
    return ContingencyRegistered(
      documentId: json['documentoId']! as String,
      number: summary['numero']! as String,
      control: summary['numeroControl']! as String,
    );
  }
}
