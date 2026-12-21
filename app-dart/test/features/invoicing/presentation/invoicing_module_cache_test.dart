import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/fiscal_documents.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _identity = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

void main() {
  group('InvoicingModuleCache', () {
    late int calls;
    late DateTime clock;
    late List<Result<InvoicingModule>> answers;

    InvoicingModuleCache cache() => InvoicingModuleCache(() async {
      calls++;
      return answers.length > 1 ? answers.removeAt(0) : answers.first;
    }, now: () => clock);

    setUp(() {
      calls = 0;
      clock = DateTime(2026, 11, 24, 10);
      answers = [Success(invoicingModule())];
    });

    test('las lecturas simultaneas comparten una sola peticion', () async {
      final c = cache();

      final results = await Future.wait([c.read(), c.read(), c.read()]);

      expect(calls, 1);
      expect(results.toSet(), hasLength(1));
    });

    test('reusa el resultado durante el TTL y lo vuelve a pedir al '
        'vencer', () async {
      final c = cache();
      await c.read();

      clock = clock.add(invoicingModuleTtl - const Duration(seconds: 1));
      await c.read();
      expect(calls, 1);

      clock = clock.add(const Duration(seconds: 1));
      await c.read();
      expect(calls, 2);
    });

    test('el TTL es corto: 30 segundos', () {
      expect(invoicingModuleTtl, const Duration(seconds: 30));
    });

    test('un fallo no se guarda: la siguiente lectura va a la red', () async {
      answers = [const Error(NetworkFailure()), Success(invoicingModule())];
      final c = cache();

      expect(await c.read(), isA<Error<InvoicingModule>>());
      expect(await c.read(), isA<Success<InvoicingModule>>());
      expect(calls, 2);
    });

    test('una excepcion de la fuente llega como fallo', () async {
      final c = InvoicingModuleCache(() => throw StateError('boom'));

      final result = await c.read();

      expect(result, isA<Error<InvoicingModule>>());
    });

    test('invalidate descarta lo guardado', () async {
      final c = cache();
      await c.read();

      c.invalidate();
      await c.read();

      expect(calls, 2);
    });

    test('una respuesta vieja que llega tras invalidate no se reusa', () async {
      final slow = Completer<Result<InvoicingModule>>();
      var n = 0;
      final c = InvoicingModuleCache(() {
        n++;
        return n == 1 ? slow.future : Future.value(Success(invoicingModule()));
      });

      final first = c.read();
      c.invalidate();
      final second = await c.read();
      slow.complete(
        Success(invoicingModule(certificate: CertificateStatus.inProcess)),
      );
      await first;

      expect(second, isA<Success<InvoicingModule>>());
      expect(await c.read(), same(second));
      expect(n, 2);
    });
  });

  group('invoicingModuleCacheProvider', () {
    late _MockRepository repository;

    setUpAll(() => registerFallbackValue(DocumentDirection.issued));

    setUp(() {
      repository = _MockRepository();
      when(
        () => repository.module(),
      ).thenAnswer((_) async => Success(invoicingModule()));
      when(
        () => repository.documents(direction: any(named: 'direction')),
      ).thenAnswer((_) async => const Success([]));
    });

    ProviderContainer build() {
      final c = ProviderContainer(
        overrides: [
          fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
          withholdingRepositoryProvider.overrideWithValue(
            withholdingRepositoryWith(),
          ),
          sessionTaxpayerProvider.overrideWithValue(_identity),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('el inicio, el modo de firma y el certificado leen el modulo una '
        'sola vez', () async {
      final c = build();

      await Future.wait([
        c.read(invoicingHomeProvider.future),
        c.read(hasDeviceCertificateProvider.future),
        c.read(certificateModuleProvider.future),
      ]);

      verify(() => repository.module()).called(1);
    });

    test('un cambio de perfil arma una cache nueva', () async {
      final c = build();
      final before = c.read(invoicingModuleCacheProvider);

      c.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection('J-00000002-2');

      expect(c.read(invoicingModuleCacheProvider), isNot(same(before)));
    });

    test('sincronizar el certificado descarta el modulo guardado', () async {
      final c = build();
      final sub = c.listen(certificateModuleProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(certificateModuleProvider.future);
      when(() => repository.syncCertificate()).thenAnswer(
        (_) async => const Success(
          CertificateEnrollment(
            taxId: 'J000000011',
            status: CertificateEnrollmentStatus.active,
          ),
        ),
      );
      when(() => repository.module()).thenAnswer(
        (_) async => Success(invoicingModule(device: CertificateStatus.active)),
      );

      await c.read(certificateModuleProvider.notifier).sync();

      expect(
        await c.read(invoicingModuleCacheProvider).read(),
        isA<Success<InvoicingModule>>().having(
          (r) => r.value.deviceCertificateStatus,
          'estadoDispositivo',
          CertificateStatus.active,
        ),
      );
    });

    test('aunque la sincronizacion falle, el modulo guardado se '
        'descarta', () async {
      final c = build();
      final sub = c.listen(certificateModuleProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(certificateModuleProvider.future);
      when(
        () => repository.syncCertificate(),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      await c.read(certificateModuleProvider.notifier).sync();
      await c.read(invoicingModuleCacheProvider).read();

      verify(() => repository.module()).called(2);
    });

    test('el rechazo de la firma por el modo del telefono descarta el '
        'modulo guardado', () async {
      final c = build();
      final probe = Provider<void>((ref) {
        onSigningFailure(
          ref,
          const ValidationFailure(
            message: 'x',
            code: 'FIRMA_DISPOSITIVO_REQUERIDA',
          ),
        );
      });
      await c.read(invoicingModuleCacheProvider).read();

      c.read(probe);
      await c.read(invoicingModuleCacheProvider).read();

      verify(() => repository.module()).called(2);
    });

    test('otro fallo de firma no toca el modulo guardado', () async {
      final c = build();
      final probe = Provider<void>((ref) {
        onSigningFailure(
          ref,
          const ValidationFailure(message: 'x', code: 'PIN_INVALIDO'),
        );
      });
      await c.read(invoicingModuleCacheProvider).read();

      c.read(probe);
      await c.read(invoicingModuleCacheProvider).read();

      verify(() => repository.module()).called(1);
    });
  });
}
