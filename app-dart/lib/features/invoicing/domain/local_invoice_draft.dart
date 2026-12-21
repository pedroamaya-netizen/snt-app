import 'dart:convert';

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// Un item de un borrador local, con lo escrito tal cual (texto): se guarda
/// lo que la persona tecleo, no un monto ya interpretado.
class LocalDraftItem {
  /// Crea el item.
  const LocalDraftItem({
    required this.description,
    required this.quantity,
    required this.price,
    required this.vat,
  });

  /// Lo que escribio en «Descripcion».
  final String description;

  /// La cantidad escrita.
  final String quantity;

  /// El precio escrito, sin IVA.
  final String price;

  /// La alicuota elegida.
  final VatRate vat;

  /// Si tiene algo escrito.
  bool get hasContent =>
      description.trim().isNotEmpty || price.trim().isNotEmpty;

  /// El JSON del item.
  Map<String, Object?> toJson() => {
    'descripcion': description,
    'cantidad': quantity,
    'precio': price,
    'alicuota': vat.code,
  };

  /// El item de [json], o `null` si no es uno.
  static LocalDraftItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final vat = VatRate.fromCode('${json['alicuota']}') ?? VatRate.general;
    return LocalDraftItem(
      description: '${json['descripcion'] ?? ''}',
      quantity: '${json['cantidad'] ?? '1'}',
      price: '${json['precio'] ?? ''}',
      vat: vat,
    );
  }
}

/// Una promocion de un borrador local: a que item (por su posicion), cuanto
/// y con que texto.
class LocalDraftPromotion {
  /// Crea la promocion.
  const LocalDraftPromotion({
    required this.itemIndex,
    required this.amount,
    required this.description,
  });

  /// La posicion del item al que se aplica, o `null` si no se eligio.
  final int? itemIndex;

  /// El monto escrito.
  final String amount;

  /// El texto escrito.
  final String description;

  /// El JSON de la promocion.
  Map<String, Object?> toJson() => {
    'item': itemIndex,
    'monto': amount,
    'descripcion': description,
  };

  /// La promocion de [json], o `null` si no es una.
  static LocalDraftPromotion? fromJson(Object? json) {
    if (json is! Map) return null;
    final index = json['item'];
    return LocalDraftPromotion(
      itemIndex: index is int ? index : null,
      amount: '${json['monto'] ?? ''}',
      description: '${json['descripcion'] ?? ''}',
    );
  }
}

/// El borrador local de una factura o una proforma (18/12, como V2): lo que
/// el asistente tenia escrito, guardado **en este telefono**. No es un
/// documento: no existe en el core, no tiene numero ni valor fiscal, y se
/// borra al emitir, al guardar la proforma o al descartarlo.
///
/// Lleva el cliente (general, o su RIF para volver a buscarlo: los datos
/// del cliente no se guardan), el lugar de emision, los items y las
/// promociones. La forma de pago se elige al cobrar y no se guarda.
class LocalInvoiceDraft {
  /// Crea el borrador.
  const LocalInvoiceDraft({
    required this.savedAt,
    required this.proforma,
    required this.general,
    required this.clientTaxId,
    required this.place,
    required this.items,
    required this.promotions,
  });

  /// Cuando se guardo.
  final DateTime savedAt;

  /// Si es de una proforma (si no, de una factura).
  final bool proforma;

  /// Si la factura era general (sin datos del cliente).
  final bool general;

  /// El RIF o la cedula del cliente escrito, con la letra; vacio si no habia.
  final String clientTaxId;

  /// El lugar de emision.
  final String place;

  /// Los items.
  final List<LocalDraftItem> items;

  /// Las promociones.
  final List<LocalDraftPromotion> promotions;

  /// Si vale la pena guardarlo: algun item con algo escrito.
  bool get hasContent => items.any((i) => i.hasContent);

  /// Cuantos items tienen algo escrito.
  int get itemCount => items.where((i) => i.hasContent).length;

  /// El JSON que se guarda.
  String encode() => jsonEncode({
    'version': 1,
    'guardadoEn': savedAt.toUtc().toIso8601String(),
    'proforma': proforma,
    'general': general,
    'cliente': clientTaxId,
    'lugar': place,
    'items': [for (final i in items) i.toJson()],
    'promociones': [for (final p in promotions) p.toJson()],
  });

  /// El borrador de [raw], o `null` si no es uno valido (un valor dañado se
  /// ignora: nunca rompe la pantalla).
  static LocalInvoiceDraft? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['version'] != 1) return null;
      final savedAt = DateTime.tryParse('${json['guardadoEn']}');
      if (savedAt == null) return null;
      final items = [
        for (final i in (json['items'] as List? ?? const []))
          ?LocalDraftItem.fromJson(i),
      ];
      return LocalInvoiceDraft(
        savedAt: savedAt,
        proforma: json['proforma'] == true,
        general: json['general'] == true,
        clientTaxId: '${json['cliente'] ?? ''}',
        place: '${json['lugar'] ?? ''}',
        items: items,
        promotions: [
          for (final p in (json['promociones'] as List? ?? const []))
            ?LocalDraftPromotion.fromJson(p),
        ],
      );
    } on Object {
      return null;
    }
  }
}
