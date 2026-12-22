import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/presentation/books_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_books_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_entry_row.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';

import '../../../support/navigation_bar.dart';
import '../book_test_support.dart';

const _identity = TaxpayerIdentity(
  rif: 'V000000010',
  displayName: 'MARIANA SUÁREZ',
  personhood: Personhood.natural,
);

late FakeBooksRepository _repository;
late FakeFileShare _share;

Future<void> _pump(
  WidgetTester tester, {
  Size surfaceSize = const Size(400, 3000),
  double textScale = 1,
  ValueChanged<String>? onDocument,
  bool settle = true,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      booksRepositoryProvider.overrideWithValue(_repository),
      sessionTaxpayerProvider.overrideWithValue(_identity),
      fileShareServiceProvider.overrideWithValue(_share),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: InvoicingBooksScreen(
          onBack: () {},
          onDocument: onDocument,
        ),
      ),
    ),
  );
  // El esqueleto late sin parar: mientras carga no se puede esperar reposo.
  if (!settle) {
    await tester.pump();
    return;
  }
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    400,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

/// Abre el detalle del primer asiento que lleva `key` adentro.
Future<bool> _openUntil(WidgetTester tester, Key key) async {
  final rows = tester.widgetList<BookEntryRow>(find.byType(BookEntryRow));
  for (final row in rows.toList()) {
    await tester.ensureVisible(find.byKey(row.key!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(row.key!));
    await tester.pumpAndSettle();
    if (find.byKey(key).evaluate().isNotEmpty) return true;
    Navigator.of(tester.element(find.text('N° de control'))).pop();
    await tester.pumpAndSettle();
  }
  return false;
}

Future<void> _selectOctober(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('books_period_field')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('books_period_option_202610')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    _repository = FakeBooksRepository();
    _share = FakeFileShare();
  });

  group('mes en curso', () {
    testWidgets('muestra titulo, RIF, mes por defecto y estado vacio', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('MARIANA SUÁREZ'), findsOneWidget);
      expect(find.text('Libros de compra y venta'), findsOneWidget);
      expect(find.text('RIF V000000010'), findsOneWidget);
      expect(find.text('Noviembre 2026'), findsOneWidget);
      expect(find.text('Mes en curso'), findsOneWidget);
      expect(find.text('Lo que declaras en noviembre'), findsOneWidget);
      expect(find.text('Nada que pagar'), findsOneWidget);
      expect(find.text('Sin ventas en noviembre'), findsOneWidget);
      expect(find.byKey(const Key('books_close_button')), findsNothing);
    });

    testWidgets('la pestaña Compras cambia la frase y el vacio', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('books_tab_purchases')));
      await tester.pumpAndSettle();

      expect(find.text('Sin compras en noviembre'), findsOneWidget);
      expect(
        find.textContaining('Lo que recibiste, por fecha de recepción'),
        findsOneWidget,
      );
    });
  });

  group('selector de mes', () {
    testWidgets('la hoja lista los meses y elegir uno recarga el libro', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('books_period_field')));
      await tester.pumpAndSettle();
      expect(find.text('Septiembre 2026'), findsNothing);
      expect(find.text('Octubre 2026'), findsOneWidget);
      await tester.tap(find.byKey(const Key('books_period_option_202610')));
      await tester.pumpAndSettle();

      expect(find.text('Octubre 2026'), findsOneWidget);
      expect(find.text('Octubre 2026 terminó y sigue abierto'), findsOneWidget);
      expect(find.text('A pagar'), findsOneWidget);
      expect(find.text('Lo que declaras en octubre'), findsOneWidget);
      expect(find.text('COMERCIAL LOS ANDES C.A.'), findsWidgets);
      expect(find.text('Cinco asientos'), findsWidgets);
      expect(_repository.calls, contains('book:ventas:202610'));
    });
  });

  group('lo que declaras', () {
    // Visto en el emulador: el monto salia en el verde de la Cartelera. En el
    // prototipo va en el color del texto (neutro-900), pague o no.
    testWidgets('el monto a declarar va en el color del texto', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      final text = tester.widget<RichText>(
        find.descendant(
          of: find.byKey(const Key('books_declared_amount')),
          matching: find.byType(RichText),
        ),
      );
      // Text.rich envuelve el span en uno con el estilo por defecto: el del
      // monto es su primer hijo.
      final amount = (text.text as TextSpan).children!.first;
      expect(amount.style?.color, AppColors.textPrimary);
    });

    testWidgets('Ver el cálculo despliega las lineas y se vuelve a ocultar', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);
      expect(find.byKey(const Key('books_calculation')), findsNothing);

      await _show(tester, const Key('books_calc_toggle'));
      await tester.tap(find.byKey(const Key('books_calc_toggle')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('books_calculation')), findsOneWidget);
      expect(find.text('Ocultar el cálculo'), findsOneWidget);
      expect(find.text('IVA de tus ventas'), findsOneWidget);
      expect(find.text('Débito fiscal, cinco asientos'), findsOneWidget);
      expect(find.text('Crédito fiscal, tres asientos'), findsOneWidget);
      expect(find.text('= Cuota del mes'), findsOneWidget);
      expect(find.text('= Saldo a pagar'), findsOneWidget);

      await _show(tester, const Key('books_calc_toggle'));
      await tester.tap(find.byKey(const Key('books_calc_toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('books_calculation')), findsNothing);
    });
  });

  group('planilla de la forma 99030', () {
    testWidgets('sin planilla del core no se dibuja', (tester) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.byKey(const Key('forma99030_card')), findsNothing);
    });

    testWidgets('con planilla del core se dibuja y sigue el mes elegido', (
      tester,
    ) async {
      _repository.forma99030s['202610'] = const Forma99030(
        period: '202610',
        boxes: {90: 2131248},
      );
      await _pump(tester);
      expect(find.byKey(const Key('forma99030_card')), findsNothing);

      await _selectOctober(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('forma99030_card')),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.byKey(const Key('forma99030_card')), findsOneWidget);
      expect(find.textContaining('forma 99030 · Octubre 2026'), findsOneWidget);
      expect(_repository.calls, contains('forma99030:202610'));
    });
  });

  group('asientos', () {
    testWidgets('las pestañas cambian la lista y las marcas salen', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.text('INVERSIONES LARA 2020, C.A.'), findsWidgets);
      expect(find.text('Nota de crédito'), findsOneWidget);
      expect(find.text('Nota de débito'), findsOneWidget);
      expect(find.textContaining('con contribuyentes'), findsOneWidget);
      expect(find.text('N° doc. afectado: 000001'), findsWidgets);
      expect(find.text('PAPELERÍA CENTRAL C.A.'), findsNothing);

      await tester.tap(find.byKey(const Key('books_tab_purchases')));
      await tester.pumpAndSettle();

      expect(find.text('PAPELERÍA CENTRAL C.A.'), findsOneWidget);
      expect(find.text('COMERCIAL LOS ANDES C.A.'), findsNothing);
      expect(find.text('Tres asientos'), findsWidgets);
    });

    testWidgets('la nota de credito se pinta con signo menos', (tester) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.textContaining('−', findRichText: true), findsWidgets);
    });

    testWidgets('tocar un documento llama a onDocument con su id', (
      tester,
    ) async {
      String? opened;
      await _pump(tester, onDocument: (id) => opened = id);
      await _selectOctober(tester);

      final first = salesOctober().entries.first;
      await tester.tap(find.byKey(Key('book_entry_${first.id}')));
      await tester.pumpAndSettle();
      expect(find.text('N° de control'), findsOneWidget);
      await tester.tap(find.byKey(const Key('book_entry_open')));
      await tester.pumpAndSettle();

      expect(opened, first.id);
    });

    testWidgets('los totales son los de todo el periodo', (tester) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.text('Totales del mes'), findsOneWidget);
      expect(find.text('Bs. 318.260,00'), findsOneWidget);
    });
  });

  group('búsqueda, resumen y páginas', () {
    testWidgets('buscar recorta la lista y avisa que solo afecta la vista', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);
      final first = salesOctober().entries.first;

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('books_search')),
          matching: find.byType(TextField),
        ),
        first.number,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('books_filter_notice')), findsOneWidget);
      expect(
        find.textContaining('Los filtros solo afectan la vista'),
        findsOneWidget,
      );
      expect(find.byKey(Key('book_entry_${first.id}')), findsOneWidget);
      // El resumen sigue siendo el de todo el período.
      expect(find.text('Bs. 318.260,00'), findsOneWidget);
      await tester.tap(find.byKey(const Key('books_filter_clear')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('books_filter_notice')), findsNothing);
    });

    testWidgets('el resumen del pie se despliega', (tester) async {
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_summary')));
      await tester.pumpAndSettle();

      expect(find.text('Resumen del período · 100 %'), findsOneWidget);
      expect(find.text('Débito fiscal'), findsWidgets);
    });

    testWidgets('la barra de páginas no tiene a dónde ir con una sola', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.textContaining('Página 1 de 1'), findsOneWidget);
      final next = tester.widget<AppButton>(
        find.byKey(const Key('books_page_next')),
      );
      expect(next.onPressed, isNull);
    });
  });

  group('exportar', () {
    testWidgets('Excel comparte el .xlsx con el nombre del mes', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_excel_button')));
      await tester.pumpAndSettle();

      expect(_share.shared, hasLength(1));
      final file = _share.shared.single;
      expect(file.fileName, 'libro-de-ventas-2026-10.xlsx');
      expect(
        file.mimeType,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      // Un .xlsx es un .zip: empieza con «PK».
      expect(file.bytes.sublist(0, 2), [0x50, 0x4B]);
    });

    testWidgets('PDF comparte el que arma el core para las compras', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);
      await tester.tap(find.byKey(const Key('books_tab_purchases')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('books_pdf_button')));
      await tester.pumpAndSettle();

      expect(_repository.calls, contains('pdf:compras:202610'));
      final file = _share.shared.single;
      expect(file.fileName, 'libro-compras-V000000010-202610.pdf');
      expect(file.mimeType, 'application/pdf');
      expect(file.bytes, [37, 80]);
    });

    testWidgets('un PDF rechazado por el core se avisa en linea', (
      tester,
    ) async {
      _repository.pdfFailure = const ValidationFailure(
        message: 'El período va como AAAAMM.',
        code: 'PERIODO_INVALIDO',
      );
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_pdf_button')));
      await tester.pumpAndSettle();

      expect(_share.shared, isEmpty);
      expect(find.text('No se pudo descargar el PDF'), findsOneWidget);
      expect(find.text('El período va como AAAAMM.'), findsOneWidget);
    });
  });

  group('cerrar el mes', () {
    testWidgets('confirmar cierra el mes y el aviso pasa a cerrado', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_close_button')));
      await tester.pumpAndSettle();
      expect(find.text('Cerrar octubre'), findsOneWidget);
      expect(
        find.textContaining('Se guarda lo que dicen hoy los libros'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('books_close_confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Octubre 2026 cerrado'), findsOneWidget);
      expect(_repository.calls, contains('close:202610'));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Octubre 2026 está cerrado'), findsOneWidget);
      expect(find.byKey(const Key('books_close_button')), findsNothing);
      expect(
        find.text('Coincide con lo declarado el 16/11/2026.'),
        findsOneWidget,
      );
    });

    testWidgets('cancelar no cierra nada', (tester) async {
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_close_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('books_close_cancel')));
      await tester.pumpAndSettle();

      expect(_repository.calls.where((c) => c.startsWith('close')), isEmpty);
      expect(find.text('Octubre 2026 terminó y sigue abierto'), findsOneWidget);
    });

    testWidgets('un cierre rechazado se avisa en linea', (tester) async {
      _repository.closeFailure = const ValidationFailure(
        message: 'El período aún no terminó.',
      );
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_close_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('books_close_confirm')));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo cerrar el mes'), findsOneWidget);
      expect(find.text('El período aún no terminó.'), findsOneWidget);
    });

    testWidgets('con algo posterior al cierre pide la sustitutiva', (
      tester,
    ) async {
      final open = periodOctober();
      _repository.details['202610'] = BookPeriod(
        period: '202610',
        state: PeriodState.closed,
        ended: true,
        closedAt: DateTime.parse('2026-11-10T10:00:00-04:00'),
        entriesAfterClosing: 1,
        needsSubstitute: true,
        summary: open.summary,
        declared: open.summary,
      );
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.text('Ya no coincide con lo declarado'), findsOneWidget);
      expect(find.textContaining('Entró un asiento'), findsOneWidget);
      expect(find.textContaining('sustitutiva'), findsOneWidget);
    });
  });

  group('como el core de hoy', () {
    setUp(() {
      _repository
        ..withoutPurchases = true
        ..details.clear();
    });

    testWidgets('sin resumen no hay tarjeta de lo que declaras ni cierre', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.byKey(const Key('books_declared_amount')), findsNothing);
      expect(find.byKey(const Key('books_close_button')), findsNothing);
      // El libro de ventas si se ve, con sus asientos.
      expect(find.byKey(const Key('books_excel_button')), findsOneWidget);
      expect(find.byKey(const Key('books_unavailable')), findsNothing);
    });

    testWidgets('Compras avisa que aun no esta y no ofrece exportar', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      await tester.tap(find.byKey(const Key('books_tab_purchases')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('books_unavailable')), findsOneWidget);
      expect(
        find.text('Libro de compras aún no disponible'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('books_excel_button')), findsNothing);
      expect(find.byKey(const Key('books_pdf_button')), findsNothing);
    });
  });

  group('con los libros del core', () {
    setUp(() => _repository.core = true);

    testWidgets('el saldo sale de los dos libros y no hay cierre', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      // Debito 279,00 - credito 310,00: queda credito a favor.
      expect(find.text('Lo que declaras en octubre'), findsOneWidget);
      expect(find.text('Nada que pagar'), findsWidgets);
      expect(find.byKey(const Key('books_carry_over')), findsOneWidget);
      expect(find.byKey(const Key('books_close_button')), findsNothing);
      expect(find.text('Octubre 2026 terminó y sigue abierto'), findsNothing);

      await tester.tap(find.byKey(const Key('books_calc_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('IVA de tus ventas'), findsOneWidget);
      expect(find.text('− Crédito del mes anterior'), findsNothing);
      expect(find.text('− Retenciones de meses anteriores'), findsNothing);
      expect(
        find.textContaining('Aún no incluye lo que te haya quedado'),
        findsOneWidget,
      );
    });

    testWidgets('la adicional va como 16 % + 15 % adic. con sus dos IVA', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(
        await _openUntil(tester, const Key('book_entry_additional')),
        isTrue,
      );
      expect(
        find.text(
          '16 % + 15 % adic.: base 1.000,00, IVA 16 % 160,00 + 15 % 150,00',
        ),
        findsOneWidget,
      );
      expect(find.text('IVA 15 % adic.'), findsOneWidget);
    });

    testWidgets('las compras muestran el comprobante con su fecha', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);
      await tester.tap(find.byKey(const Key('books_tab_purchases')));
      await tester.pumpAndSettle();

      expect(
        await _openUntil(tester, const Key('book_entry_withholding')),
        isTrue,
      );
      expect(find.text('20261200000001'), findsOneWidget);
      expect(
        find.text('Comprobante de retención del 08/12/2026'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('forma30_card')), findsNothing);
    });

    testWidgets('el resumen de la Forma 30 cambia por tipo de comprador', (
      tester,
    ) async {
      await _pump(tester);
      await _selectOctober(tester);

      expect(find.byKey(const Key('forma30_card')), findsOneWidget);
      expect(
        find.text('General + adicional 16 % + 15 %'),
        findsOneWidget,
      );
      expect(find.text('Alícuota reducida 8 %'), findsNothing);
      expect(find.text('IVA 16 % 144,00 + 15 % 135,00'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('forma30_debit')),
          matching: find.textContaining('279,00', findRichText: true),
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('forma30_buyer_nonContributors')),
      );
      await tester.tap(find.byKey(const Key('forma30_buyer_nonContributors')));
      await tester.pumpAndSettle();

      expect(find.text('General + adicional 16 % + 15 %'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('forma30_debit')),
          matching: find.textContaining('279,00', findRichText: true),
        ),
        findsNothing,
      );
    });

    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      await _pump(
        tester,
        surfaceSize: const Size(320, 9000),
        textScale: 1.6,
      );
      await _selectOctober(tester);
      await tester.tap(find.byKey(const Key('books_calc_toggle')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('errores', () {
    testWidgets('un fallo muestra el mensaje y Reintentar recupera', (
      tester,
    ) async {
      _repository.periodsFailure = const NetworkFailure();
      await _pump(tester);

      expect(find.text('No pudimos cargar los libros'), findsOneWidget);
      expect(find.byKey(const Key('books_retry_button')), findsOneWidget);

      _repository.periodsFailure = null;
      await tester.tap(find.byKey(const Key('books_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Noviembre 2026'), findsOneWidget);
    });
  });

  group('carga', () {
    Future<void> beat(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('la primera carga muestra el esqueleto y entra en 320px al '
        '160%', (tester) async {
      final gate = _repository.gate = Completer<void>();
      await _pump(
        tester,
        surfaceSize: const Size(320, 900),
        textScale: 1.6,
        settle: false,
      );
      await beat(tester);

      expect(find.byType(BooksSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(BooksSkeleton), findsNothing);
    });

    testWidgets('al cambiar de mes el contenido es un esqueleto y el '
        'selector sigue a la vista', (tester) async {
      await _pump(tester, surfaceSize: const Size(320, 3000), textScale: 1.6);
      final gate = _repository.gate = Completer<void>();

      await tester.tap(find.byKey(const Key('books_period_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('books_period_option_202610')));
      await beat(tester);

      expect(find.byType(BookContentSkeleton), findsOneWidget);
      expect(find.byKey(const Key('books_period_field')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(BookContentSkeleton), findsNothing);
    });
  });

  group('responsive', () {
    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      await _pump(
        tester,
        surfaceSize: const Size(320, 7000),
        textScale: 1.6,
      );
      await _selectOctober(tester);
      await tester.tap(find.byKey(const Key('books_calc_toggle')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('el error entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      _repository.periodsFailure = const NetworkFailure();
      await _pump(tester, surfaceSize: const Size(320, 900), textScale: 1.6);

      expect(tester.takeException(), isNull);
    });

    testWidgets('la lista no queda bajo la barra de navegación', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester, surfaceSize: const Size(360, 640));

      expectListsClearNavigationBar(tester);
    });
  });
}
