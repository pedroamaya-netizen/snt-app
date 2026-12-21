import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/fiscal_documents.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _personal = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ PÉREZ',
  personhood: Personhood.natural,
);

void main() {
  setUpAll(() => registerFallbackValue(DocumentDirection.issued));

  late _MockRepository repository;
  late MockWithholdingRepository withholdings;

  setUp(() {
    repository = _MockRepository();
    when(() => repository.module()).thenAnswer(
      (_) async => Success(invoicingModule()),
    );
    when(
      () => repository.documents(
        direction: DocumentDirection.issued,
      ),
    ).thenAnswer(
      (_) async => Success([
        fiscalDoc(id: 'i1'),
        fiscalDoc(
          id: 'p1',
          type: FiscalDocumentType.proforma,
          status: FiscalDocumentStatus.proformaOpen,
        ),
      ]),
    );
    when(
      () => repository.documents(
        direction: DocumentDirection.received,
      ),
    ).thenAnswer((_) async => Success([fiscalDoc(id: 'r1')]));
    withholdings = withholdingRepositoryWith(
      states: [withholdingState('r1', WithholdingStatus.pending)],
    );
  });

  ProviderContainer containerFor({
    TaxpayerIdentity? identity = _personal,
    ActiveProfile? profile,
  }) {
    final container = ProviderContainer(
      overrides: [
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        withholdingRepositoryProvider.overrideWithValue(withholdings),
        sessionTaxpayerProvider.overrideWithValue(identity),
      ],
    );
    addTearDown(container.dispose);
    if (profile != null) {
      container.read(activeProfileProvider.notifier).debugProfile = profile;
    }
    return container;
  }

  group('InvoicingHomeNotifier', () {
    test('personal profile loads the session RIF without dashes', () async {
      final home = await containerFor().read(invoicingHomeProvider.future);

      expect(home.taxId, 'V000000019');
      expect(home.holderName, 'JOSÉ PÉREZ');
      verify(() => repository.module()).called(1);
      verify(
        () => repository.documents(
          direction: DocumentDirection.received,
        ),
      ).called(1);
      verify(withholdings.documentStates).called(1);
    });

    test('splits proformas from the issued fiscal documents', () async {
      final home = await containerFor().read(invoicingHomeProvider.future);

      expect(home.issued.map((d) => d.id), ['i1']);
      expect(home.proformas.map((d) => d.id), ['p1']);
      expect(home.received.map((d) => d.id), ['r1']);
      expect(home.withholding, {'r1': WithholdingStatus.pending});
    });

    test(
      'company profile loads the selected RIF, not the session one',
      () async {
        final container = containerFor(
          profile: const CompanyProfileSelection('J-00000001-1'),
        );

        final home = await container.read(invoicingHomeProvider.future);

        expect(home.taxId, 'J000000011');
        verify(() => repository.module()).called(1);
      },
    );

    test('a withholding failure still loads the screen', () async {
      when(withholdings.documentStates).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'No eres agente de retención.',
            code: 'NO_ES_AGENTE_RETENCION',
          ),
        ),
      );

      final home = await containerFor().read(invoicingHomeProvider.future);

      expect(home.withholding, isEmpty);
      expect(home.received, hasLength(1));
    });

    test('a failure of the documents is an error of the screen', () async {
      when(
        () => repository.documents(
          direction: DocumentDirection.received,
        ),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      final future = containerFor().read(invoicingHomeProvider.future);

      await expectLater(
        future,
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );
    });

    test('a failure of the module is an error of the screen', () async {
      when(() => repository.module()).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 500)),
      );

      await expectLater(
        containerFor().read(invoicingHomeProvider.future),
        throwsA(isA<FailureException>()),
      );
    });

    test('a personal profile without identity says so', () async {
      final future = containerFor(
        identity: null,
      ).read(invoicingHomeProvider.future);

      await expectLater(
        future,
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure.message,
            'message',
            'No pudimos identificar tu RIF. Vuelve a iniciar sesión.',
          ),
        ),
      );
      verifyNever(() => repository.module());
    });
  });
}
