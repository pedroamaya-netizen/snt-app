import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// El campo de formulario de un `CatalogSelectField`, dentro de su bloque.
///
/// Se busca dentro del bloque (`Key(fieldKey)`): la clave propia del campo es
/// un `ValueKey` compuesto que cambia con las opciones, a proposito.
Finder catalogSelect(String fieldKey) => find.descendant(
  of: find.byKey(Key(fieldKey)),
  matching: find.byType(FormField<String>),
);

/// La zona tocable del selector.
Finder _tapTarget(String fieldKey) => find.descendant(
  of: catalogSelect(fieldKey),
  matching: find.byType(InkWell),
);

/// Abre la hoja del selector [fieldKey] y elige [label].
///
/// Con [settle] en `false` avanza a pasos fijos: si algun selector muestra un
/// spinner, `pumpAndSettle` no terminaria nunca.
Future<void> chooseCatalogOption(
  WidgetTester tester,
  String fieldKey,
  String label, {
  bool settle = true,
}) async {
  Future<void> advance() async {
    if (settle) {
      await tester.pumpAndSettle();
      return;
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  await tester.ensureVisible(_tapTarget(fieldKey).first);
  await tester.tap(_tapTarget(fieldKey).first);
  await advance();
  await tester.tap(find.text(label).last);
  await advance();
}

/// Codigo elegido en el selector [fieldKey], o `null`.
String? selectedCatalogCode(WidgetTester tester, String fieldKey) =>
    tester.widget<FormField<String>>(catalogSelect(fieldKey)).initialValue;

/// `true` si el selector [fieldKey] se puede abrir.
bool catalogSelectEnabled(WidgetTester tester, String fieldKey) =>
    tester.widget<InkWell>(_tapTarget(fieldKey).first).onTap != null;

/// Abre la hoja del selector [fieldKey] sin elegir nada.
Future<void> openCatalogSelect(WidgetTester tester, String fieldKey) async {
  await tester.ensureVisible(_tapTarget(fieldKey).first);
  await tester.tap(_tapTarget(fieldKey).first);
  await tester.pumpAndSettle();
}
