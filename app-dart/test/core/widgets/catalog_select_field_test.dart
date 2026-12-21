import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';

const _states = [
  CatalogOption(code: '01', label: 'Distrito Capital'),
  CatalogOption(code: '02', label: 'Miranda'),
  CatalogOption(code: '03', label: 'Zulia'),
  CatalogOption(code: '04', label: 'Carabobo'),
  CatalogOption(code: '05', label: 'Lara'),
  CatalogOption(code: '06', label: 'Aragua'),
  CatalogOption(code: '07', label: 'Anzoátegui'),
  CatalogOption(code: '08', label: 'Bolívar'),
  CatalogOption(code: '09', label: 'Táchira'),
];

Widget _host({
  required List<CatalogOption> options,
  required ValueChanged<CatalogOption> onChanged,
}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: CatalogSelectField(
      fieldKey: 'state',
      label: 'Estado',
      placeholder: 'Seleccione',
      options: options,
      value: null,
      onChanged: onChanged,
      onRetry: () {},
    ),
  ),
);

void main() {
  testWidgets('abre una hoja, filtra con "Buscar" y devuelve la eleccion', (
    tester,
  ) async {
    CatalogOption? chosen;
    await tester.pumpWidget(
      _host(options: _states, onChanged: (o) => chosen = o),
    );
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);

    await tester.tap(find.text('Seleccione'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mir');
    await tester.pump();
    expect(find.text('Zulia'), findsNothing);

    await tester.tap(find.text('Miranda'));
    await tester.pumpAndSettle();
    expect(chosen?.code, '02');
    expect(find.text('Buscar'), findsNothing);
  });

  testWidgets('la hoja con buscador no se achica al filtrar', (tester) async {
    // Al achicarse, el buscador y lo que queda bajaban detras del teclado.
    await tester.pumpWidget(_host(options: _states, onChanged: (_) {}));
    await tester.tap(find.text('Seleccione'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final before = tester.getRect(sheet);

    await tester.enterText(find.byType(TextField), 'mir');
    await tester.pumpAndSettle();

    expect(tester.getRect(sheet), before);
    expect(find.text('Miranda'), findsOneWidget);
  });

  testWidgets('dice "Sin resultados" si la busqueda no encuentra nada', (
    tester,
  ) async {
    await tester.pumpWidget(_host(options: _states, onChanged: (_) {}));
    await tester.tap(find.text('Seleccione'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('Sin resultados'), findsOneWidget);
  });

  testWidgets('con 8 opciones o menos no hay buscador', (tester) async {
    await tester.pumpWidget(
      _host(options: _states.take(3).toList(), onChanged: (_) {}),
    );
    await tester.tap(find.text('Seleccione'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar'), findsNothing);
    expect(find.text('Zulia'), findsOneWidget);
  });
}
