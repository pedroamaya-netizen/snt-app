import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/presentation/screens/other_address_form_screen.dart';

import '../../../support/fake_address_catalogs.dart';

/// Una sucursal ya registrada, con los codigos de [FakeAddressCatalogs].
const _branch = OtherAddress(
  id: 11,
  type: OtherAddressType.commercialBranch,
  label: 'Sucursal comercial',
  address: FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
    city: CatalogOption(code: '001', label: 'CIUDAD 01'),
    postalZone: CatalogOption(code: '1001', label: '1001'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'EL RECREO',
    roadType: CatalogOption(code: '01', label: 'CALLE'),
    roadName: 'LIBERTADOR',
    buildingType: CatalogOption(code: '04', label: 'CASA'),
    buildingName: 'QUINTA ANA',
    premisesType: CatalogOption.premisesNotApplicable,
  ),
);

typedef _Saved = ({OtherAddressType type, FiscalAddress address});

Future<List<_Saved>> _pump(
  WidgetTester tester, {
  OtherAddress? initial,
  bool editing = false,
  String? reply,
  String? blockedMessage,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final saved = <_Saved>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: OtherAddressFormScreen(
        catalogs: FakeAddressCatalogs(),
        editing: editing,
        initial: initial,
        blockedMessage: blockedMessage,
        onSubmit: (type, address) async {
          saved.add((type: type, address: address));
          return reply;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return saved;
}

Future<void> _choose(WidgetTester tester, String key, {bool last = false}) {
  final select = tester
      .widgetList<CatalogSelectField>(find.byType(CatalogSelectField))
      .firstWhere((field) => field.fieldKey == key);
  final options = select.options!;
  select.onChanged!(last ? options.last : options.first);
  return tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

/// Llena la ubicacion entera, desde el formulario vacio.
Future<void> _fillAddress(WidgetTester tester) async {
  for (final name in [
    'state',
    'municipality',
    'parish',
    'city',
    'postalZone',
    'sectorType',
    'roadType',
    'buildingType',
  ]) {
    await _choose(tester, 'address_select_$name');
  }
  await _choose(tester, 'address_select_premisesType', last: true);
  await _enter(tester, 'address_field_sectorName', 'EL RECREO');
  await _enter(tester, 'address_field_roadName', 'LIBERTADOR');
  await _enter(tester, 'address_field_buildingName', 'TORRE B');
  await _enter(tester, 'address_field_premisesName', 'OFICINA 4-B');
}

Future<void> _save(WidgetTester tester) async {
  final button = find.byKey(const Key('other_address_save'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('agregar: titulo, el selector con los seis tipos y Cancelar', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Agregar dirección'), findsOneWidget);
    final select = tester
        .widgetList<CatalogSelectField>(find.byType(CatalogSelectField))
        .firstWhere((field) => field.fieldKey == 'other_address_type');
    expect(select.label, 'Tipo de dirección');
    expect(select.options!.map((o) => o.label), [
      for (final type in OtherAddressType.values) type.label,
    ]);
    expect(find.byKey(const Key('other_address_cancel')), findsOneWidget);
  });

  testWidgets('sin tipo ni ubicacion no guarda', (tester) async {
    final saved = await _pump(tester);

    await _save(tester);

    expect(saved, isEmpty);
    expect(find.text('Selecciona una opción.'), findsWidgets);
  });

  testWidgets('con todo lleno manda el tipo y la ubicacion', (tester) async {
    final saved = await _pump(tester);

    await _choose(tester, 'other_address_type', last: true);
    await _fillAddress(tester);
    await _save(tester);

    expect(saved.single.type, OtherAddressType.physicalNotification);
    expect(saved.single.address.state?.code, '01');
    expect(saved.single.address.roadName, 'LIBERTADOR');
    expect(find.byKey(const Key('other_address_error')), findsNothing);
  });

  testWidgets('un rechazo queda sobre el boton y se va al tocar', (
    tester,
  ) async {
    await _pump(tester, reply: 'Esta dirección ya está registrada.');

    await _choose(tester, 'other_address_type');
    await _fillAddress(tester);
    await _save(tester);

    expect(find.text('Esta dirección ya está registrada.'), findsOneWidget);

    await _enter(tester, 'address_field_roadName', 'BOLIVAR');

    expect(find.text('Esta dirección ya está registrada.'), findsNothing);
  });

  testWidgets('editar arranca con el tipo y la ubicacion de la fila', (
    tester,
  ) async {
    final saved = await _pump(tester, editing: true, initial: _branch);

    expect(find.text('Editar dirección'), findsOneWidget);
    expect(find.text('Sucursal comercial'), findsOneWidget);

    await _choose(tester, 'other_address_type');
    await _save(tester);

    expect(saved.single.type, OtherAddressType.mainEstablishment);
    expect(saved.single.address.sameAs(_branch.address), isTrue);
  });

  testWidgets('editar sin cambios no escribe', (tester) async {
    final saved = await _pump(tester, editing: true, initial: _branch);

    await _save(tester);

    expect(saved, isEmpty);
    expect(
      find.text(OtherAddressFormScreen.unchangedMessage),
      findsOneWidget,
    );
  });

  testWidgets('bloqueada: el motivo y ningun campo', (tester) async {
    final saved = await _pump(tester, blockedMessage: 'Sin permiso.');

    expect(find.text('Sin permiso.'), findsOneWidget);
    expect(find.byType(CatalogSelectField), findsNothing);
    expect(find.byKey(const Key('other_address_save')), findsNothing);
    expect(saved, isEmpty);
  });

  testWidgets('entra en 320px con tipografía al 160%', (tester) async {
    await _pump(
      tester,
      editing: true,
      initial: _branch,
      reply: 'Esta dirección ya está registrada.',
      textScale: 1.6,
      surfaceSize: const Size(320, 900),
    );
    await _choose(tester, 'other_address_type');
    await _save(tester);

    expect(find.byKey(const Key('other_address_error')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
