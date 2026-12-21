import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/recovery/data/account_recovery_api.dart';
import 'package:seniat/features/recovery/data/dtos/account_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/simulated_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

class _MockApi extends Mock implements AccountRecoveryApi {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const PersonLookupRequestDto(
        identificationCode: 'CI',
        identificationSerial: 'V-1',
      ),
    );
  });

  late _MockApi api;
  late SimulatedAccountRecoveryRepository repository;

  setUp(() {
    api = _MockApi();
    repository = SimulatedAccountRecoveryRepository(
      api: api,
      delay: Duration.zero,
    );
  });

  void stubLookup(PersonLookupDto lookup) =>
      when(() => api.lookup(any())).thenAnswer((_) async => lookup);

  group('personFor', () {
    test('toma el nombre y el RIF reales, sin separadores', () async {
      stubLookup(
        const PersonLookupDto(
          registered: true,
          verified: true,
          taxpayer: LookedUpTaxpayerDto(
            givenName: 'ANA MARIA',
            surname: 'PEREZ',
            rif: 'V-12345678-3',
          ),
        ),
      );

      final reply = await repository.personFor(
        'V-12345678',
        verifiedBySaime: true,
      );

      final person = (reply as RecoveryOk<RecoveredPerson?>).value!;
      expect(person.fullName, 'ANA MARIA PEREZ');
      expect(person.firstName, 'ANA');
      expect(person.rif, 'V123456783');
      final body =
          verify(() => api.lookup(captureAny())).captured.single
              as PersonLookupRequestDto;
      expect(body.toJson(), {
        'identificationCode': 'CI',
        'identificationSerial': 'V-12345678',
      });
    });

    test('sin fila en el padron no hay cuenta', () async {
      stubLookup(const PersonLookupDto(verified: true));

      final reply = await repository.personFor(
        'V-12345678',
        verifiedBySaime: true,
      );

      expect((reply as RecoveryOk<RecoveredPerson?>).value, isNull);
    });

    test('si el servidor no ve la verificacion, falla y no inventa', () async {
      stubLookup(const PersonLookupDto(registered: true));

      final reply = await repository.personFor(
        'V-12345678',
        verifiedBySaime: true,
      );

      expect(reply, isA<RecoveryFailed<RecoveredPerson?>>());
    });

    test('un error de red se queda en un fallo', () async {
      when(() => api.lookup(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
      );

      final reply = await repository.personFor(
        'V-12345678',
        verifiedBySaime: true,
      );

      expect(reply, isA<RecoveryFailed<RecoveredPerson?>>());
    });

    test('el atajo del simulador usa la persona de demo y no llama', () async {
      final reply = await repository.personFor(
        'V-12345678',
        verifiedBySaime: false,
      );

      expect(
        (reply as RecoveryOk<RecoveredPerson?>).value,
        SimulatedAccountRecoveryRepository.demoPerson,
      );
      verifyNever(() => api.lookup(any()));
    });
  });

  test('solo acepta el codigo de demo', () async {
    final good = await repository.verifyCode(
      channel: RecoveryChannel.email,
      code: SimulatedAccountRecoveryRepository.demoCode,
    );
    final bad = await repository.verifyCode(
      channel: RecoveryChannel.email,
      code: '000000',
    );

    expect(good, isA<RecoveryOk<void>>());
    expect(
      (bad as RecoveryRejected<void>).message,
      SimulatedAccountRecoveryRepository.wrongCodeMessage,
    );
  });
}
