/// Lo que firma el telefono para autorizar una nota de credito o de debito.
///
/// Una nota no tiene proforma ni XML antes de firmarse, asi que el telefono
/// firma este texto (SHA256withECDSA sobre sus bytes UTF-8) y el core lo arma
/// igual desde la solicitud para verificarlo (`IntencionNota` del
/// core-facturador). Lleva la `Idempotency-Key`: una firma capturada no sirve
/// para otra nota.
///
/// ```text
/// NOTA_CREDITO
/// factura=<id de la factura>
/// tipoAjuste=<tipo>   (solo si la solicitud lo lleva)
/// motivo=<motivo>
/// item=<largo>:<descripcion>|<cantidad>|<precio>|<alicuota>   (una por item)
/// preciosIncluyenIva=<false|true>
/// llave=<Idempotency-Key>
/// ```
///
/// Los numeros van sin ceros sobrantes (`100.50` es `100.5`) y el largo de la
/// descripcion es el de `String.length` (unidades UTF-16, igual que Java). Sin
/// salto de linea al final. La linea `tipoAjuste` va solo cuando la nota lo
/// manda (las de credito, desde el 10/12): sin el, el texto es el de antes.
library;

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

/// La descripcion de un item de la nota tal como viaja al core: recortada a
/// su limite de 250. El texto que se firma usa la misma.
String noteItemDescription(String description) => limitText(description, 250);

/// [cents] como numero decimal sin ceros sobrantes: `10050` es `100.5`,
/// `1500000` es `15000`, `5` es `0.05`. Es como el core escribe el precio que
/// recibe (`BigDecimal.stripTrailingZeros().toPlainString()`).
String centsAsDecimal(int cents) {
  final whole = cents ~/ 100;
  final fraction = cents % 100;
  if (fraction == 0) return '$whole';
  final digits = fraction.toString().padLeft(2, '0');
  return '$whole.${digits.endsWith('0') ? digits[0] : digits}';
}

/// El texto que firma el telefono para la nota [kind] sobre la factura
/// [invoiceId]. [adjustmentType] es el `tipoAjuste` del cuerpo (`null` en
/// la de debito). [pricesIncludeVat] solo es `true` en la anulacion de una
/// factura cuyos precios incluian el IVA.
String noteSigningIntent({
  required NoteKind kind,
  required String invoiceId,
  required String reason,
  required List<ContingencyItem> items,
  required String idempotencyKey,
  NoteAdjustmentType? adjustmentType,
  bool pricesIncludeVat = false,
}) {
  final lines = <String>[
    kind.documentCode,
    'factura=$invoiceId',
    if (adjustmentType != null) 'tipoAjuste=${adjustmentType.code}',
    'motivo=$reason',
    for (final item in items)
      _itemLine(
        noteItemDescription(item.description),
        item.quantity,
        item.priceCents,
        item.vat.code,
      ),
    'preciosIncluyenIva=$pricesIncludeVat',
    'llave=$idempotencyKey',
  ];
  return lines.join('\n');
}

String _itemLine(String description, double quantity, int cents, String vat) =>
    'item=${description.length}:$description|${itemQuantityJson(quantity)}|'
    '${centsAsDecimal(cents)}|$vat';
