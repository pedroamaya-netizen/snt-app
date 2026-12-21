import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// JSON de Mi catalogo del core (`CatalogoResponse` y los cuerpos de
/// `/api/v1/me/catalogo/**`) y su mapeo a las entities. Los nombres son los
/// del servidor.
abstract final class CatalogDto {
  static String? _stringOrNull(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  /// Respuesta de `GET /api/invoicing/catalog`. Un producto con una alicuota
  /// que la app no conoce se descarta, y con el, los combos que lo incluyen
  /// dejan de mostrarlo (`Catalog.componentsOf`).
  static Catalog catalog(Map<String, dynamic> json) {
    final sections = [
      for (final raw in json['secciones']! as List<dynamic>)
        section(raw as Map<String, dynamic>),
    ]..sort((a, b) => a.order.compareTo(b.order));
    return Catalog(
      sections: sections,
      products: [
        for (final raw in json['productos']! as List<dynamic>)
          ?productOrNull(raw as Map<String, dynamic>),
      ],
      combos: [
        for (final raw in json['combos']! as List<dynamic>)
          combo(raw as Map<String, dynamic>),
      ],
    );
  }

  /// Respuesta de `POST /api/invoicing/catalog/import`: `{ creados,
  /// actualizados }`.
  static CatalogImportResult importResult(Map<String, dynamic> json) =>
      CatalogImportResult(
        created: (json['creados'] as num?)?.toInt() ?? 0,
        updated: (json['actualizados'] as num?)?.toInt() ?? 0,
      );

  /// Las filas que el core rechazo (`filas: [{ fila, problema }]`).
  static List<CatalogImportProblem> importProblems(Object? raw) => [
    if (raw is List<dynamic>)
      for (final item in raw)
        if (item is Map<String, dynamic> && item['fila'] is num)
          CatalogImportProblem(
            row: (item['fila']! as num).toInt(),
            message: (item['problema'] as String?) ?? 'Revisa esta fila.',
          ),
  ];

  /// Una `Seccion`.
  static CatalogSection section(Map<String, dynamic> json) => CatalogSection(
    id: json['id']! as String,
    name: json['nombre']! as String,
    order: (json['orden'] as num?)?.toInt() ?? 0,
  );

  /// Un `Producto`, o `null` si su alicuota no es una que la app conoce.
  static CatalogProduct? productOrNull(Map<String, dynamic> json) {
    final vat = VatRate.fromCode(json['alicuota']! as String);
    if (vat == null) return null;
    final lastUse = json['ultimoUso'];
    final price = json['precio'];
    return CatalogProduct(
      id: json['id']! as String,
      name: json['nombre']! as String,
      vat: vat,
      sectionId: _stringOrNull(json['seccionId']),
      code: _stringOrNull(json['codigo']),
      uses: (json['usos'] as num?)?.toInt() ?? 0,
      lastUsedAt: lastUse is String ? DateTime.parse(lastUse) : null,
      // El precio es opcional (los productos de antes no lo tienen) y su
      // moneda, si el core no la manda o no es una conocida, bolivares.
      priceCents: price is num ? (price * 100).round() : null,
      currency:
          CatalogCurrency.fromCode(json['moneda'] as String?) ??
          CatalogCurrency.bolivares,
    );
  }

  /// Un `Producto` que el core acaba de guardar: su alicuota es la que
  /// mandamos, asi que una desconocida es una respuesta malformada.
  static CatalogProduct product(Map<String, dynamic> json) =>
      productOrNull(json) ??
      (throw FormatException('Alícuota desconocida: ${json['alicuota']}'));

  /// Un `Combo`.
  static CatalogCombo combo(Map<String, dynamic> json) => CatalogCombo(
    id: json['id']! as String,
    name: json['nombre']! as String,
    sectionId: _stringOrNull(json['seccionId']),
    components: [
      for (final raw in json['componentes']! as List<dynamic>)
        CatalogComboComponent(
          productId: (raw as Map<String, dynamic>)['productoId']! as String,
          quantity: (raw['cantidad']! as num).toDouble(),
        ),
    ],
    uses: (json['usos'] as num?)?.toInt() ?? 0,
  );

  /// Cuerpo de `POST` y `PUT .../products`: `{nombre, alicuota, seccionId,
  /// codigo, precio, moneda}`. Un codigo vacio no viaja; el precio (numero con
  /// dos decimales) y su moneda viajan juntos, y sin precio ninguno de los dos.
  static Map<String, dynamic> productBody(CatalogProductDraft draft) => {
    'nombre': draft.name.trim(),
    'alicuota': draft.vat.code,
    'seccionId': draft.sectionId,
    if (draft.code?.trim() case final code? when code.isNotEmpty)
      'codigo': code,
    if (draft.priceCents case final cents? when cents > 0) ...{
      'precio': cents / 100,
      'moneda': draft.currency.code,
    },
  };

  /// Cuerpo de `POST` y `PUT .../combos`: `{nombre, seccionId,
  /// componentes: [{productoId, cantidad}]}`.
  static Map<String, dynamic> comboBody(CatalogComboDraft draft) => {
    'nombre': draft.name.trim(),
    'seccionId': draft.sectionId,
    'componentes': [
      for (final c in draft.components)
        {'productoId': c.productId, 'cantidad': _number(c.quantity)},
    ],
  };

  /// Cuerpo de `POST .../usage`: `{productos, combos}`, hasta 500 de cada
  /// uno (el tope del core).
  static Map<String, dynamic> usageBody(CatalogUsage usage) => {
    'productos': usage.productIds.take(500).toList(),
    'combos': usage.comboIds.take(500).toList(),
  };

  /// Una cantidad entera viaja sin decimales (`2`, no `2.0`).
  static num _number(double value) =>
      value == value.truncateToDouble() ? value.toInt() : value;
}
