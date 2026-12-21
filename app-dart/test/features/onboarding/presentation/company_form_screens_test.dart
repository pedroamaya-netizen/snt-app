import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_form_screens.dart';

import '../../../support/catalog_select.dart';
import '../../../support/fake_company_catalogs.dart';

const _option = CatalogOption(code: '01', label: 'UNO');

const _address = FiscalAddress(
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

final NewCompanyApplication _fromSaren = NewCompanyApplication(
  rif: 'J500733780',
  legalName: 'SOLUCIONES TECH MEG 2627',
  registryNumber: '11',
  registryVolume: '2',
  incorporationDate: DateTime(2021, 1, 15),
);

final NewCompanyApplication _complete = _fromSaren.copyWith(
  email: 'empresa@correo.test',
  societyType: const CatalogOption(code: '01', label: 'COMPAÑIA ANONIMA'),
  companyClass: const CatalogOption(code: '1', label: 'PRIVADA'),
  registryOffice: const CatalogOption(code: '331', label: 'MERCANTIL'),
  registryFolio: '12',
  registryProtocol: 'PRIMERO',
  address: _address,
  activity: const CatalogOption(code: '6010', label: 'DIFUSION DE RADIO'),
  activityIdentification: 'EMISORA',
  mainActivity: 'RADIO',
  sector: CompanySector.privateSector,
);

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: screen));
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String fieldKey, String label) =>
    chooseCatalogOption(tester, fieldKey, label);

AppButton _button(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(Key(key)));

void main() {
  group('CompanyDataScreen', () {
    testWidgets('precarga lo de SAREN y la oficina arranca vacia', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyDataScreen(
          process: companyActivationProcess.at(2),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      expect(find.text('SOLUCIONES TECH MEG 2627'), findsOneWidget);
      expect(find.text('11'), findsOneWidget);
      expect(find.text('15/01/2021'), findsOneWidget);
      expect(find.text('MERCANTIL PRIMERO DE CARABOBO'), findsNothing);
      expect(_button(tester, 'company_data_next').onPressed, isNull);
    });

    testWidgets('con todo lo obligatorio sigue con los datos', (tester) async {
      NewCompanyApplication? next;
      await _pump(
        tester,
        CompanyDataScreen(
          process: companyActivationProcess.at(2),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (value) => next = value,
        ),
      );

      await tester.enterText(
        find.byKey(const Key('company_data_email')),
        'empresa@correo.test',
      );
      await _pick(tester, 'company_data_society', 'COMPAÑIA ANONIMA');
      await _pick(tester, 'company_data_class', 'PRIVADA');
      await _pick(
        tester,
        'company_data_office',
        'MERCANTIL PRIMERO DE CARABOBO',
      );
      await tester.enterText(find.byKey(const Key('company_data_folio')), '12');
      await tester.enterText(
        find.byKey(const Key('company_data_protocol')),
        'PRIMERO',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('company_data_next')));
      await tester.tap(find.byKey(const Key('company_data_next')));
      await tester.pump();

      expect(next?.email, 'empresa@correo.test');
      expect(next?.registryOffice?.code, '331');
      expect(next?.registryFolio, '12');
      expect(next?.legalName, 'SOLUCIONES TECH MEG 2627');
    });

    testWidgets('datos de la empresa: paso 2 de 5', (tester) async {
      await _pump(
        tester,
        CompanyDataScreen(
          process: companyActivationProcess.at(2),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      expect(find.text('Paso 2 de 5'), findsOneWidget);
      expect(find.text('Datos de la empresa'), findsOneWidget);
    });
  });

  group('CompanyActivityScreen', () {
    Future<void> pickUpToClass(WidgetTester tester, String classLabel) async {
      await _pick(
        tester,
        'company_activity_group',
        'INFORMACION Y COMUNICACIONES',
      );
      await _pick(
        tester,
        'company_activity_division',
        'PROGRAMACION Y TRANSMISION',
      );
      await _pick(tester, 'company_activity_class', classLabel);
    }

    testWidgets('una clase terminal no pide actividad', (tester) async {
      await _pump(
        tester,
        CompanyActivityScreen(
          process: companyActivationProcess.at(4),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      await pickUpToClass(tester, 'DIFUSION DE RADIO');

      expect(find.byKey(const Key('company_activity_activity')), findsNothing);
    });

    testWidgets('una clase que no es terminal pide la actividad', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyActivityScreen(
          process: companyActivationProcess.at(4),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      await pickUpToClass(tester, 'DIFUSION DE TELEVISION');

      expect(
        find.byKey(const Key('company_activity_activity')),
        findsOneWidget,
      );
    });

    testWidgets('la identificacion admite hasta 160 caracteres', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyActivityScreen(
          process: companyActivationProcess.at(4),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      await tester.enterText(
        find.byKey(const Key('company_activity_identification')),
        'A' * 161,
      );
      await tester.pump();

      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('company_activity_identification')),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, hasLength(160));
    });

    testWidgets('envia el CIIU del nodo terminal y el sector', (tester) async {
      NewCompanyApplication? next;
      await _pump(
        tester,
        CompanyActivityScreen(
          process: companyActivationProcess.at(4),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (value) => next = value,
        ),
      );

      await pickUpToClass(tester, 'DIFUSION DE RADIO');
      await tester.enterText(
        find.byKey(const Key('company_activity_identification')),
        'Emisora',
      );
      await tester.enterText(
        find.byKey(const Key('company_activity_main')),
        'Radio',
      );
      await tester.ensureVisible(
        find.byKey(const Key('company_activity_sector_privado')),
      );
      await tester.tap(
        find.byKey(const Key('company_activity_sector_privado')),
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_activity_next')),
      );
      await tester.tap(find.byKey(const Key('company_activity_next')));
      await tester.pump();

      expect(next?.activity?.code, '6010');
      expect(next?.activityIdentification, 'Emisora');
      expect(next?.sector, CompanySector.privateSector);
    });

    testWidgets('actividad economica: paso 4 de 5', (tester) async {
      await _pump(
        tester,
        CompanyActivityScreen(
          process: companyActivationProcess.at(4),
          application: _fromSaren,
          catalogs: FakeCompanyCatalogs(),
          onNext: (_) {},
        ),
      );

      expect(find.text('Paso 4 de 5'), findsOneWidget);
      expect(find.text('Actividad económica'), findsOneWidget);
    });
  });

  group('CompanySummaryScreen', () {
    Widget summary(
      NewCompanyApplication application, {
      VoidCallback? onSubmit,
      String? errorMessage,
    }) => CompanySummaryScreen(
      process: companyActivationProcess.at(5),
      activatedBy: 'PEDRO PÉREZ',
      people: const [
        AuthorizedPerson(
          id: 'p-1',
          fullName: 'MARIA GOMEZ',
          role: 'Accionista',
          source: AuthorizedPersonSource.saren,
          idNumber: '12345678',
        ),
        AuthorizedPerson(
          id: 'p-2',
          fullName: 'LUIS RUIZ',
          role: '',
          source: AuthorizedPersonSource.saren,
          idNumber: '2',
        ),
        AuthorizedPerson(
          id: 'p-3',
          fullName: '',
          role: 'Sin nombre',
          source: AuthorizedPersonSource.saren,
          idNumber: '3',
        ),
      ],
      application: application,
      onEditData: () {},
      onEditAddress: () {},
      onEditActivity: () {},
      onSubmit: onSubmit ?? () {},
      errorMessage: errorMessage,
    );

    testWidgets('sin sector no deja inscribir', (tester) async {
      await _pump(tester, summary(_complete.copyWith(sector: null)));

      expect(_button(tester, 'company_summary_submit').onPressed, isNull);
    });

    testWidgets('completa muestra los textos y deja inscribir', (
      tester,
    ) async {
      var submitted = 0;
      await _pump(tester, summary(_complete, onSubmit: () => submitted++));

      expect(find.text('COMPAÑIA ANONIMA'), findsOneWidget);
      expect(find.text('Confirmar y activar empresa'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('company_summary_submit')),
      );
      await tester.tap(find.byKey(const Key('company_summary_submit')));
      expect(submitted, 1);
    });

    testWidgets('usa los textos del prototipo, sin recaudos', (tester) async {
      await _pump(tester, summary(_complete));

      expect(find.text('Paso 5 de 5'), findsOneWidget);
      expect(find.text('Resumen de activación'), findsOneWidget);
      expect(find.text('Revisa antes de confirmar.'), findsOneWidget);
      expect(find.text('Empresa'), findsOneWidget);
      expect(find.text('Personas'), findsOneWidget);
      expect(find.text('Activador'), findsOneWidget);
      expect(find.text('PEDRO PÉREZ'), findsOneWidget);
      expect(find.text('Accionista'), findsOneWidget);
      expect(find.text('MARIA GOMEZ'), findsOneWidget);
      expect(find.text('Persona'), findsOneWidget);
      expect(find.text('Sin nombre'), findsNothing);
      expect(find.text('Consentimientos'), findsOneWidget);
      expect(
        find.text('Uso de datos, trazabilidad y expediente SENIAT'),
        findsOneWidget,
      );
      expect(find.text('Recaudos'), findsNothing);
    });

    testWidgets('conserva Editar por seccion', (tester) async {
      await _pump(tester, summary(_complete));

      for (final key in const [
        'company_summary_edit_data',
        'company_summary_edit_address',
        'company_summary_edit_activity',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget);
      }
    });

    testWidgets('muestra el motivo de un rechazo', (tester) async {
      await _pump(
        tester,
        summary(
          _complete,
          errorMessage:
              'Ha ocurrido un problema al intentar registrar la empresa en '
              'SENIAT.',
        ),
      );

      expect(
        find.text(
          'Ha ocurrido un problema al intentar registrar la empresa en '
          'SENIAT.',
        ),
        findsOneWidget,
      );
    });
  });
}
