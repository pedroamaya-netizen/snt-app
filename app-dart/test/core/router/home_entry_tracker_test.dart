import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/router/home_entry_tracker.dart';
import 'package:seniat/core/router/routes.dart';

void main() {
  group('isEntry', () {
    test('el login, la activacion y el alta de avisos entran al Inicio', () {
      for (final from in [
        Routes.login,
        '${Routes.activate}/persona/cuenta-creada',
        Routes.notificationSetup,
      ]) {
        expect(
          HomeEntryTracker.isEntry(from: from, to: Routes.home),
          isTrue,
          reason: from,
        );
      }
    });

    test('el arranque, las rutas apiladas y otro destino no', () {
      expect(
        HomeEntryTracker.isEntry(from: Routes.splash, to: Routes.home),
        isFalse,
      );
      expect(HomeEntryTracker.isEntry(from: null, to: Routes.home), isFalse);
      expect(
        HomeEntryTracker.isEntry(from: '/documentos', to: Routes.home),
        isFalse,
      );
      expect(
        HomeEntryTracker.isEntry(from: Routes.login, to: Routes.homeProfile),
        isFalse,
      );
    });
  });

  group('homeEntryText', () {
    test('saluda a la persona por su nombre de pila', () {
      expect(
        homeEntryText(
          const TaxpayerIdentity(
            rif: 'V123456783',
            displayName: 'MARIANA SALAS',
            personhood: Personhood.natural,
          ),
        ),
        'Preparando tu inicio, Mariana',
      );
    });

    test('la empresa tiene su texto', () {
      expect(
        homeEntryText(
          const TaxpayerIdentity(
            rif: 'J313371661',
            displayName: 'EXICOL',
            personhood: Personhood.legal,
          ),
        ),
        'Preparando el inicio de la empresa',
      );
    });

    test('sin identidad, sin nombre', () {
      expect(homeEntryText(null), 'Preparando tu inicio');
    });
  });
}
