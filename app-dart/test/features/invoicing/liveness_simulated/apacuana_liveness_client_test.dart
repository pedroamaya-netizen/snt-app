import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/apacuana_liveness_client.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';

class _MockDio extends Mock implements Dio {}

Response<Map<String, dynamic>> _ok(Map<String, dynamic> data) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(),
);

/// Error de Apacuana `{success:false, msg, code}`, como lo deja el
/// `ErrorInterceptor`.
DioException _apacuana(int status, String code, String msg) {
  final e = DioException(
    requestOptions: RequestOptions(),
    type: DioExceptionType.badResponse,
    response: Response(
      statusCode: status,
      requestOptions: RequestOptions(),
      data: {'success': false, 'msg': msg, 'code': code},
    ),
  );
  return e.copyWith(error: failureFrom(e));
}

void main() {
  late _MockDio dio;
  late ApacuanaLivenessClient client;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    dio = _MockDio();
    client = ApacuanaLivenessClient(dio, verificationId: 'v-local');
  });

  void answer(String path, Object Function() reply) =>
      when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async {
        final r = reply();
        if (r is DioException) throw r;
        return r as Response<Map<String, dynamic>>;
      });

  test(
    'openSession: register/init y faceliveness/create con el Bearer',
    () async {
      answer('/services/api/register/init', () => _ok({'sessionid': 'sdk-tk'}));
      answer(
        '/services/api/faceliveness/create',
        () => _ok({'sessionid': 'ses-1'}),
      );

      final r = await client.openSession('cust-1');

      expect(
        r,
        isA<Success<String>>().having((s) => s.value, 'value', 'ses-1'),
      );
      final init = verify(
        () => dio.post<Map<String, dynamic>>(
          '/services/api/register/init',
          data: captureAny(named: 'data'),
          options: any(named: 'options'),
        ),
      ).captured.single;
      expect(init, {'verificationid': 'v-local', 'customerid': 'cust-1'});
      final options =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  '/services/api/faceliveness/create',
                  data: any(named: 'data'),
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.headers?['Authorization'], 'Bearer sdk-tk');
    },
  );

  test('openSession: el msg de Apacuana llega como mensaje', () async {
    answer(
      '/services/api/register/init',
      () => _apacuana(404, 'NOT_FOUND', 'El registro no existe'),
    );
    final r = await client.openSession('x');
    expect(
      r,
      isA<Error<String>>().having(
        (e) => e.failure.message,
        'message',
        'El registro no existe',
      ),
    );
  });

  test('upload: frames JPEG y retos como JSON', () async {
    answer('/mock/amplify/liveness/ses-1', () => _ok({'success': true}));
    final r = await client.upload(
      'ses-1',
      [
        Uint8List.fromList([0xff, 0xd8, 1]),
        Uint8List.fromList([0xff, 0xd8, 2]),
      ],
      const [
        ChallengeResult(
          challenge: LivenessChallenge.front,
          passed: true,
          elapsed: Duration(milliseconds: 700),
        ),
      ],
    );
    expect(r, isA<Success<void>>());
    final form =
        verify(
              () => dio.post<Map<String, dynamic>>(
                '/mock/amplify/liveness/ses-1',
                data: captureAny(named: 'data'),
                options: any(named: 'options'),
              ),
            ).captured.single
            as FormData;
    expect(form.files.map((f) => f.key), ['frame1', 'frame2']);
    expect(
      form.files.every((f) => f.value.contentType?.mimeType == 'image/jpeg'),
      isTrue,
    );
    final retos = form.fields.singleWhere((f) => f.key == 'retos').value;
    expect(jsonDecode(retos), [
      {'reto': 'FRENTE', 'superado': true, 'ms': 700},
    ]);
  });

  group('validate traduce los estados del SDK', () {
    const path = '/services/api/faceliveness/validate';

    Future<Result<LivenessValidation>> run(Object Function() reply) {
      answer(path, reply);
      return client.validate('ses-1');
    }

    test('200 verified', () async {
      expect(
        await run(() => _ok({'success': true})),
        isA<Success<LivenessValidation>>().having(
          (s) => s.value,
          'value',
          LivenessValidation.verified,
        ),
      );
    });

    for (final (status, code, expected) in [
      (402, 'WAITING_FOR_SCAN', LivenessValidation.waitingForScan),
      (406, 'PROCESSING', LivenessValidation.processing),
      (403, 'LIVENESS_REJECTED', LivenessValidation.rejected),
      (408, 'SESSION_EXPIRED', LivenessValidation.expired),
    ]) {
      test('$status $code', () async {
        expect(
          await run(() => _apacuana(status, code, 'x')),
          isA<Success<LivenessValidation>>().having(
            (s) => s.value,
            'value',
            expected,
          ),
        );
      });
    }

    test('otro error es un fallo', () async {
      expect(
        await run(() => _apacuana(401, 'UNAUTHORIZED', 'Secret key inválida')),
        isA<Error<LivenessValidation>>().having(
          (e) => e.failure,
          'failure',
          isA<UnknownFailure>(),
        ),
      );
    });
  });
}
