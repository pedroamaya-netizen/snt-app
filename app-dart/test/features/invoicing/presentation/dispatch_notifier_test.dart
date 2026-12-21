import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/dispatch_signing.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_wizard_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../../support/fake_signing_key_service.dart';
import '../dispatch_test_support.dart';

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(taxId: 'J000000011', name: 'EMISOR, C.A.');

const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';

const _issuer = FiscalParty(
  taxId: 'J000000011',
  name: 'EMISOR, C.A.',
  address: 'Av. Principal, Caracas',
);

const _guide = DispatchRequest(
  type: DispatchType.dispatchGuide,
  recipient: DispatchParty(taxId: 'J412345678', name: 'CLIENTE C.A.'),
  destination: 'Maracay',
  reason: DispatchReason.sale,
  transport: DispatchTransport(
    plate: 'AB123CD',
    driverId: 'V12345678',
    driverName: 'PEDRO PÉREZ',
  ),
  lines: [
    DispatchRequestLine(quantity: 1000000, unit: 'UND', description: 'X'),
  ],
);

void main() {
  late _MockDocuments documents;
  late MockDispatchRepository dispatches;
  late FakeSigningKeyService keys;
  late ProviderContainer container;
  final calls = <Invocation>[];
  var hasDevice = false;

  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(_guide);
  });

  setUp(() {
    documents = _MockDocuments();
    dispatches = MockDispatchRepository();
    keys = FakeSigningKeyService();
    hasDevice = false;
    calls.clear();
    when(() => documents.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.active,
          actions: {},
        ),
      ),
    );
    when(
      () => documents.taxpayer('J000000011'),
    ).thenAnswer((_) async => const Success(_issuer));
    when(
      () => dispatches.invoiceDeliveries(dispatchInvoiceId),
    ).thenAnswer((_) async => Success(sampleDeliveries()));
    container = ProviderContainer(
      overrides: [
        hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
        signingKeyServiceProvider.overrideWithValue(keys),
        deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
        biometricServiceProvider.overrideWithValue(CountingBiometrics()),
        fiscalDocumentsRepositoryProvider.overrideWithValue(documents),
        dispatchRepositoryProvider.overrideWithValue(dispatches),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
  });

  void issueAnswers(List<Result<Dispatch>> results) {
    final queue = [...results];
    when(
      () => dispatches.issue(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((invocation) async {
      calls.add(invocation);
      return queue.removeAt(0);
    });
  }

  Object? argOf(int call, String name) =>
      calls[call].namedArguments[Symbol(name)];

  group('DispatchWizardNotifier', () {
    test('sin factura carga al emisor; con factura, lo pendiente', () async {
      container
        ..listen(dispatchWizardProvider(null), (_, _) {})
        ..listen(dispatchWizardProvider(dispatchInvoiceId), (_, _) {});

      final guide = await container.read(dispatchWizardProvider(null).future);
      final order = await container.read(
        dispatchWizardProvider(dispatchInvoiceId).future,
      );

      expect(guide.certificateActive, isTrue);
      expect(guide.issuer?.address, 'Av. Principal, Caracas');
      expect(guide.deliveries, isNull);
      expect(order.issuer, isNull);
      expect(order.deliveries?.lines.first.pending, 6000000);
    });

    test('con clave emite y deja el despacho en el estado', () async {
      container.listen(dispatchWizardProvider(null), (_, _) {});
      await container.read(dispatchWizardProvider(null).future);
      issueAnswers([Success(sampleDispatch())]);

      final result = await container
          .read(dispatchWizardProvider(null).notifier)
          .issue(_guide, key: 'Clave-123');

      expect(result, isA<SignAccepted>());
      expect(
        argOf(0, 'authorization'),
        const ConversionAuthorization.key('Clave-123'),
      );
      expect(
        container.read(dispatchWizardProvider(null)).value?.issued?.number,
        '000001',
      );
    });

    test('con el telefono firma la intencion con la llave usada', () async {
      hasDevice = true;
      container.listen(dispatchWizardProvider(null), (_, _) {});
      await container.read(dispatchWizardProvider(null).future);
      issueAnswers([Success(sampleDispatch())]);

      final result = await container
          .read(dispatchWizardProvider(null).notifier)
          .issue(_guide, key: '');

      expect(result, isA<SignAccepted>());
      expect(
        argOf(0, 'authorization'),
        ConversionAuthorization.device(
          base64Encode(FakeSigningKeyService.fakeSignature),
        ),
      );
      final intent = dispatchSigningIntent(
        _guide,
        argOf(0, 'idempotencyKey')! as String,
      );
      expect(keys.signed.single, Uint8List.fromList(utf8.encode(intent)));
      expect(keys.prompts.single.title, 'Firmar la guía de despacho');
    });

    test(
      'un reintento igual reusa la llave; uno editado estrena otra',
      () async {
        container.listen(dispatchWizardProvider(null), (_, _) {});
        await container.read(dispatchWizardProvider(null).future);
        const exceeds = ValidationFailure(
          message: 'pendiente 6 de 10',
          code: 'ENTREGA_EXCEDE_PENDIENTE',
        );
        issueAnswers([
          const Error(exceeds),
          const Error(exceeds),
          const Error(exceeds),
        ]);
        final notifier = container.read(dispatchWizardProvider(null).notifier);

        final first = await notifier.issue(_guide, key: 'k');
        await notifier.issue(_guide, key: 'k');
        await notifier.issue(
          const DispatchRequest(
            type: DispatchType.dispatchGuide,
            destination: 'Otra',
            transport: DispatchTransport(
              plate: 'AB123CD',
              driverId: 'V1',
              driverName: 'P',
            ),
            lines: [DispatchRequestLine(quantity: 1)],
          ),
          key: 'k',
        );

        expect((first as SignFailed).message, 'pendiente 6 de 10');
        expect(argOf(0, 'idempotencyKey'), argOf(1, 'idempotencyKey'));
        expect(argOf(2, 'idempotencyKey'), isNot(argOf(0, 'idempotencyKey')));
      },
    );

    test('PIN_INVALIDO vuelve como clave equivocada', () async {
      container.listen(dispatchWizardProvider(null), (_, _) {});
      await container.read(dispatchWizardProvider(null).future);
      issueAnswers([
        const Error(
          ValidationFailure(
            message: 'PIN incorrecto.',
            code: 'PIN_INVALIDO',
            cause: SigningErrorDetail(attemptsLeft: 1),
          ),
        ),
      ]);

      final result = await container
          .read(dispatchWizardProvider(null).notifier)
          .issue(_guide, key: 'mala');

      expect((result as SignWrongKey).attemptsLeft, 1);
    });

    test('sin certificado activo lo dice', () async {
      when(() => documents.module()).thenAnswer(
        (_) async => const Success(
          InvoicingModule(
            taxId: 'J000000011',
            certificateStatus: CertificateStatus.inProcess,
            actions: {},
          ),
        ),
      );
      container.listen(dispatchWizardProvider(null), (_, _) {});

      final data = await container.read(dispatchWizardProvider(null).future);

      expect(data.certificateActive, isFalse);
    });
  });

  group('DispatchDetailNotifier', () {
    const id = 'd0000000-0000-4000-8000-000000000001';

    setUp(() {
      when(
        () => dispatches.dispatch(id),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      container.listen(dispatchDetailProvider(id), (_, _) {});
    });

    test('anular deja el despacho anulado con su motivo', () async {
      await container.read(dispatchDetailProvider(id).future);
      when(
        () => dispatches.voidDispatch(id, reason: 'Pedido cancelado'),
      ).thenAnswer(
        (_) async => Success(
          saleDispatch(
            id: id,
            validity: 'ANULADA',
            extra: {
              'anuladaEn': '2026-12-13T09:00:00-04:00',
              'motivoAnulacion': 'Pedido cancelado',
            },
          ),
        ),
      );

      final problem = await container
          .read(dispatchDetailProvider(id).notifier)
          .voidDispatch('Pedido cancelado');

      expect(problem, isNull);
      final voided = container.read(dispatchDetailProvider(id)).value!;
      expect(voided.isVoided, isTrue);
      expect(voided.voidReason, 'Pedido cancelado');
    });

    test('DESPACHO_ENTREGADO al anular recarga el despacho', () async {
      await container.read(dispatchDetailProvider(id).future);
      when(
        () => dispatches.voidDispatch(id, reason: 'x'),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Ya está entregado y no se puede anular.',
            code: 'DESPACHO_ENTREGADO',
          ),
        ),
      );

      final problem = await container
          .read(dispatchDetailProvider(id).notifier)
          .voidDispatch('x');
      await container.read(dispatchDetailProvider(id).future);

      expect(problem, 'Ya está entregado y no se puede anular.');
      verify(() => dispatches.dispatch(id)).called(2);
    });

    test('el envio de la entrega al salir recarga el detalle', () async {
      await container.read(dispatchDetailProvider(id).future);
      when(() => dispatches.markDelivered(id)).thenAnswer(
        (_) async => Success(
          saleDispatch(id: id, deliveredAt: '2026-12-12T14:00:00Z'),
        ),
      );

      final result = await container.read(dispatchDeliverySenderProvider)(id);
      await container.read(dispatchDetailProvider(id).future);

      expect(result, isA<Success<Dispatch>>());
      verify(() => dispatches.markDelivered(id)).called(1);
      verify(() => dispatches.dispatch(id)).called(2);
    });

    test('marcar entregada deja la guia entregada', () async {
      await container.read(dispatchDetailProvider(id).future);
      when(
        () => dispatches.markDelivered(id),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'ENTREGADA')));

      final problem = await container
          .read(dispatchDetailProvider(id).notifier)
          .markDelivered();

      expect(problem, isNull);
      expect(
        container.read(dispatchDetailProvider(id)).value?.status,
        DispatchStatus.delivered,
      );
    });

    test('DESPACHO_MODIFICADO devuelve el texto y recarga la guia', () async {
      await container.read(dispatchDetailProvider(id).future);
      when(() => dispatches.markDelivered(id)).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'La guía cambió mientras tanto.',
            code: 'DESPACHO_MODIFICADO',
          ),
        ),
      );
      when(
        () => dispatches.dispatch(id),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));

      final problem = await container
          .read(dispatchDetailProvider(id).notifier)
          .markDelivered();
      final reloaded = await container.read(dispatchDetailProvider(id).future);

      expect(problem, 'La guía cambió mientras tanto.');
      expect(reloaded.status, DispatchStatus.invoiced);
      verify(() => dispatches.dispatch(id)).called(2);
    });
  });

  test('invoiceableDispatches pide ordenes y guias pendientes', () async {
    when(
      () => dispatches.dispatches(billing: DispatchBilling.pending),
    ).thenAnswer(
      (_) async => Success([
        saleDispatch(id: 'a'),
        saleDispatch(id: 'b', type: 'ORDEN_ENTREGA'),
        // Un core anterior ignora el filtro: la app vuelve a filtrar.
        saleDispatch(id: 'c', billing: 'FACTURADA'),
      ]),
    );
    container.listen(invoiceableDispatchesProvider, (_, _) {});

    final picked = await container.read(invoiceableDispatchesProvider.future);

    expect([for (final d in picked) d.id], ['a', 'b']);
  });

  test('invoiceableDispatches calla un fallo', () async {
    when(
      () => dispatches.dispatches(billing: DispatchBilling.pending),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    container.listen(invoiceableDispatchesProvider, (_, _) {});

    expect(await container.read(invoiceableDispatchesProvider.future), isEmpty);
  });
}
