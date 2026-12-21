import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

const _option = CatalogOption(code: '01', label: 'UNO');

const _completeAddress = FiscalAddress(
  state: _option,
  municipality: _option,
  parish: _option,
  city: _option,
  postalZone: _option,
  sectorType: _option,
  sectorName: 'LA ALEGRIA',
  roadType: _option,
  roadName: 'AVENIDA BOLIVAR NORTE',
  buildingType: _option,
  buildingName: 'TORRE PRUEBA',
  premisesType: CatalogOption.premisesNotApplicable,
);

final NewCompanyApplication _complete = NewCompanyApplication(
  rif: 'J456789004',
  legalName: 'PRUEBA CAMBIO DE NOMBRE',
  email: 'contacto@pruebacambio.com',
  societyType: _option,
  companyClass: _option,
  registryOffice: const CatalogOption(code: '331', label: 'MERCANTIL'),
  registryNumber: '65',
  registryVolume: '53',
  registryFolio: '12',
  registryProtocol: 'PRIMERO',
  incorporationDate: DateTime(2026, 10, 5),
  address: _completeAddress,
  activity: const CatalogOption(code: '6201', label: 'PROGRAMACION'),
  activityIdentification: 'EMPRESA DE DESARROLLO DE SOFTWARE',
  mainActivity: 'PROGRAMACION INFORMATICA',
  sector: CompanySector.privateSector,
);

void main() {
  group('NewCompanyApplication.isComplete', () {
    test('con todos los obligatorios esta completa', () {
      expect(_complete.isComplete, isTrue);
    });

    test('el nombre comercial vacio no la deja incompleta', () {
      expect(_complete.copyWith(tradeName: '').isComplete, isTrue);
    });

    final missing = <String, NewCompanyApplication>{
      'rif': _complete.copyWith(rif: ' '),
      'razon social': _complete.copyWith(legalName: ''),
      'correo': _complete.copyWith(email: ''),
      'tipo de sociedad': _complete.copyWith(societyType: null),
      'clase de empresa': _complete.copyWith(companyClass: null),
      'oficina de registro': _complete.copyWith(registryOffice: null),
      'numero': _complete.copyWith(registryNumber: ''),
      'tomo': _complete.copyWith(registryVolume: ''),
      'folio': _complete.copyWith(registryFolio: ''),
      'protocolo': _complete.copyWith(registryProtocol: ''),
      'fecha de constitucion': _complete.copyWith(incorporationDate: null),
      'direccion': _complete.copyWith(address: const FiscalAddress()),
      'actividad': _complete.copyWith(activity: null),
      'identificacion': _complete.copyWith(activityIdentification: ''),
      'actividad principal': _complete.copyWith(mainActivity: ''),
      'sector': _complete.copyWith(sector: null),
    };
    for (final MapEntry(:key, :value) in missing.entries) {
      test('sin $key esta incompleta', () {
        expect(value.isComplete, isFalse);
      });
    }
  });

  group('isExpiredLegalSession', () {
    const expired =
        'La identificación de la empresa no es válida o ya venció. '
        'Comience de nuevo.';

    test('reconoce el 400 del token vencido', () {
      expect(
        isExpiredLegalSession(const ValidationFailure(message: expired)),
        isTrue,
      );
    });

    test('reconoce el 404 del estado de la inscripcion', () {
      expect(
        isExpiredLegalSession(const NotFoundFailure(message: expired)),
        isTrue,
      );
    });

    test('no confunde otro 400', () {
      expect(
        isExpiredLegalSession(
          const ValidationFailure(message: 'Cédula no encontrada.'),
        ),
        isFalse,
      );
    });
  });
}
