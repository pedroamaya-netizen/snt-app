import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Leyenda que el core pone primera en los documentos de un emisor formal.
const formalIssuerLegend =
    'CONTRIBUYENTE FORMAL · SIN DERECHO A CRÉDITO FISCAL';

/// El IGTF no depende del tipo de emisor (ordinario, especial o formal):
/// cualquier pago en divisas lo lleva. Es el texto del cobro.
const foreignCurrencyIgtfNotice =
    'Todo pago en divisas, total o parcial, lleva el IGTF del 3 %.';

bool _isFormalLegend(String text) =>
    text.trim().toUpperCase().startsWith('CONTRIBUYENTE FORMAL');

/// Las leyendas del pie de [d], con la del emisor formal aparte para
/// destacarla.
///
/// El core antepone la del formal y corre las demas un lugar, y el PDF ubica
/// las demas por posicion: por eso se separa. Sin leyendas del core (la
/// proforma, o la vista previa antes de firmar) se arma con
/// `emisor.condicionIva`; sin ese dato no se pone. Nunca sale dos veces.
({String? formal, List<String> legends}) documentLegends(FiscalDocument d) {
  final fromCore = d.type == FiscalDocumentType.proforma
      ? const <String>[]
      : [
          for (final l in d.legends)
            if (l.trim().isNotEmpty) l,
        ];
  final formal = fromCore.where(_isFormalLegend).firstOrNull;
  if (formal != null) {
    return (
      formal: formal,
      legends: [
        for (final l in fromCore)
          if (!_isFormalLegend(l)) l,
      ],
    );
  }
  return (
    formal: d.issuer.vatCondition == IssuerVatCondition.formal
        ? formalIssuerLegend
        : null,
    legends: fromCore,
  );
}

/// [issuer] con la condicion ante el IVA [condition] que el padron da hoy
/// (`condicionIva` del modulo), para la vista previa antes de firmar: el
/// core consulta el padron al emitir y es lo que va a poner en el
/// documento. Con `null` la vista previa no lleva la leyenda del formal.
///
/// Solo para borradores: un documento ya emitido conserva la condicion con
/// que se emitio.
FiscalParty issuerWithCondition(
  FiscalParty issuer,
  IssuerVatCondition? condition,
) => FiscalParty(
  taxId: issuer.taxId,
  name: issuer.name,
  address: issuer.address,
  email: issuer.email,
  phone: issuer.phone,
  special: issuer.special,
  vatCondition: condition,
);
