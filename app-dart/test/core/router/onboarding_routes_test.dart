import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';

/// Cada ruta del wizard, con el camino ya resuelto.
///
/// Se arma con `pathFor` —la unica forma admitida de construir una URL del
/// flujo— para que el test recorra lo mismo que recorre la app.
List<String> _wizardPathsFor(AccountSituation situation) => [
  OnboardingRoutes.liveness,
  OnboardingRoutes.livenessCapture,
  OnboardingRoutes.email,
  OnboardingRoutes.emailOtp,
  OnboardingRoutes.phone,
  OnboardingRoutes.phoneOtp,
  OnboardingRoutes.addressForm,
  OnboardingRoutes.review,
  OnboardingRoutes.biometrics,
  OnboardingRoutes.done,
].map((pattern) => OnboardingRoutes.pathFor(pattern, situation)).toList();

void main() {
  group('resolución de rutas del wizard', () {
    test('pathFor no deja ningún parámetro sin resolver', () {
      // Es la invariante que se rompio en produccion: una ruta con `:situation`
      // literal igual matchea el patron, y el parametro toma el valor
      // ":situation". El flujo sigue andando pero por el camino equivocado, que
      // es el peor modo de fallar.
      for (final situation in AccountSituation.values) {
        for (final path in _wizardPathsFor(situation)) {
          expect(
            path,
            isNot(contains(':')),
            reason: '$path quedó con un parámetro sin resolver',
          );
        }
      }
    });

    test('cada ruta resuelta lleva el segmento de su camino', () {
      for (final situation in AccountSituation.values) {
        for (final path in _wizardPathsFor(situation)) {
          expect(
            path,
            startsWith('/activate/natural/${situation.urlSegment}/'),
          );
        }
      }
    });

    test('livenessResultPath resuelve camino y desenlace a la vez', () {
      expect(
        OnboardingRoutes.livenessResultPath(
          AccountSituation.newUser,
          LivenessOutcome.success,
        ),
        '/activate/natural/new/liveness/result/success',
      );
      expect(
        OnboardingRoutes.livenessResultPath(
          AccountSituation.existingUser,
          LivenessOutcome.unavailable,
        ),
        '/activate/natural/existing/liveness/result/unavailable',
      );
    });
  });

  group('el camino sobrevive a todo el wizard', () {
    /// Recorre las rutas con el router real y devuelve la situación que cada
    /// pantalla vería en su parámetro.
    Future<List<AccountSituation>> walk(
      WidgetTester tester,
      AccountSituation situation,
    ) async {
      final seen = <AccountSituation>[];

      final router = GoRouter(
        initialLocation: OnboardingRoutes.pathFor(
          OnboardingRoutes.liveness,
          situation,
        ),
        routes: [
          // Se re-declaran los mismos patrones con un builder de prueba: lo que
          // se verifica es el ruteo, no las pantallas.
          for (final pattern in const [
            OnboardingRoutes.liveness,
            OnboardingRoutes.livenessResult,
            OnboardingRoutes.email,
            OnboardingRoutes.addressForm,
            OnboardingRoutes.review,
            OnboardingRoutes.credentials,
            OnboardingRoutes.biometrics,
          ])
            GoRoute(
              path: pattern,
              builder: (context, state) {
                seen.add(
                  AccountSituation.fromUrlSegment(
                    state.pathParameters['situation'],
                  ),
                );
                return const Scaffold(body: SizedBox.shrink());
              },
            ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      // El punto exacto donde se perdia el camino: el salto desde la captura
      // al resultado de la prueba de vida.
      unawaited(
        router.pushReplacement(
          OnboardingRoutes.livenessResultPath(
            situation,
            LivenessOutcome.success,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final pattern in const [
        OnboardingRoutes.email,
        OnboardingRoutes.addressForm,
        OnboardingRoutes.review,
      ]) {
        // unawaited: el Future de `push` completa cuando la ruta se **cierra**,
        // no cuando se abre. Esperarlo aca cuelga el test hasta el timeout.
        unawaited(router.push(OnboardingRoutes.pathFor(pattern, situation)));
        await tester.pumpAndSettle();
      }

      return seen;
    }

    testWidgets('"soy nuevo" sigue siendo "soy nuevo" después de SAIME', (
      tester,
    ) async {
      final seen = await walk(tester, AccountSituation.newUser);

      expect(seen, isNotEmpty);
      expect(
        seen,
        everyElement(AccountSituation.newUser),
        reason: 'el flujo se pasó al camino del usuario existente',
      );
    });

    testWidgets('"ya tengo usuario" tampoco cambia de camino', (tester) async {
      final seen = await walk(tester, AccountSituation.existingUser);

      expect(seen, isNotEmpty);
      expect(seen, everyElement(AccountSituation.existingUser));
    });
  });
}
