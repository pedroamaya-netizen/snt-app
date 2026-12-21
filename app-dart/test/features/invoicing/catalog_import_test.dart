import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/file_picker_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/invoicing/data/catalog_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/catalog_import_logic.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/catalog_import_screen.dart';

import 'book_test_support.dart';

class _MockDio extends Mock implements Dio {}

class _MockRepository extends Mock implements CatalogRepository {}

class _FakePicker implements FilePickerService {
  _FakePicker(this.file);

  PickedFile? file;
  List<String>? asked;

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    asked = extensions;
    return file;
  }
}

PickedFile _csv(String text, [String name = 'catalogo.csv']) =>
    PickedFile(bytes: Uint8List.fromList(utf8.encode(text)), name: name);

const _catalog = Catalog(
  sections: [CatalogSection(id: 's1', name: 'Víveres', order: 1)],
  products: [
    CatalogProduct(
      id: 'p1',
      name: 'Café molido 500 g',
      vat: VatRate.exempt,
      uses: 0,
      sectionId: 's1',
    ),
  ],
  combos: [],
);

void main() {
  setUpAll(() {
    registerFallbackValue(CatalogImportMode.update);
    registerFallbackValue(<CatalogImportRow>[]);
  });

  group('parseCatalogCsv', () {
    test('lee el encabezado, el separador y quita el BOM', () {
      final rows = parseCatalogCsv(
        '\uFEFFnombre;seccion;iva;codigo\r\n'
        'Zapato;Calzado;16;NK-B1\r\n'
        '\r\n'
        'Harina;Víveres;E;\r\n',
      )!;

      expect(rows, hasLength(2));
      expect(rows.first.row, 2);
      expect(rows.first.name, 'Zapato');
      expect(rows.first.code, 'NK-B1');
      expect(rows.last.row, 4);
      expect(rows.last.vat, 'E');
      expect(rows.last.code, isEmpty);
    });

    test('con comas, comillas y columnas en otro orden', () {
      final rows = parseCatalogCsv(
        'IVA,Nombre,Código,Sección\n'
        '16,"Cable, 2 m",C-1,Ferretería\n'
        '8,"Tornillo ""M4""",,\n',
      )!;

      expect(rows.first.name, 'Cable, 2 m');
      expect(rows.first.section, 'Ferretería');
      expect(rows.last.name, 'Tornillo "M4"');
      expect(rows.last.vat, '8');
    });

    test('sin la columna nombre o vacio responde null', () {
      expect(parseCatalogCsv('producto;iva\nA;16'), isNull);
      expect(parseCatalogCsv('  \n \n'), isNull);
    });

    test('la plantilla se lee a si misma', () {
      final rows = parseCatalogCsv(catalogImportTemplate())!;

      expect(rows, hasLength(2));
      expect(rows.every((r) => catalogImportProblems(r).isEmpty), isTrue);
    });
  });

  group('catalogImportProblems', () {
    CatalogImportRow row({
      String name = 'Zapato',
      String vat = '16',
      String code = '',
    }) => CatalogImportRow(
      row: 2,
      name: name,
      section: '',
      vat: vat,
      code: code,
    );

    test('una fila buena no tiene problemas', () {
      expect(catalogImportProblems(row()), isEmpty);
      expect(catalogImportProblems(row(vat: ' 8 % ')), isEmpty);
      expect(catalogImportProblems(row(vat: 'e')), isEmpty);
    });

    test('nombre, IVA y codigo', () {
      expect(catalogImportProblems(row(name: ' ')), ['Falta el nombre']);
      expect(
        catalogImportProblems(row(name: 'x' * 121)),
        ['El nombre pasa de 120 caracteres'],
      );
      expect(catalogImportProblems(row(vat: '')), ['Falta el IVA']);
      expect(catalogImportProblems(row(vat: '12')), ['IVA desconocido: 12']);
      expect(
        catalogImportProblems(row(code: 'c' * 41)),
        ['El código pasa de 40 caracteres'],
      );
    });

    test('el IVA se traduce a la alicuota del core', () {
      expect(importVatOf('16'), VatRate.general);
      expect(importVatOf('31'), VatRate.additional);
      expect(importVatOf('E'), VatRate.exempt);
      expect(importVatOf('9'), isNull);
    });
  });

  group('catalogImportDuplicates', () {
    CatalogImportRow row(int n, String name, String section) =>
        CatalogImportRow(
          row: n,
          name: name,
          section: section,
          vat: '16',
          code: '',
        );

    test('repetidos del catalogo y del propio archivo', () {
      final duplicates = catalogImportDuplicates(_catalog, [
        row(2, 'CAFÉ molido 500 g', 'víveres'),
        row(3, 'Café molido 500 g', 'Otra'),
        row(4, 'Cable', 'Ferretería'),
        row(5, 'cable', 'ferreteria'),
      ]);

      expect([for (final d in duplicates) d.row], [2, 5]);
    });
  });

  test('catalogImportBody manda alicuota del core y omite el codigo vacio', () {
    final body = catalogImportBody(const [
      CatalogImportRow(
        row: 2,
        name: ' Zapato ',
        section: 'Calzado',
        vat: '31',
        code: ' NK ',
      ),
      CatalogImportRow(row: 3, name: 'Harina', section: '', vat: 'E', code: ''),
    ], CatalogImportMode.add);

    expect(body, {
      'filas': [
        {
          'fila': 2,
          'nombre': 'Zapato',
          'seccion': 'Calzado',
          'alicuota': 'A',
          'codigo': 'NK',
        },
        {'fila': 3, 'nombre': 'Harina', 'seccion': '', 'alicuota': 'E'},
      ],
      'duplicados': 'AGREGAR',
    });
  });

  group('CatalogRepositoryImpl.importProducts', () {
    late _MockDio dio;
    late CatalogRepositoryImpl repository;
    const rows = [
      CatalogImportRow(
        row: 2,
        name: 'Zapato',
        section: '',
        vat: '16',
        code: '',
      ),
    ];

    setUp(() {
      dio = _MockDio();
      repository = CatalogRepositoryImpl(dio);
    });

    test('manda las filas y lee creados y actualizados', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          '/api/invoicing/catalog/import',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {'creados': 3, 'actualizados': 1},
          statusCode: 200,
          requestOptions: RequestOptions(path: '/x'),
        ),
      );

      final result = await repository.importProducts(
        rows,
        CatalogImportMode.update,
      );

      final value = (result as Success<CatalogImportResult>).value;
      expect((value.created, value.updated, value.total), (3, 1, 4));
      final data =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  '/api/invoicing/catalog/import',
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(data['duplicados'], 'ACTUALIZAR');
    });

    test('IMPORTACION_INVALIDA trae las filas rechazadas', () async {
      final options = RequestOptions(path: '/x');
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          statusCode: 422,
          requestOptions: options,
          data: {
            'codigo': 'IMPORTACION_INVALIDA',
            'detail': 'Hay filas con observaciones.',
            'filas': [
              {'fila': 4, 'problema': 'La alícuota debe ser G, R, A o E.'},
            ],
          },
        ),
      );
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await repository.importProducts(
        rows,
        CatalogImportMode.update,
      );

      final failure = (result as Error<CatalogImportResult>).failure;
      final cause = failure.cause! as CatalogImportRejected;
      expect(cause.problems.single.row, 4);
      expect(cause.problems.single.message, contains('alícuota'));
    });

    test('vacio o con mas de 2.000 filas no sale a la red', () async {
      final empty = await repository.importProducts(
        const [],
        CatalogImportMode.update,
      );
      final many = await repository.importProducts([
        for (var i = 0; i < 2001; i++)
          CatalogImportRow(
            row: i + 2,
            name: 'P$i',
            section: '',
            vat: '16',
            code: '',
          ),
      ], CatalogImportMode.update);

      expect(empty, isA<Error<CatalogImportResult>>());
      expect(many, isA<Error<CatalogImportResult>>());
      verifyNever(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );
    });
  });

  group('CatalogImportScreen', () {
    late _MockRepository repository;
    late _FakePicker picker;
    late FakeFileShare share;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      when(() => repository.catalog())
          .thenAnswer((_) async => const Success(_catalog));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogRepositoryProvider.overrideWithValue(repository),
            filePickerServiceProvider.overrideWithValue(picker),
            fileShareServiceProvider.overrideWithValue(share),
            invoicingAccountProvider.overrideWithValue(
              const InvoicingAccount(taxId: 'J000000011', name: 'HORIZONTE'),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CatalogImportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    setUp(() {
      repository = _MockRepository();
      picker = _FakePicker(null);
      share = FakeFileShare();
    });

    testWidgets('descarga la plantilla por la hoja de compartir', (
      tester,
    ) async {
      await pump(tester);

      await tap(tester, 'catalog_import_template');

      expect(share.shared.single.fileName, 'plantilla-catalogo.csv');
      expect(share.shared.single.mimeType, 'text/csv');
    });

    testWidgets('un archivo sin las columnas se explica', (tester) async {
      picker.file = _csv('producto;iva\nA;16');
      await pump(tester);

      await tap(tester, 'catalog_import_pick');

      expect(picker.asked, ['csv']);
      expect(
        find.byKey(const Key('catalog_import_file_error')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('catalog_import_confirm')), findsNothing);
    });

    testWidgets('revisa, omite lo malo e importa lo bueno', (tester) async {
      picker.file = _csv(
        'nombre;seccion;iva;codigo\n'
        'Zapato;Calzado;16;NK-B1\n'
        'Harina;Víveres;E;\n'
        'Raro;;12;\n',
      );
      when(
        () => repository.importProducts(any(), any()),
      ).thenAnswer(
        (_) async => const Success(
          CatalogImportResult(created: 2, updated: 0),
        ),
      );
      await pump(tester);
      await tap(tester, 'catalog_import_pick');

      expect(find.byKey(const Key('catalog_import_summary')), findsOneWidget);
      expect(find.text('IVA desconocido: 12'), findsOneWidget);
      expect(find.byKey(const Key('catalog_import_invalid')), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('catalog_import_confirm')))
            .onPressed,
        isNull,
      );

      await tap(tester, 'catalog_import_toggle_4');
      expect(find.byKey(const Key('catalog_import_invalid')), findsNothing);
      expect(find.text('Importar 2 productos'), findsOneWidget);

      await tap(tester, 'catalog_import_confirm');

      final sent = verify(
        () => repository.importProducts(captureAny(), captureAny()),
      ).captured;
      expect(
        [for (final r in sent[0] as List<CatalogImportRow>) r.row],
        [2, 3],
      );
      expect(sent[1], CatalogImportMode.update);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('ofrece actualizar o agregar los que ya estan', (tester) async {
      picker.file = _csv(
        'nombre;seccion;iva;codigo\nCafé molido 500 g;Víveres;8;\n',
      );
      when(
        () => repository.importProducts(any(), any()),
      ).thenAnswer(
        (_) async => const Success(
          CatalogImportResult(created: 1, updated: 0),
        ),
      );
      await pump(tester);
      await tap(tester, 'catalog_import_pick');

      expect(
        find.byKey(const Key('catalog_import_duplicates')),
        findsOneWidget,
      );

      await tap(tester, 'catalog_import_mode_add');
      await tap(tester, 'catalog_import_confirm');

      expect(
        verify(() => repository.importProducts(any(), captureAny()))
            .captured
            .single,
        CatalogImportMode.add,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('si el core rechaza filas las muestra y no sale', (
      tester,
    ) async {
      picker.file = _csv('nombre;seccion;iva;codigo\nZapato;;16;\n');
      when(() => repository.importProducts(any(), any())).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Hay filas con observaciones.',
            cause: CatalogImportRejected([
              CatalogImportProblem(row: 2, message: 'Nombre repetido.'),
            ]),
          ),
        ),
      );
      await pump(tester);
      await tap(tester, 'catalog_import_pick');
      await tap(tester, 'catalog_import_confirm');

      expect(find.byKey(const Key('catalog_import_error')), findsOneWidget);
      expect(find.text('Fila 2: Nombre repetido.'), findsOneWidget);
      expect(find.byKey(const Key('catalog_import_confirm')), findsOneWidget);
    });
  });
}
