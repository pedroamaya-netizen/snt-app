import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/credentials/data/credentials_repository_impl.dart';
import 'package:seniat/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

import '../../../support/fake_address_catalogs.dart';
import '../../../support/taxpayer_fixtures.dart';

const _repository = DemoCredentialsRepository(latency: Duration.zero);
const _company = CompanyProfileSelection(
  DemoCredentialsRepository.knownCompanyRif,
);

class _MockSource extends Mock implements TaxpayerProfileSource {}

const _naturalIdentity = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
);

const _specialIdentity = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
);

void main() {
  group('comprobante de RIF', () {
    late _MockSource source;

    CredentialsRepositoryImpl repo(
      TaxpayerIdentity? identity, {
      AddressCatalogRepository? catalogs,
    }) => CredentialsRepositoryImpl(
      source: source,
      identity: identity,
      catalogs: catalogs,
    );

    setUp(() => source = _MockSource());

    test('sin identidad, error y no la demo', () async {
      final repo = CredentialsRepositoryImpl(source: source, identity: null);

      expect(
        (await repo.taxIdReceipt(const PersonalProfile()))
            .failureOrNull
            ?.message,
        sessionTaxpayerUnavailableMessage,
      );
    });

    test('demo personal: persona natural, se puede actualizar', () async {
      final receipt = (await _repository.taxIdReceipt(
        const PersonalProfile(),
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.natural);
      expect(receipt.canUpdate, isTrue);
      expect(receipt.nationalId, isNotNull);
    });

    test('demo de empresa vinculada: no se puede actualizar', () async {
      final receipt = (await _repository.taxIdReceipt(
        _company,
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.legal);
      expect(receipt.canUpdate, isFalse);
      expect(receipt.vatClass, isNull);
    });

    test('persona natural real: lo que trae el padron y nada mas', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.natural);
      expect(receipt.holderName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(receipt.taxId, 'V000000019');
      expect(receipt.nationalId, 'V00000001');
      expect(receipt.issuedAt, '16/03/2024');
      expect(receipt.fiscalYearEnd, '31/Diciembre');
      expect(receipt.canUpdate, isTrue);
      // Lo que el padron no trae queda ausente, tambien en dev: un numero
      // inventado terminaria en el PDF y en el QR de verificacion.
      expect(receipt.receiptNumber, isNull);
      expect(receipt.vatClass, isNull);
      expect(receipt.regionalOffice, isNull);
      expect(receipt.maritalStatus, isNull);
      expect(receipt.nationality, isNull);
      expect(receipt.birthDate, isNull);
      expect(receipt.contributorType, isNull);
      expect(receipt.economicActivity, isNull);
      expect(receipt.companyType, isNull);
    });

    test('la actividad de una persona sale de su primera firma', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'personalSignatures': [
              {
                'economicActivityCode': '4719',
                'economicActivityDescription': 'COMERCIO AL POR MENOR',
              },
            ],
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.economicActivity, '4719 — COMERCIO AL POR MENOR');
    });

    test('empresa especial en su perfil: tipo especial y sin cedula', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(specialProfileJson)),
      );

      final receipt = (await repo(_specialIdentity).taxIdReceipt(
        const CompanyProfileSelection('J000000035'),
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.legal);
      expect(receipt.contributorType, 'CONTRIBUYENTE ESPECIAL');
      expect(receipt.nationalId, isNull);
      expect(receipt.commercialRegistry, isNull);
      expect(receipt.canUpdate, isTrue);
    });

    test('los datos del comprobante salen del padron', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'registrationDate': '2026-10-23',
            'lastUpdatedOn': '2026-10-24',
            'certificateNumber': '202602Z0000067654536',
            'authorizedSignature': '1268486930-NVF',
            'vatClass': {
              'id': '00',
              'description': 'Contribuyente Ordinario del IVA',
            },
            'adscriptionOffice': 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS',
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.receiptNumber, '202602Z0000067654536');
      expect(receipt.authorizedSignature, '1268486930-NVF');
      expect(receipt.registeredAt, '23/10/2026');
      expect(receipt.lastUpdatedAt, '24/10/2026');
      // La web dice "no especial" donde el padron dice "ordinario".
      expect(receipt.vatClass, 'Contribuyente No Especial del IVA');
      expect(receipt.regionalOffice, 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS');
      // El domicilio va en el orden de la web. Sin catalogos, sin los tipos.
      expect(
        receipt.printedAddress,
        'SECTOR DE PRUEBA, CALLE 1 NRO 10, EL VALLE, LIBERTADOR, CARACAS, '
        'DISTRITO CAPITAL',
      );
    });

    test('el domicilio impreso lleva los tipos del catalogo', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final receipt = (await repo(
        _naturalIdentity,
        catalogs: FakeAddressCatalogs(),
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      // El fake no tiene el sector `03`: ese va sin tipo.
      expect(
        receipt.printedAddress,
        'SECTOR DE PRUEBA, CALLE 1 CASA NRO 10, EL VALLE, LIBERTADOR, '
        'CARACAS, DISTRITO CAPITAL',
      );
    });

    test('sin catalogos el comprobante sale igual, sin los tipos', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );
      final catalogs = FakeAddressCatalogs()
        ..failing.addAll([
          'tipos-vialidad',
          'tipos-edificacion',
          'tipos-local',
          'tipos-sector',
        ]);

      final receipt = (await repo(
        _naturalIdentity,
        catalogs: catalogs,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(
        receipt.printedAddress,
        'SECTOR DE PRUEBA, CALLE 1 NRO 10, EL VALLE, LIBERTADOR, CARACAS, '
        'DISTRITO CAPITAL',
      );
    });

    // Lo que la web cambio en el comprobante el 2026-11-17 (EXICOL C.A).
    test('tipo y condicion dicen "no especial", como la web', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'taxpayerType': {
              'id': '00',
              'description': 'CONTRIBUYENTE ORDINARIO',
            },
            'vatClass': {
              'id': '00',
              'description': 'Contribuyente Ordinario del IVA',
            },
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.contributorType, 'CONTRIBUYENTE NO ESPECIAL');
      expect(receipt.vatClass, 'Contribuyente No Especial del IVA');
    });

    test('la obligacion 35 vigente lleva la retencion del 75 %', () async {
      Future<TaxIdReceipt> receiptWith(List<Object?> obligations) async {
        when(source.me).thenAnswer(
          (_) async => Success(
            TaxpayerProfileDto.fromJson({
              ...naturalProfileJson,
              'taxObligations': obligations,
            }),
          ),
        );
        return (await repo(
          _naturalIdentity,
        ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;
      }

      final withholding = await receiptWith([
        {'code': '30', 'description': 'IVA', 'startDate': '2005-05-18'},
        {'code': '35', 'description': 'RETENCION', 'startDate': '2005-05-18'},
      ]);
      final without = await receiptWith([
        {'code': '30', 'description': 'IVA', 'startDate': '2005-05-18'},
      ]);

      expect(withholding.vatWithholdingObligation, isTrue);
      expect(without.vatWithholdingObligation, isFalse);
    });

    test('sede, exportador, firmas personales y nombre impreso', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'firstName': 'Oriana',
            'lastName': 'Jiménez',
            'adscriptionOffice': 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS',
            'adscriptionHeadquarters': ' SEDE REGIONAL ',
            'exporterRegistration': {'registrationNumber': 'EXP-001'},
            'personalSignatures': [
              {'commercialName': '"BODEGA ORIANA"'},
              {'commercialName': '  '},
              {'commercialName': 'TALLER ORI'},
            ],
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.regionalHeadquarters, 'SEDE REGIONAL');
      expect(receipt.exporterRegistrationNumber, 'EXP-001');
      expect(
        receipt.personalSignatures,
        const TaxIdReceiptSignatures(['BODEGA ORIANA', 'TALLER ORI']),
      );
      expect(receipt.printedHolderName, 'ORIANA JIMÉNEZ');
    });

    test('una sucesion se imprime con la palabra delante', () async {
      Future<TaxIdReceipt> receiptOf(String lastName) async {
        when(source.me).thenAnswer(
          (_) async => Success(
            TaxpayerProfileDto.fromJson({
              ...specialProfileJson,
              'lastName': lastName,
              'personhood': {'code': '6', 'description': 'SUCESION'},
            }),
          ),
        );
        return (await repo(_specialIdentity).taxIdReceipt(
          const CompanyProfileSelection('J000000035'),
        ) as Success<TaxIdReceipt>).value;
      }

      expect(
        (await receiptOf('Pedro Pérez')).printedHolderName,
        'SUCESIÓN PEDRO PÉREZ',
      );
      // Si ya la trae, aunque sea sin acento, no se repite.
      expect(
        (await receiptOf('SUCESION PEDRO PEREZ')).printedHolderName,
        'SUCESION PEDRO PEREZ',
      );
    });

    test('la fecha de nacimiento sale del padron, no de la demo', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'birthDate': '1980-07-04',
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.birthDate, '04/07/1980');
    });

    test('sin fecha de nacimiento en el padron no se inventa', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'birthDate': null,
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.birthDate, isNull);
    });

    test('estado civil y nacionalidad salen del padron', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'maritalStatus': {'code': '1', 'description': 'SOLTERO'},
            'nationality': {'code': 'VE', 'description': 'VENEZUELA'},
            // Solo aplica a personas juridicas.
            'companyType': {'code': '00', 'description': 'NO APLICA'},
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.maritalStatus, 'SOLTERO');
      expect(receipt.nationality, 'VENEZUELA');
      expect(receipt.companyType, isNull);
    });

    test('el tipo de sociedad de la empresa sale del padron', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...specialProfileJson,
            'companyType': {
              'code': '01',
              'description': 'COMPANIA O SOCIEDAD ANONIMA',
            },
            'nationality': {'code': 'VE', 'description': 'VENEZUELA'},
          }),
        ),
      );

      final receipt = (await repo(_specialIdentity).taxIdReceipt(
        const CompanyProfileSelection('J000000035'),
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.companyType, 'COMPANIA O SOCIEDAD ANONIMA');
      // La nacionalidad del padron no se imprime en el de empresa.
      expect(receipt.nationality, isNull);
    });

    test('un catalogo sin descripcion no se muestra ni se inventa', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'maritalStatus': {'code': '9', 'description': null},
            'nationality': null,
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.maritalStatus, isNull);
      expect(receipt.nationality, isNull);
    });

    test('la empresa vinculada de una persona es un error', () async {
      final result = await repo(_naturalIdentity).taxIdReceipt(_company);

      expect(result.failureOrNull, isNotNull);
      verifyNever(source.me);
    });

    test('con la demo de USE_FAKE_AUTH, sin identidad, la usa', () async {
      final receipt = (await CredentialsRepositoryImpl(
        source: source,
        identity: null,
        demo: _repository,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.holderName, 'Mariana Salas');
      verifyNever(source.me);
    });

    // QA, STAPPCONTR-6: la pantalla dejaba afuera parroquia y municipio.
    test('el domicilio fiscal va completo y en mayusculas', () {
      const profile = TaxpayerProfileDto(
        rif: 'V000000019',
        fiscalAddress: FiscalAddressDto(
          roadType: CodeDescriptionDto(description: 'Calle 1'),
          parish: CodeDescriptionDto(description: 'El Valle'),
          municipality: CodeDescriptionDto(description: 'Libertador'),
          city: CodeDescriptionDto(description: 'Caracas'),
          state: CodeDescriptionDto(description: 'Distrito Capital'),
        ),
      );

      final receipt = profile.toTaxIdReceipt(
        regimeCode: null,
        canUpdate: false,
      );

      expect(
        receipt.printedAddress,
        'CALLE 1, EL VALLE, LIBERTADOR, CARACAS, DISTRITO CAPITAL',
      );
    });

    test('tipo de contribuyente por codigo de regimen', () {
      expect(contributorTypeFor('00'), 'CONTRIBUYENTE ORDINARIO');
      expect(contributorTypeFor('10'), 'CONTRIBUYENTE ESPECIAL');
      expect(contributorTypeFor('12'), isNull);
      expect(contributorTypeFor(null), isNull);
    });
  });
}
