/// Estado de la retencion de IVA de un documento recibido, tal como lo da
/// `GET /api/v1/me/retenciones/documentos` del core-facturador.
enum WithholdingStatus {
  /// El agente de retencion todavia no emitio el comprobante.
  pending('PENDIENTE'),

  /// El comprobante de retencion ya se emitio.
  issued('EMITIDO'),

  /// El documento no tiene IVA: no lleva retencion.
  notApplicable('NO_APLICA'),

  /// Una nota cuya factura todavia no tiene comprobante: primero se retiene
  /// la factura (el `POST` responde 422 `FACTURA_SIN_RETENCION`).
  awaitingInvoice('ESPERA_FACTURA');

  const WithholdingStatus(this.code);

  /// Codigo que usa el facturador en `estado`.
  final String code;

  /// El estado de [code], o `null` si el facturador manda uno desconocido.
  static WithholdingStatus? fromCode(String code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}
