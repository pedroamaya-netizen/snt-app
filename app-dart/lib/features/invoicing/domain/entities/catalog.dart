/// Mi catalogo: lo que el contribuyente vende o los servicios que presta, por
/// secciones y con su alicuota, para facturar mas rapido.
///
/// **No es un inventario:** no lleva existencias. Cada producto puede
/// guardar su precio sin IVA y la moneda en que se fija (bolivares, dolares o
/// euros) para facturar mas rapido; si no lo tiene, el precio se escribe en
/// cada factura. Es del RIF del token: ninguna ruta lo lleva.
///
/// Se escriben a mano porque tienen listas (freezed 3.2.5 no compila con
/// ellas). Todo es de solo lectura.
library;

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// La moneda en que se fija el precio de un producto del catalogo.
///
/// La factura siempre se calcula en bolivares: un precio en dolares o euros
/// se convierte a la tasa BCV del dia al agregarlo a la factura.
enum CatalogCurrency {
  /// Bolivares.
  bolivares('VES', 'Bs.', 'Bolívares'),

  /// Dolares estadounidenses.
  dollars('USD', r'US$', 'Dólares'),

  /// Euros.
  euros('EUR', '€', 'Euros');

  const CatalogCurrency(this.code, this.symbol, this.label);

  /// Codigo ISO, el que viaja al core (`moneda`).
  final String code;

  /// Simbolo para mostrar el monto.
  final String symbol;

  /// Nombre en español.
  final String label;

  /// La moneda con ese codigo, o `null` si no es una de las tres.
  static CatalogCurrency? fromCode(String? code) {
    for (final c in values) {
      if (c.code == code) return c;
    }
    return null;
  }
}

/// Una seccion del catalogo («Víveres», «Servicios de diseño»).
class CatalogSection {
  /// Crea la seccion.
  const CatalogSection({
    required this.id,
    required this.name,
    required this.order,
  });

  /// Id que le dio el core.
  final String id;

  /// Nombre, de 1 a 60 caracteres. Dos secciones no se llaman igual sin
  /// tildes ni mayusculas.
  final String name;

  /// Orden de creacion: 1, 2, 3...
  final int order;
}

/// Un producto o servicio del catalogo.
class CatalogProduct {
  /// Crea el producto.
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.vat,
    required this.uses,
    this.sectionId,
    this.code,
    this.lastUsedAt,
    this.priceCents,
    this.currency = CatalogCurrency.bolivares,
  });

  /// Id que le dio el core.
  final String id;

  /// Nombre tal como sale en la factura (2 a 120 caracteres).
  final String name;

  /// Alicuota con que se factura.
  final VatRate vat;

  /// Seccion; `null` es «Sin sección».
  final String? sectionId;

  /// Codigo propio del comercio (hasta 40), o `null`.
  final String? code;

  /// Cuantas facturas lo usaron: ordena las sugerencias.
  final int uses;

  /// Cuando se uso por ultima vez, o `null`.
  final DateTime? lastUsedAt;

  /// Precio unitario sin IVA, en centimos de [currency]; `null` si el
  /// producto no lo guarda y se escribe en cada factura.
  final int? priceCents;

  /// Moneda de [priceCents].
  final CatalogCurrency currency;
}

/// Un producto de un combo y cuanto lleva.
class CatalogComboComponent {
  /// Crea el componente.
  const CatalogComboComponent({
    required this.productId,
    required this.quantity,
  });

  /// El producto.
  final String productId;

  /// Cuanto lleva el combo: mayor que 0, hasta 6 decimales en el core.
  final double quantity;
}

/// Un combo: varios productos que se facturan juntos. En la factura entra
/// como una linea por producto, cada una con su alicuota.
class CatalogCombo {
  /// Crea el combo.
  const CatalogCombo({
    required this.id,
    required this.name,
    required this.components,
    required this.uses,
    this.sectionId,
  });

  /// Id que le dio el core.
  final String id;

  /// Nombre (2 a 120 caracteres).
  final String name;

  /// Seccion; `null` es «Sin sección».
  final String? sectionId;

  /// Sus productos, de 2 a 50 y sin repetir.
  final List<CatalogComboComponent> components;

  /// Cuantas facturas lo usaron.
  final int uses;
}

/// El catalogo completo de la cuenta: el core lo da de una vez y la app
/// busca en local.
class Catalog {
  /// Crea el catalogo.
  const Catalog({
    required this.sections,
    required this.products,
    required this.combos,
  });

  /// Un catalogo sin nada.
  static const empty = Catalog(sections: [], products: [], combos: []);

  /// Secciones, por su orden.
  final List<CatalogSection> sections;

  /// Productos, en el orden en que se crearon.
  final List<CatalogProduct> products;

  /// Combos, en el orden en que se crearon.
  final List<CatalogCombo> combos;

  /// Si no tiene ni productos ni combos.
  bool get isEmpty => products.isEmpty && combos.isEmpty;

  /// El nombre de la seccion [id], o `null` si no hay (o es «Sin sección»).
  String? sectionName(String? id) {
    if (id == null) return null;
    for (final s in sections) {
      if (s.id == id) return s.name;
    }
    return null;
  }

  /// El producto [id], o `null` si ya no esta.
  CatalogProduct? product(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// El combo [id], o `null` si ya no esta.
  CatalogCombo? combo(String id) {
    for (final c in combos) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Los productos de [combo] que siguen en el catalogo, con su cantidad.
  List<(CatalogProduct, double)> componentsOf(CatalogCombo combo) => [
    for (final c in combo.components)
      if (product(c.productId) case final p?) (p, c.quantity),
  ];

  /// Los combos que incluyen el producto [productId].
  List<CatalogCombo> combosWith(String productId) => [
    for (final c in combos)
      if (c.components.any((k) => k.productId == productId)) c,
  ];
}

/// Lo que se manda al crear o editar un producto.
class CatalogProductDraft {
  /// Crea los datos.
  const CatalogProductDraft({
    required this.name,
    required this.vat,
    this.sectionId,
    this.code,
    this.priceCents,
    this.currency = CatalogCurrency.bolivares,
  });

  /// Nombre en la factura.
  final String name;

  /// Alicuota.
  final VatRate vat;

  /// Seccion; `null` es «Sin sección».
  final String? sectionId;

  /// Codigo, o `null`.
  final String? code;

  /// Precio sin IVA en centimos de [currency], o `null` si no se guarda.
  final int? priceCents;

  /// Moneda del precio.
  final CatalogCurrency currency;
}

/// Lo que se manda al crear o editar un combo.
class CatalogComboDraft {
  /// Crea los datos.
  const CatalogComboDraft({
    required this.name,
    required this.components,
    this.sectionId,
  });

  /// Nombre.
  final String name;

  /// Seccion; `null` es «Sin sección».
  final String? sectionId;

  /// Sus productos, de 2 a 50.
  final List<CatalogComboComponent> components;
}

/// Lo que salio del catalogo en una factura recien emitida: suma un uso a
/// cada uno en el core y ordena las sugerencias.
class CatalogUsage {
  /// Crea los usos.
  const CatalogUsage({required this.productIds, required this.comboIds});

  /// Productos usados, sin repetir.
  final Set<String> productIds;

  /// Combos usados, sin repetir.
  final Set<String> comboIds;

  /// Si no salio nada del catalogo.
  bool get isEmpty => productIds.isEmpty && comboIds.isEmpty;
}

/// El detalle de `SECCION_DUPLICADA` (409): la seccion que ya existe con ese
/// nombre, para usarla en vez de crear otra. Viaja en `Failure.cause`.
class CatalogSectionConflict {
  /// Crea el detalle.
  const CatalogSectionConflict(this.sectionId);

  /// Id de la seccion existente.
  final String sectionId;
}
