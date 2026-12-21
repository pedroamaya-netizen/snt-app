import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/analytics/analytics_providers.dart';
import 'package:seniat/core/analytics/analytics_service.dart';

class _MockFirebaseAnalytics extends Mock implements FirebaseAnalytics {}

void main() {
  late _MockFirebaseAnalytics firebase;

  setUp(() {
    firebase = _MockFirebaseAnalytics();
    when(
      () => firebase.setAnalyticsCollectionEnabled(any()),
    ).thenAnswer((_) async {});
    when(
      () => firebase.logScreenView(
        screenName: any(named: 'screenName'),
        screenClass: any(named: 'screenClass'),
      ),
    ).thenAnswer((_) async {});
  });

  group('FirebaseAnalyticsService', () {
    test('encendido: start enciende la recoleccion', () async {
      await FirebaseAnalyticsService(firebase, enabled: true).start();

      verify(() => firebase.setAnalyticsCollectionEnabled(true)).called(1);
    });

    test('apagado: start la apaga de forma explicita', () async {
      // El valor queda guardado en el telefono y gana sobre el manifest: si
      // alguna vez se encendio, un dev tiene que volver a apagarla.
      await FirebaseAnalyticsService(firebase, enabled: false).start();

      verify(() => firebase.setAnalyticsCollectionEnabled(false)).called(1);
    });

    test('encendido: registra la pantalla con su nombre como clase', () async {
      await FirebaseAnalyticsService(
        firebase,
        enabled: true,
      ).logScreen('/empresa/:rif');

      verify(
        () => firebase.logScreenView(
          screenName: '/empresa/:rif',
          screenClass: '/empresa/:rif',
        ),
      ).called(1);
    });

    test('apagado: no registra pantallas', () async {
      await FirebaseAnalyticsService(firebase, enabled: false).logScreen('/');

      verifyNever(
        () => firebase.logScreenView(
          screenName: any(named: 'screenName'),
          screenClass: any(named: 'screenClass'),
        ),
      );
    });

    test('un error de Firebase no sale del servicio', () async {
      when(
        () => firebase.setAnalyticsCollectionEnabled(any()),
      ).thenThrow(Exception('sin Google Play Services'));
      when(
        () => firebase.logScreenView(
          screenName: any(named: 'screenName'),
          screenClass: any(named: 'screenClass'),
        ),
      ).thenThrow(Exception('canal cerrado'));
      final service = FirebaseAnalyticsService(firebase, enabled: true);

      await expectLater(service.start(), completes);
      await expectLater(service.logScreen('/'), completes);
    });
  });

  test('sin Firebase inicializado, el provider da el servicio apagado', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(analyticsServiceProvider),
      isA<DisabledAnalyticsService>(),
    );
  });
}
