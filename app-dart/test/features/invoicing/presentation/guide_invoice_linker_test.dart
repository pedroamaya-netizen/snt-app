import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../dispatch_test_support.dart';

const _guideId = 'd0000000-0000-4000-8000-000000000001';

void main() {
  late MockDispatchRepository dispatches;

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [dispatchRepositoryProvider.overrideWithValue(dispatches)],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => dispatches = MockDispatchRepository());

  group('guideInvoiceLinker (A2, enlace automatico)', () {
    test('registra la factura en la guia', () async {
      when(
        () => dispatches.registerInvoice(_guideId, invoiceId: 'inv-9'),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));

      final linked = await container().read(guideInvoiceLinkerProvider)(
        guideId: _guideId,
        invoiceId: 'inv-9',
      );

      expect(linked, isTrue);
      verify(
        () => dispatches.registerInvoice(_guideId, invoiceId: 'inv-9'),
      ).called(1);
    });

    test('al registrarla recarga las guias pendientes', () async {
      when(
        () => dispatches.registerInvoice(_guideId, invoiceId: 'inv-9'),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));
      when(
        () => dispatches.dispatches(
          type: any(named: 'type'),
          status: any(named: 'status'),
          billing: any(named: 'billing'),
        ),
      ).thenAnswer((_) async => const Success([]));
      final c = ProviderContainer(
        overrides: [
          dispatchRepositoryProvider.overrideWithValue(dispatches),
          invoicingAccountProvider.overrideWithValue(
            const InvoicingAccount(taxId: 'J000000011', name: 'EMISOR'),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(invoiceableDispatchesProvider, (_, _) {});
      await c.read(invoiceableDispatchesProvider.future);

      await c.read(guideInvoiceLinkerProvider)(
        guideId: _guideId,
        invoiceId: 'inv-9',
      );
      await c.read(invoiceableDispatchesProvider.future);

      verify(
        () => dispatches.dispatches(
          type: any(named: 'type'),
          status: any(named: 'status'),
          billing: any(named: 'billing'),
        ),
      ).called(2);
    });

    test('un rechazo del core se calla: la guia queda pendiente', () async {
      when(
        () => dispatches.registerInvoice(_guideId, invoiceId: 'inv-9'),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Esa factura no cita esta guía.',
            code: 'FACTURA_NO_CITA_GUIA',
          ),
        ),
      );

      final linked = await container().read(guideInvoiceLinkerProvider)(
        guideId: _guideId,
        invoiceId: 'inv-9',
      );

      expect(linked, isFalse);
    });

    test('una excepcion inesperada tambien se calla', () async {
      when(
        () => dispatches.registerInvoice(_guideId, invoiceId: 'inv-9'),
      ).thenThrow(StateError('sin red'));

      final linked = await container().read(guideInvoiceLinkerProvider)(
        guideId: _guideId,
        invoiceId: 'inv-9',
      );

      expect(linked, isFalse);
    });
  });
}
