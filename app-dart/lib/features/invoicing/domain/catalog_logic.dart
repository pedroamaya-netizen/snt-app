/// Reglas de Mi catalogo: la busqueda de sugerencias (puerto de `catalogo.ts`
/// del prototipo) y los avisos que hace el cliente.
library;

import 'dart:math';

import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';

/// Desde cuantas letras se sugiere al escribir la descripcion de un item.
const catalogMinQueryLength = 2;

/// Cuantas sugerencias se muestran como maximo.
const catalogSuggestionLimit = 6;

/// Una coincidencia del catalogo: un producto o un combo.
sealed class CatalogMatch {
  const CatalogMatch();

  /// Id del producto o del combo.
  String get id;

  /// Nombre, tal como se escribio.
  String get name;
}

/// Un producto sugerido.
final class ProductMatch extends CatalogMatch {
  /// Crea la coincidencia.
  const ProductMatch(this.product);

  /// El producto.
  final CatalogProduct product;

  @override
  String get id => product.id;

  @override
  String get name => product.name;
}

/// Un combo sugerido.
final class ComboMatch extends CatalogMatch {
  /// Crea la coincidencia.
  const ComboMatch(this.combo);

  /// El combo.
  final CatalogCombo combo;

  @override
  String get id => combo.id;

  @override
  String get name => combo.name;
}

class _Entry {
  _Entry(this.match, this.uses, String code) : folded = foldText(match.name) {
    // Inicio de cada palabra: tras un espacio, guion, barra, parentesis,
    // coma o punto, como `construirIndice` del prototipo.
    for (var i = 0; i < folded.length; i++) {
      if (i == 0 || _separators.contains(folded[i - 1])) wordStarts.add(i);
    }
    foldedCode = foldText(code);
  }

  static const _separators = {' ', '-', '/', '(', ',', '.'};

  final CatalogMatch match;
  final int uses;
  final String folded;
  late final String foldedCode;
  final wordStarts = <int>[];
}

/// El indice de busqueda de un catalogo, armado una vez: con miles de
/// productos cada busqueda sigue siendo inmediata (no hay red).
class CatalogIndex {
  /// Indexa los productos y los combos de [catalog].
  CatalogIndex(Catalog catalog)
    : _entries = [
        for (final p in catalog.products)
          _Entry(ProductMatch(p), p.uses, p.code ?? ''),
        for (final c in catalog.combos) _Entry(ComboMatch(c), c.uses, ''),
      ];

  final List<_Entry> _entries;

  /// Hasta [limit] coincidencias con [text], sin tildes ni mayusculas.
  ///
  /// Orden: empieza con el texto, luego alguna palabra empieza con el texto,
  /// luego lo contiene (o lo contiene su codigo). A igualdad, mas usos
  /// primero y despues por nombre. Con menos de [catalogMinQueryLength]
  /// letras no sugiere nada.
  List<CatalogMatch> search(
    String text, {
    int limit = catalogSuggestionLimit,
  }) {
    final query = foldText(text.trim());
    if (query.length < catalogMinQueryLength) return const [];
    final scored = <(_Entry, int)>[];
    for (final e in _entries) {
      final pos = e.folded.indexOf(query);
      var score = 0;
      if (pos == 0) {
        score = 3;
      } else if (pos > 0 &&
          e.wordStarts.any((i) => e.folded.startsWith(query, i))) {
        score = 2;
      } else if (pos > 0 || e.foldedCode.contains(query)) {
        score = 1;
      }
      if (score > 0) scored.add((e, score));
    }
    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      final byUses = b.$1.uses.compareTo(a.$1.uses);
      if (byUses != 0) return byUses;
      return a.$1.folded.compareTo(b.$1.folded);
    });
    return [for (final (e, _) in scored.take(limit)) e.match];
  }
}

/// [name] partido para resaltar en negrita lo que coincide con [text]:
/// `(texto, resaltado)`. Sin coincidencia, el nombre entero sin resaltar.
List<(String, bool)> highlightParts(String name, String text) {
  final query = foldText(text.trim());
  final folded = foldText(name);
  final pos = query.isEmpty || folded.length != name.length
      ? -1
      : folded.indexOf(query);
  if (pos < 0) return [(name, false)];
  return [
    if (pos > 0) (name.substring(0, pos), false),
    (name.substring(pos, pos + query.length), true),
    if (pos + query.length < name.length)
      (name.substring(pos + query.length), false),
  ];
}

/// El otro producto de [catalog] que se llama igual que [name] (sin tildes
/// ni mayusculas) en la misma seccion, o `null`. El core lo permite: el
/// aviso «Guardar igual» lo hace el cliente.
CatalogProduct? duplicateProduct(
  Catalog catalog,
  String name,
  String? sectionId, {
  String? exceptId,
}) {
  final key = foldText(name.trim());
  for (final p in catalog.products) {
    if (p.id != exceptId &&
        p.sectionId == sectionId &&
        foldText(p.name.trim()) == key) {
      return p;
    }
  }
  return null;
}

/// Si ya hay en [catalog] un producto llamado [name], en cualquier seccion:
/// entonces un item escrito a mano no ofrece «Guardar en mi catálogo».
bool catalogHasName(Catalog catalog, String name) {
  final key = foldText(name.trim());
  if (key.isEmpty) return false;
  return catalog.products.any((p) => foldText(p.name.trim()) == key);
}

/// La seccion de [catalog] que se llama [name] sin tildes ni mayusculas, o
/// `null`.
CatalogSection? sectionNamed(Catalog catalog, String name) {
  final key = foldText(name.trim());
  for (final s in catalog.sections) {
    if (foldText(s.name) == key) return s;
  }
  return null;
}

/// La cantidad entera con que entra en la factura un componente de combo.
///
/// Los items de la app llevan cantidades enteras; un combo armado en la web
/// puede traer decimales (`0.5`). Se redondea y nunca baja de 1: la persona
/// la ve y la corrige en el item.
int lineQuantityOf(double quantity) => max(1, quantity.round());

/// «Sección, 16 %» o «Sin sección, Exento»: lo que se lee bajo el nombre de
/// un producto. Si guarda su precio, va al final: «Víveres, 16 %, US$ 4,50».
String productDetail(Catalog catalog, CatalogProduct product) {
  final price = catalogPriceLabel(product);
  return '${catalog.sectionName(product.sectionId) ?? 'Sin sección'}, '
      '${product.vat.label}'
      '${price == null ? '' : ', $price'}';
}

/// El precio de [product] con su moneda («Bs. 1.500,00», «US$ 4,50»), o
/// `null` si no lo guarda.
String? catalogPriceLabel(CatalogProduct product) {
  final cents = product.priceCents;
  if (cents == null || cents <= 0) return null;
  return '${product.currency.symbol} ${formatCentsDigits(cents)}';
}

/// El precio de [product] en centimos de bolivares, listo para la factura.
///
/// Un precio en dolares o euros se convierte a la tasa BCV de la moneda
/// ([rateOf] la da por codigo ISO); devuelve `null` si el producto no tiene
/// precio o, siendo en divisas, hoy no hay tasa (entonces el precio se
/// escribe a mano).
int? catalogPriceInBolivares(
  CatalogProduct product,
  ExchangeRate? Function(String currency) rateOf,
) {
  final cents = product.priceCents;
  if (cents == null || cents <= 0) return null;
  if (product.currency == CatalogCurrency.bolivares) return cents;
  final rate = rateOf(product.currency.code)?.rate;
  if (rate == null || rate <= 0) return null;
  return (cents * rate).round();
}

/// «Combo, 3 productos».
String comboDetail(CatalogCombo combo) {
  final n = combo.components.length;
  return 'Combo, $n ${n == 1 ? 'producto' : 'productos'}';
}
