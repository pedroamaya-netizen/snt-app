import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/tiny_png.dart';

class _MockLogos extends Mock implements InvoiceLogoRepository {}

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(taxId: 'J403456789', name: 'Ana');

InvoicingModule _module({bool? hasLogo}) => InvoicingModule(
  taxId: 'J403456789',
  certificateStatus: CertificateStatus.active,
  actions: const {},
  hasLogo: hasLogo,
);

void main() {
  late _MockLogos logos;
  late _MockDocuments documents;
  late ProviderContainer container;
  late InvoiceLogo stored;

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    logos = _MockLogos();
    documents = _MockDocuments();
    stored = InvoiceLogo(bytes: kTinyPng, contentType: 'image/png');
    when(() => logos.logo()).thenAnswer((_) async => Success(stored));
    when(
      () => documents.module(),
    ).thenAnswer((_) async => Success(_module(hasLogo: true)));
    container = ProviderContainer(
      overrides: [
        invoiceLogoRepositoryProvider.overrideWithValue(logos),
        fiscalDocumentsRepositoryProvider.overrideWithValue(documents),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
  });

  InvoiceLogoNotifier notifier() =>
      container.read(invoiceLogoProvider.notifier);

  test('build asks for the logo when the module says tieneLogo', () async {
    expect(await container.read(invoiceLogoProvider.future), stored);
    verify(() => logos.logo()).called(1);
  });

  test('with tieneLogo false it does not ask', () async {
    when(
      () => documents.module(),
    ).thenAnswer((_) async => Success(_module(hasLogo: false)));

    expect(await container.read(invoiceLogoProvider.future), isNull);
    verifyNever(() => logos.logo());
  });

  test('without tieneLogo (older core) it asks anyway', () async {
    when(() => documents.module()).thenAnswer((_) async => Success(_module()));

    expect(await container.read(invoiceLogoProvider.future), stored);
  });

  test('a failure is an error state, without automatic retry', () async {
    when(() => logos.logo()).thenAnswer(
      (_) async => const Error(NetworkFailure()),
    );

    await expectLater(
      container.read(invoiceLogoProvider.future),
      throwsA(isA<FailureException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    verify(() => logos.logo()).called(1);
  });

  group('upload', () {
    test('checks the file before calling the core', () async {
      await container.read(invoiceLogoProvider.future);

      final result = await notifier().upload(
        Uint8List.fromList('%PDF'.codeUnits),
      );

      expect(
        result,
        isA<Error<InvoiceLogo>>().having(
          (e) => e.failure.message,
          'message',
          logoFormatMessage,
        ),
      );
      verifyNever(() => logos.upload(any()));
    });

    test('a saved logo becomes the current one', () async {
      when(() => documents.module()).thenAnswer(
        (_) async => Success(_module(hasLogo: false)),
      );
      await container.read(invoiceLogoProvider.future);
      final saved = InvoiceLogo(bytes: kTinyPng, contentType: 'image/png');
      when(() => logos.upload(any())).thenAnswer((_) async => Success(saved));

      final result = await notifier().upload(kTinyPng);

      expect(result, isA<Success<InvoiceLogo>>());
      expect(container.read(invoiceLogoProvider).value, saved);
    });

    test('a rejection keeps the previous logo', () async {
      await container.read(invoiceLogoProvider.future);
      when(() => logos.upload(any())).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'muy grande', code: logoTooLargeCode),
        ),
      );

      final result = await notifier().upload(kTinyPng);

      expect(result, isA<Error<InvoiceLogo>>());
      expect(container.read(invoiceLogoProvider).value, stored);
    });
  });

  group('remove', () {
    test('leaves the account without logo', () async {
      await container.read(invoiceLogoProvider.future);
      when(() => logos.delete()).thenAnswer((_) async => const Success(null));

      expect(await notifier().remove(), isA<Success<void>>());
      expect(container.read(invoiceLogoProvider).value, isNull);
    });

    test('a failure keeps the logo', () async {
      await container.read(invoiceLogoProvider.future);
      when(
        () => logos.delete(),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      expect(await notifier().remove(), isA<Error<void>>());
      expect(container.read(invoiceLogoProvider).value, stored);
    });
  });

  group('issuerLogoFor', () {
    Future<Uint8List?> logoFor(String issuerTaxId) {
      final probe = FutureProvider<Uint8List?>(
        (ref) => issuerLogoFor(ref, fullDoc(issuerTaxId: issuerTaxId)),
      );
      return container.read(probe.future);
    }

    test('own documents carry the logo', () async {
      expect(await logoFor('J-40345678-9'), kTinyPng);
    });

    test('received documents go without it', () async {
      expect(await logoFor('J-00000001-1'), isNull);
    });

    test('a logo that could not be read leaves the PDF as always', () async {
      when(() => logos.logo()).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      expect(await logoFor('J-40345678-9'), isNull);
    });
  });
}
