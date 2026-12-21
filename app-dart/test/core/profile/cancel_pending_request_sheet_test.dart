import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/cancel_pending_request_sheet.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/theme/app_theme.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockSource extends Mock implements RelationshipsSource {}

const _request = PendingCompanyRequest(
  rif: 'J-31337166-1',
  legalName: 'EXICOL C.A',
  document: 'V-13854622',
  role: 'Vocero cuentadante',
  requestId: 8,
);

void main() {
  late _MockSource source;
  late ProviderContainer container;
  bool? done;

  setUp(() {
    source = _MockSource();
    done = null;
    when(
      () => source.myRequests(any()),
    ).thenAnswer((_) async => const Success([]));
  });

  Future<void> open(WidgetTester tester) async {
    container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWithValue(
          SessionController(TokenStore(InMemorySecureStorage())),
        ),
        // Sin identidad la lista no se carga sola: la arma el test.
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
        relationshipsSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(container.dispose);
    container.read(pendingCompanyRequestsProvider.notifier).record(_request);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: TextButton(
                onPressed: () async => done =
                    await showCancelPendingRequestSheet(context, ref, _request),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('cancel_request_confirm')));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra la solicitud y que pasa al cancelarla', (tester) async {
    await open(tester);

    expect(find.text('¿Cancelar esta solicitud?'), findsOneWidget);
    expect(find.text('EXICOL C.A'), findsOneWidget);
    expect(find.text('J-31337166-1'), findsOneWidget);
    expect(find.text('Vocero cuentadante'), findsOneWidget);
  });

  testWidgets('cancelada: cierra, avisa y la saca de la lista', (
    tester,
  ) async {
    when(
      () => source.cancelMyRequest(8),
    ).thenAnswer((_) async => const Success(RequestCancelled()));
    await open(tester);

    await confirm(tester);

    expect(done, isTrue);
    expect(find.text('¿Cancelar esta solicitud?'), findsNothing);
    expect(find.text('Solicitud cancelada'), findsOneWidget);
    expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('ya respondida: cierra y lo dice', (tester) async {
    when(
      () => source.cancelMyRequest(8),
    ).thenAnswer((_) async => const Success(RequestNoLongerPending()));
    await open(tester);

    await confirm(tester);

    expect(done, isTrue);
    expect(find.text('Tu solicitud ya no está pendiente'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('un fallo se queda en la hoja con el texto, y se reintenta', (
    tester,
  ) async {
    when(() => source.cancelMyRequest(8)).thenAnswer(
      (_) async => const Error(
        UnknownFailure(message: 'No pudimos cancelar. Intenta de nuevo.'),
      ),
    );
    await open(tester);

    await confirm(tester);

    expect(done, isNull);
    expect(find.byKey(const Key('cancel_request_error')), findsOneWidget);
    expect(
      find.text('No pudimos cancelar. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(container.read(pendingCompanyRequestsProvider), [_request]);

    when(
      () => source.cancelMyRequest(8),
    ).thenAnswer((_) async => const Success(RequestCancelled()));
    await confirm(tester);

    expect(done, isTrue);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('volver no cancela nada', (tester) async {
    await open(tester);

    await tester.tap(find.byKey(const Key('cancel_request_back')));
    await tester.pumpAndSettle();

    expect(done, isFalse);
    verifyNever(() => source.cancelMyRequest(any()));
  });

  testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await open(tester);

    expect(tester.takeException(), isNull);
  });
}
