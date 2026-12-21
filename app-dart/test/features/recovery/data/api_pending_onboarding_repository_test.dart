import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/data/api_pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

class _MockApi extends Mock implements ReactivationApi {}

DioException _response(int status, String message, {String? code}) {
  final options = RequestOptions(path: '/api/onboarding/process/pending');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message, 'status': status, 'code': ?code},
    ),
  );
}

Matcher _rejected(RecoveryRejection reason) =>
    isA<RecoveryRejected<Object?>>().having((r) => r.reason, 'reason', reason);

/// Texto del 403 de `messages.properties` (backend `8c9c4e8d`).
const _notEligible =
    'Esta sesión no puede completar la inscripción. Inicie sesión con la '
    'cuenta personal del titular.';

void main() {
  late _MockApi api;
  late ApiPendingOnboardingRepository repository;

  setUpAll(() {
    registerFallbackValue(const ProcessTokenRequestDto(sessionToken: 't'));
    registerFallbackValue(Options());
  });

  setUp(() {
    api = _MockApi();
    repository = ApiPendingOnboardingRepository(api);
  });

  group('open', () {
    test('abre con la sesion, con el cuerpo vacio, y devuelve el '
        'ticket', () async {
      when(() => api.openPending(any())).thenAnswer(
        (_) async => const OpenProcessDto(
          sessionToken: 'process-1',
          referenceCode: 'N-ref-1',
        ),
      );

      final reply = await repository.open();

      final ticket = (reply as RecoveryOk<ReactivationTicket>).value;
      expect(ticket.sessionToken, 'process-1');
      expect(ticket.referenceCode, 'N-ref-1');
      verify(() => api.openPending(const {})).called(1);
    });

    test('el 403 de una sesion que no es la del titular es cannotStart con '
        'el texto del servidor', () async {
      when(() => api.openPending(any())).thenThrow(
        _response(403, _notEligible, code: 'ONBOARDING_PENDING_NOT_ELIGIBLE'),
      );

      final reply = await repository.open();

      expect(reply, _rejected(RecoveryRejection.cannotStart));
      expect((reply as RecoveryRejected).message, _notEligible);
    });
  });

  group('complete', () {
    test('cierra sin clave y devuelve la sesion nueva', () async {
      when(
        () => api.completePending(any(), any()),
      ).thenAnswer((_) async => const CompleteProcessDto(token: 'jwt-nuevo'));

      final reply = await repository.complete('process-1');

      expect(
        (reply as RecoveryOk<AuthTokens?>).value?.accessToken,
        'jwt-nuevo',
      );
      final captured = verify(
        () => api.completePending(captureAny(), captureAny()),
      ).captured;
      expect(
        (captured.first as ProcessTokenRequestDto).sessionToken,
        'process-1',
      );
      expect(
        (captured.last as Options).receiveTimeout,
        ApiPendingOnboardingRepository.completionTimeout,
      );
    });

    test('el 500 de onboarding completo sin sesion nueva no es un error: '
        'sigue con la del login', () async {
      when(() => api.completePending(any(), any())).thenThrow(
        _response(
          500,
          'Su inscripción se completó, pero no pudimos renovar su sesión.',
          code: ApiPendingOnboardingRepository.completedWithoutSessionCode,
        ),
      );

      final reply = await repository.complete('process-1');

      expect(reply, isA<RecoveryOk<AuthTokens?>>());
      expect((reply as RecoveryOk<AuthTokens?>).value, isNull);
    });

    test('sin los dos contactos confirmados es contactsPending', () async {
      when(() => api.completePending(any(), any())).thenThrow(
        _response(
          409,
          'Confirme su correo y su teléfono antes de crear su clave.',
          code: 'ONBOARDING_PROCESS_CONTACTS_PENDING',
        ),
      );

      final reply = await repository.complete('process-1');

      expect(reply, _rejected(RecoveryRejection.contactsPending));
    });

    test('sin respuesta a tiempo es outcomeUncertain', () async {
      final options = RequestOptions(path: '/x');
      when(() => api.completePending(any(), any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );

      final reply = await repository.complete('process-1');

      expect(reply, _rejected(RecoveryRejection.outcomeUncertain));
    });
  });
}
