import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';

FaceVerification _verificacion(String status, String result) =>
    FaceVerification(
      code: 'abc',
      status: FaceVerificationStatus.fromName(status),
      result: FaceVerificationResult.fromName(result),
      rawStatus: status,
      rawResult: result,
    );

void main() {
  group('FaceVerificationStatus', () {
    test('reconoce los tres estados del proveedor', () {
      expect(
        FaceVerificationStatus.fromName('Created'),
        FaceVerificationStatus.created,
      );
      expect(
        FaceVerificationStatus.fromName('InProgress'),
        FaceVerificationStatus.inProgress,
      );
      expect(
        FaceVerificationStatus.fromName('Closed'),
        FaceVerificationStatus.closed,
      );
    });

    test('tolera otro formato del mismo valor', () {
      // El proveedor los escribe en PascalCase; nada garantiza que otro
      // ambiente no los mande como `IN_PROGRESS` o en minusculas.
      for (final variante in ['IN_PROGRESS', 'in progress', 'inprogress']) {
        expect(
          FaceVerificationStatus.fromName(variante),
          FaceVerificationStatus.inProgress,
          reason: variante,
        );
      }
    });

    test('lo que no reconoce cae en unknown', () {
      expect(
        FaceVerificationStatus.fromName('Algo'),
        FaceVerificationStatus.unknown,
      );
      expect(
        FaceVerificationStatus.fromName(null),
        FaceVerificationStatus.unknown,
      );
    });
  });

  group('FaceVerificationResult', () {
    test('reconoce los cinco resultados del proveedor', () {
      expect(
        FaceVerificationResult.fromName('Verified'),
        FaceVerificationResult.verified,
      );
      expect(
        FaceVerificationResult.fromName('NotVerified'),
        FaceVerificationResult.notVerified,
      );
      expect(
        FaceVerificationResult.fromName('PersonNotFound'),
        FaceVerificationResult.personNotFound,
      );
      expect(
        FaceVerificationResult.fromName('PoorQuality'),
        FaceVerificationResult.poorQuality,
      );
      expect(
        FaceVerificationResult.fromName('NotVerifiable'),
        FaceVerificationResult.notVerifiable,
      );
    });

    test('el result del 409 de auth-service tambien se lee', () {
      // POOR_QUALITY / NOT_VERIFIABLE, en mayusculas con guion bajo: lo que
      // trae el 409 de identidad desde el 2026-11-15. Con la transaccion
      // abierta, la captura ofrece repetir enseguida.
      expect(
        _verificacion('InProgress', 'POOR_QUALITY').allowsAnotherCapture,
        isTrue,
      );
      expect(
        _verificacion('InProgress', 'NOT_VERIFIABLE').allowsAnotherCapture,
        isTrue,
      );
    });

    test('sin resultado todavia es `none`, no `unknown`', () {
      // La distincion importa: `none` significa "segui consultando" y
      // `unknown` significa "el backend dijo algo que no entiendo".
      expect(
        FaceVerificationResult.fromName(null),
        FaceVerificationResult.none,
      );
      expect(FaceVerificationResult.fromName(''), FaceVerificationResult.none);
    });

    test('solo dos resultados permiten repetir la captura', () {
      expect(FaceVerificationResult.poorQuality.allowsAnotherCapture, isTrue);
      expect(FaceVerificationResult.notVerifiable.allowsAnotherCapture, isTrue);
      expect(FaceVerificationResult.notVerified.allowsAnotherCapture, isFalse);
      expect(
        FaceVerificationResult.personNotFound.allowsAnotherCapture,
        isFalse,
      );
    });
  });

  group('FaceVerification', () {
    test('Closed + Verified es la unica combinacion que deja pasar', () {
      expect(_verificacion('Closed', 'Verified').isApproved, isTrue);
    });

    test('Verified sobre una transaccion abierta NO deja pasar', () {
      // Seria una contradiccion del backend, y ante una contradiccion en una
      // verificacion de identidad no se deja pasar.
      expect(_verificacion('InProgress', 'Verified').isApproved, isFalse);
    });

    test('los desenlaces negativos no dejan pasar ni piden repetir', () {
      for (final resultado in ['NotVerified', 'PersonNotFound']) {
        final v = _verificacion('Closed', resultado);
        expect(v.isApproved, isFalse, reason: resultado);
        expect(v.isPending, isFalse, reason: resultado);
        expect(v.allowsAnotherCapture, isFalse, reason: resultado);
      }
    });

    test('sin resultado sobre una transaccion abierta hay que insistir', () {
      expect(_verificacion('Created', '').isPending, isTrue);
      expect(_verificacion('InProgress', '').isPending, isTrue);
    });

    test('PoorQuality y NotVerifiable piden otra captura', () {
      for (final resultado in ['PoorQuality', 'NotVerifiable']) {
        final v = _verificacion('InProgress', resultado);
        expect(v.allowsAnotherCapture, isTrue, reason: resultado);
        expect(v.isApproved, isFalse, reason: resultado);
      }
    });

    test('un estado desconocido nunca es aprobado', () {
      expect(_verificacion('Algo', 'Verified').isApproved, isFalse);
      expect(_verificacion('Closed', 'AlgoNuevo').isApproved, isFalse);
    });

    test('el toString no expone el codigo', () {
      expect(
        _verificacion('Closed', 'Verified').toString(),
        isNot(contains('abc')),
      );
    });
  });
}
