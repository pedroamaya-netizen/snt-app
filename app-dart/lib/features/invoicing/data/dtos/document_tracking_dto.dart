import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';

/// Un evento de `GET /api/invoicing/documents/{id}/tracking`, con los nombres
/// del JSON del core.
class DocumentTrackingEventDto {
  /// Crea el DTO.
  const DocumentTrackingEventDto({
    required this.tipo,
    required this.estado,
    this.fecha,
    this.destino,
    this.intentos,
    this.comprobanteId,
    this.numeroComprobante,
  });

  /// Lee el JSON; `tipo` y `estado` son obligatorios y lo demas puede venir
  /// `null`.
  factory DocumentTrackingEventDto.fromJson(Map<String, dynamic> json) =>
      DocumentTrackingEventDto(
        tipo: json['tipo'] as String,
        estado: json['estado'] as String,
        fecha: json['fecha'] as String?,
        destino: json['destino'] as String?,
        intentos: (json['intentos'] as num?)?.toInt(),
        comprobanteId: json['comprobanteId']?.toString(),
        numeroComprobante: json['numeroComprobante']?.toString(),
      );

  /// `EMITIDO`, `AVISO_RECEPTOR` o `RETENCION_IVA`.
  final String tipo;

  /// Estado del paso.
  final String estado;

  /// Fecha ISO-8601 con zona, o `null` si no ocurrio.
  final String? fecha;

  /// Correo enmascarado del aviso.
  final String? destino;

  /// Intentos de envio del aviso.
  final int? intentos;

  /// Id del comprobante de retencion.
  final String? comprobanteId;

  /// Numero del comprobante de retencion.
  final String? numeroComprobante;

  /// Pasa al modelo de negocio; `null` si el tipo no lo conoce esta version.
  DocumentTrackingEvent? toEntity() {
    final type = DocumentTrackingType.fromCode(tipo);
    if (type == null) return null;
    return DocumentTrackingEvent(
      type: type,
      state: DocumentTrackingState.fromCode(estado),
      at: fecha == null ? null : DateTime.parse(fecha!),
      destination: destino,
      attempts: intentos,
      voucherId: comprobanteId,
      voucherNumber: numeroComprobante,
    );
  }
}

/// La respuesta de `GET /api/invoicing/documents/{id}/tracking`:
/// `{documentoId, eventos: [...]}`.
class DocumentTrackingDto {
  /// Crea el DTO.
  const DocumentTrackingDto({required this.documentoId, required this.eventos});

  /// Lee el JSON. Sin `eventos` (o vacio, la proforma) no hay pasos.
  factory DocumentTrackingDto.fromJson(Map<String, dynamic> json) {
    final eventos = json['eventos'];
    return DocumentTrackingDto(
      documentoId: json['documentoId'].toString(),
      eventos: [
        if (eventos is List<dynamic>)
          for (final e in eventos)
            if (e is Map<String, dynamic>) DocumentTrackingEventDto.fromJson(e),
      ],
    );
  }

  /// Id del documento.
  final String documentoId;

  /// Los eventos, en el orden del flujo.
  final List<DocumentTrackingEventDto> eventos;

  /// Pasa al modelo de negocio; descarta los tipos que no se conocen.
  DocumentTracking toEntity() => DocumentTracking(
    documentId: documentoId,
    events: [
      for (final e in eventos) ?e.toEntity(),
    ],
  );
}
