import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/data/books_api.dart';
import 'package:seniat/features/invoicing/data/dtos/forma99030_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/domain/forma99030_layout.dart';
import 'package:seniat/features/invoicing/presentation/widgets/forma99030_card.dart';

class _MockDio extends Mock implements Dio {}

const _form = Forma99030(
  period: '202610',
  boxes: {
    42: 25000000,
    43: 4000000,
    47: 4000000,
    49: 4000000,
    36: 1368752,
    53: 2631248,
    66: 500000,
    55: 500000,
    90: 2131248,
  },
);

Future<void> _pump(WidgetTester tester, Forma99030 form) async {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(child: Forma99030Card(form: form)),
      ),
    ),
  );
}

void main() {
  group('la forma 99030', () {
    test('trae los 48 conceptos en orden, del 1 al 48', () {
      final items = [
        for (final lines in forma99030Lines.values)
          for (final line in lines) line.item,
      ];

      expect(items, [for (var i = 1; i <= 48; i++) i]);
    });

    test('ninguna casilla se repite y el total a pagar es la 90', () {
      final all = [
        for (final lines in forma99030Lines.values)
          for (final line in lines) ...[
            ?line.baseBox,
            ?line.taxBox,
          ],
      ];

      expect(all.toSet(), hasLength(all.length));
      expect(forma99030AllBoxes(), containsAll([42, 43, 53, 60, 90]));
      final last = forma99030Lines[Forma99030Section.settlement]!.last;
      expect(last.taxBox, 90);
      expect(last.highlight, isTrue);
    });

    test('una casilla que el core no manda vale 0', () {
      expect(_form.amountOf(42), 25000000);
      expect(_form.amountOf(60), 0);
      expect(_form.totalToPay, 2131248);
    });
  });

  group('Forma99030Dto', () {
    test('pasa los bolivares a centimos y ignora lo que no es casilla', () {
      final form = Forma99030Dto.forma99030({
        'periodo': '202610',
        'casillas': {'42': 250000, '43': 40000.5, '90': 0, 'x': 1},
      }, '202610');

      expect(form!.period, '202610');
      expect(form.amountOf(42), 25000000);
      expect(form.amountOf(43), 4000050);
      expect(form.boxes.keys, isNot(contains(0)));
      expect(form.boxes, hasLength(3));
    });

    test('sin casillas no hay planilla', () {
      expect(Forma99030Dto.forma99030({'periodo': '202610'}, '202610'), isNull);
      expect(Forma99030Dto.forma99030(null, '202610'), isNull);
    });
  });

  group('BooksApi.forma99030', () {
    late _MockDio dio;
    late BooksApi api;

    setUp(() {
      dio = _MockDio();
      api = BooksApi(dio);
    });

    test('pide la planilla del mes y la devuelve', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          BooksApi.forma99030Path,
          queryParameters: {'periodo': '202610'},
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {
            'periodo': '202610',
            'casillas': {'90': 21312.48},
          },
          statusCode: 200,
          requestOptions: RequestOptions(path: BooksApi.forma99030Path),
        ),
      );

      final result = await api.forma99030('V000000010', '202610');

      expect((result as Success<Forma99030?>).value!.totalToPay, 2131248);
    });

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: BooksApi.forma99030Path);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          BooksApi.forma99030Path,
          queryParameters: {'periodo': '202610'},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.forma99030('V000000010', '202610');

      expect(result, isA<Success<Forma99030?>>());
      expect((result as Success<Forma99030?>).value, isNull);
    });

    test('un mes mal escrito no sale a la red', () async {
      final result = await api.forma99030('V000000010', '2026-10');

      expect((result as Error<Forma99030?>).failure, isA<ValidationFailure>());
      verifyZeroInteractions(dio);
    });
  });

  group('Forma99030Card', () {
    testWidgets('cerrada muestra el total a pagar y las casillas se piden', (
      tester,
    ) async {
      await _pump(tester, _form);

      expect(find.textContaining('forma 99030 · '), findsOneWidget);
      expect(find.byKey(const Key('forma99030_total')), findsOneWidget);
      expect(find.text('Ver las casillas'), findsOneWidget);
      expect(find.byKey(const Key('forma99030_line_3')), findsNothing);
    });

    testWidgets('abierta lista los debitos con su casilla y monto', (
      tester,
    ) async {
      await _pump(tester, _form);

      await tester.tap(find.byKey(const Key('forma99030_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Ocultar las casillas'), findsOneWidget);
      expect(find.byKey(const Key('forma99030_line_3')), findsOneWidget);
      expect(find.text('Casilla 42 · Base imponible'), findsOneWidget);
      expect(find.text('Casilla 43 · Impuesto'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('forma99030_box_43'))).data,
        contains('40.000,00'),
      );
      expect(find.byKey(const Key('forma99030_line_17')), findsNothing);
    });

    testWidgets('cada parte muestra sus conceptos y el total a pagar', (
      tester,
    ) async {
      await _pump(tester, _form);
      await tester.tap(find.byKey(const Key('forma99030_toggle')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('forma99030_section_credits')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forma99030_line_17')), findsOneWidget);
      expect(find.byKey(const Key('forma99030_line_3')), findsNothing);

      await tester.tap(find.byKey(const Key('forma99030_section_settlement')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('forma99030_line_48')), findsOneWidget);
      expect(find.text('Casilla 90 · Monto'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('forma99030_box_90'))).data,
        contains('21.312,48'),
      );
      expect(find.text('No aplica en esta declaración.'), findsWidgets);
      expect(find.text('Viene de la declaración anterior.'), findsWidgets);
    });
  });
}
