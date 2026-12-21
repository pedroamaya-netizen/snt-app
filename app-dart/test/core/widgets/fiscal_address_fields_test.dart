import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';

import '../../support/fake_address_catalogs.dart';

const _initial = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1001', label: '1001'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'LOS JARDINES',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: '9 CORTA',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'NRO 278',
  premisesType: CatalogOption.premisesNotApplicable,
);

/// Un domicilio del padron escrito antes de que existiera el filtro.
const _dirty = FiscalAddress(
  sectorName: 'los 🌴 jardines?',
  roadName: '9 CORTA',
  buildingName: 'NRO 278',
);

Future<List<FiscalAddress>> _pump(
  WidgetTester tester, {
  bool enabled = true,
}) async {
  final changes = <FiscalAddress>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Form(
            child: FiscalAddressFields(
              initial: _initial,
              catalogs: FakeAddressCatalogs(),
              enabled: enabled,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return changes;
}

void main() {
  testWidgets('avisa el domicilio inicial con los rotulos del catalogo', (
    tester,
  ) async {
    final changes = await _pump(tester);

    expect(changes, isNotEmpty);
    // La parroquia 10 del catalogo se llama distinto que en el padron.
    expect(changes.last.parish?.label, 'PARROQUIA 01');
    expect(changes.last.sameAs(_initial), isTrue);
  });

  testWidgets('escribir un campo avisa el domicilio nuevo', (tester) async {
    final changes = await _pump(tester);

    final road = find.descendant(
      of: find.byKey(const Key('address_field_roadName')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(road);
    await tester.enterText(road, '10 CORTA');
    await tester.pump();

    expect(changes.last.roadName, '10 CORTA');
  });

  testWidgets('no deja escribir emojis ni simbolos', (tester) async {
    final changes = await _pump(tester);

    final road = find.descendant(
      of: find.byKey(const Key('address_field_roadName')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(road);
    await tester.enterText(road, r'av. ñaña 😀🇻🇪 #4-b/2 *@$%¿?™º');
    await tester.pump();

    expect(changes.last.roadName, 'AV. ÑAÑA #4-B/2');
  });

  testWidgets('lo precargado pasa por la misma regla', (tester) async {
    final changes = <FiscalAddress>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Form(
              child: FiscalAddressFields(
                initial: _dirty,
                catalogs: FakeAddressCatalogs(),
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(changes.last.sectorName, 'LOS JARDINES');
  });

  test('sanitizeAddressText conserva acentos, ñ y la puntuacion permitida', () {
    expect(
      sanitizeAddressText('Edif. Árbol, piso 3 – Nº 4/B #2'),
      'EDIF. ÁRBOL, PISO 3 N 4/B #2',
    );
    expect(sanitizeAddressText('  🏠  '), '');
  });

  testWidgets('deshabilitado no deja elegir ni escribir', (tester) async {
    await _pump(tester, enabled: false);

    final selects = tester.widgetList<CatalogSelectField>(
      find.byType(CatalogSelectField),
    );
    expect(selects.every((select) => select.onChanged == null), isTrue);
    final fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    expect(fields.every((field) => !field.enabled), isTrue);
  });
}
