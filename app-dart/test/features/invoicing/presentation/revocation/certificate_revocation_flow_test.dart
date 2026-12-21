import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/liveness_sdk/apacuana_sdk_certificate_revoker.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revocation_flow.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _FakeRevoker implements CertificateRevoker {
  _FakeRevoker({this.failing = const {}});

  final Set<String> failing;
  final asked = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<Result<List<RevocationReason>>> reasons(String customerId) async {
    asked.add(customerId);
    return const Success([RevocationReason(code: 3, label: 'Pérdida')]);
  }

  @override
  Future<RevocationAttempt> revoke({
    required List<String> customerIds,
    required int reasonCode,
  }) async => RevocationAttempt(
    revoked: [...customerIds.where((id) => !failing.contains(id))],
    failure: customerIds.any(failing.contains)
        ? const UnknownFailure(message: 'Apacuana no responde')
        : null,
  );
}

const _enrollment = CertificateEnrollment(
  taxId: 'V987088008',
  status: CertificateEnrollmentStatus.active,
  customerId: 'srv-1',
  device: DeviceCertificate(
    status: CertificateEnrollmentStatus.active,
    customerId: 'dev-1',
  ),
);

const _reason = RevocationReason(code: 3, label: 'Pérdida');

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    when(() => repository.requestRevocation(any())).thenAnswer(
      (_) async => const Success(_enrollment),
    );
  });

  test(
    'los motivos se leen con la sesion del registro de facturacion',
    () async {
      final revoker = _FakeRevoker();

      final result = await CertificateRevocationFlow(
        revoker: revoker,
        repository: repository,
      ).reasons(_enrollment);

      expect(result, isA<Success<List<RevocationReason>>>());
      expect(revoker.asked, ['srv-1']);
    },
  );

  test(
    'revoca los dos registros y se lo anota al core con el motivo',
    () async {
      final result = await CertificateRevocationFlow(
        revoker: _FakeRevoker(),
        repository: repository,
      ).revoke(_enrollment, _reason);

      final attempt = (result as Success<RevocationAttempt>).value;
      expect(attempt.revoked, ['srv-1', 'dev-1']);
      expect(attempt.failure, isNull);
      verify(() => repository.requestRevocation('Pérdida')).called(1);
    },
  );

  test('si uno falla, el core se entera igual y se avisa el fallo', () async {
    final result = await CertificateRevocationFlow(
      revoker: _FakeRevoker(failing: {'dev-1'}),
      repository: repository,
    ).revoke(_enrollment, _reason);

    final attempt = (result as Success<RevocationAttempt>).value;
    expect(attempt.revoked, ['srv-1']);
    expect(attempt.failure?.message, 'Apacuana no responde');
    verify(() => repository.requestRevocation('Pérdida')).called(1);
  });

  test('si fallan los dos, el core no se entera', () async {
    final result = await CertificateRevocationFlow(
      revoker: _FakeRevoker(failing: {'srv-1', 'dev-1'}),
      repository: repository,
    ).revoke(_enrollment, _reason);

    expect(result, isA<Error<RevocationAttempt>>());
    verifyNever(() => repository.requestRevocation(any()));
  });

  group('revocationReasonsFromSdk', () {
    test('lee los records de staging: id y reason', () {
      final reasons = revocationReasonsFromSdk({
        'records': [
          {'id': 0, 'reason': 'Sin Especificar'},
          {'id': 1, 'reason': 'Compromiso de Clave'},
        ],
      });

      expect(reasons.map((r) => (r.code, r.label)), [
        (0, 'Sin Especificar'),
        (1, 'Compromiso de Clave'),
      ]);
    });

    test('tambien acepta dsc o description', () {
      final reasons = revocationReasonsFromSdk({
        'records': [
          {'id': 1, 'dsc': 'Compromiso de la llave'},
          {'id': '2', 'description': 'Cambio de datos'},
          {'dsc': 'sin codigo'},
        ],
      });

      expect(reasons.map((r) => (r.code, r.label)), [
        (1, 'Compromiso de la llave'),
        (2, 'Cambio de datos'),
      ]);
    });

    test('una respuesta que no es lista da vacio', () {
      expect(revocationReasonsFromSdk('nada'), isEmpty);
      expect(revocationReasonsFromSdk(null), isEmpty);
    });
  });
}
