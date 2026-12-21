import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/dtos/legal_onboarding_dtos.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_api.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

class _MockApi extends Mock implements LegalOnboardingApi {}

DioException _status(int statusCode, String message, {String? code}) {
  final request = RequestOptions(path: '/api/onboarding/legal');
  return DioException(
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: statusCode,
      data: {'message': message, 'status': statusCode, 'code': ?code},
    ),
    type: DioExceptionType.badResponse,
  );
}

/// Respuesta real de dev para `exicol` (2026-10-29).
const Map<String, Object?> _exicol = {
  'legalSessionToken': 'fOq7WUaOBCEWAccaxb779CY87eWirn6wGGHkWaYk_v4',
  'expiresAt': '2026-10-29T16:43:44.678592801Z',
  'rif': 'J313371661',
  'razonSocial': 'EXICOL',
  'personas': <Object>[],
};

/// La persona de ejemplo de `existente/01`: una empresa accionista, sin
/// documento.
const Map<String, Object?> _matrixWithoutDocument = {
  'legalSessionToken': 'Xy3kP9qL2mR7tV1wZ8nB4cD6fG0hJ5sA2eU9iO3yT7x',
  'expiresAt': '2026-10-27T12:30:00Z',
  'rif': 'J297655948',
  'razonSocial': 'CORPORACION MATRIX TV',
  'personas': [
    {
      'nombre': 'CORPORACION MATRIX TV',
      'apellido': null,
      'tipoRelacion': 'Accionista',
      'tipoDocumento': null,
      'documento': null,
    },
  ],
};

Map<String, Object?> _status202(String estado, {String? razon, String? msg}) =>
    {
      'legalSessionToken': 'Xy3kP9qL2mR7tV1wZ8nB4cD6fG0hJ5sA2eU9iO3yT7x',
      'rif': 'J456789004',
      'estado': estado,
      'expiresAt': razon == null ? null : '2026-10-29T12:30:00Z',
      'razonSocial': razon,
      'mensaje': msg,
    };

/// El cuerpo de ejemplo de `no-existente/01` en la coleccion de backend.
const Map<String, Object?> _collectionBody = {
  'rif': 'J456789004',
  'razonSocial': 'PRUEBA CAMBIO DE NOMBRE',
  'correo': 'contacto@pruebacambio.com',
  'tipoSociedad': '01',
  'claseEmpresa': '1',
  'registroMercantil': {
    'oficinaRegistro': '331',
    'numero': '65',
    'tomo': '53',
    'folio': '12',
    'protocolo': 'PRIMERO',
    'fechaConstitucion': '2026-10-05',
  },
  'direccionFiscal': {
    'tipoDireccion': '00',
    'tipoVialidad': '02',
    'nombreVialidad': 'AVENIDA BOLIVAR NORTE',
    'tipoEdificacion': '01',
    'nombreEdificacion': 'TORRE PRUEBA',
    'tipoLocal': '03',
    'nombreLocal': 'OFICINA 5-B',
    'tipoSector': '01',
    'nombreSector': 'LA ALEGRIA',
    'estado': '08',
    'municipio': '14',
    'parroquia': '01',
    'ciudad': '001',
    'zonaPostal': '2001',
  },
  'actividadEconomica': {
    'ciiu': '6201',
    'identificacion': 'EMPRESA DE DESARROLLO DE SOFTWARE',
    'actividadPrincipal': 'PROGRAMACION INFORMATICA',
    'sector': 'privado',
  },
};

CatalogOption _o(String code) => CatalogOption(code: code, label: code);

final NewCompanyApplication _application = NewCompanyApplication(
  rif: 'J456789004',
  legalName: 'Prueba cambio de nombre',
  email: ' contacto@pruebacambio.com ',
  societyType: _o('01'),
  companyClass: _o('1'),
  registryOffice: _o('331'),
  registryNumber: '65',
  registryVolume: '53',
  registryFolio: '12',
  registryProtocol: 'primero',
  incorporationDate: DateTime(2026, 10, 5),
  address: FiscalAddress(
    roadType: _o('02'),
    roadName: 'Avenida Bolivar Norte',
    buildingType: _o('01'),
    buildingName: 'Torre Prueba',
    premisesType: _o('03'),
    premisesName: 'Oficina 5-B',
    sectorType: _o('01'),
    sectorName: 'La Alegria',
    state: _o('08'),
    municipality: _o('14'),
    parish: _o('01'),
    city: _o('001'),
    postalZone: _o('2001'),
  ),
  activity: _o('6201'),
  activityIdentification: 'Empresa de desarrollo de software',
  mainActivity: 'Programacion informatica',
  sector: CompanySector.privateSector,
);

void main() {
  late _MockApi api;
  late ApiLegalOnboardingRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const LegalCompanyCredentialsDto(username: '', password: ''),
    );
    registerFallbackValue(const LegalTokenDto(legalSessionToken: ''));
    registerFallbackValue(
      const JoinPersonRequestDto(
        legalSessionToken: '',
        identificationCode: '',
        identificationSerial: '',
      ),
    );
    registerFallbackValue(NewCompanyRequestDto.fromApplication(_application));
  });

  setUp(() {
    api = _MockApi();
    repository = ApiLegalOnboardingRepository(api);
  });

  group('identifyCompany', () {
    test('la respuesta real de exicol da la empresa sin personas', () async {
      when(() => api.identifyCompany(any())).thenAnswer(
        (_) async => LegalIdentificationDto.fromJson(_exicol),
      );

      final result = await repository.identifyCompany(
        username: 'exicol',
        password: 'User123*',
      );

      final value = result.valueOrNull!;
      expect(value.rif, 'J313371661');
      expect(value.legalName, 'EXICOL');
      expect(value.people, isEmpty);
      expect(value.token, 'fOq7WUaOBCEWAccaxb779CY87eWirn6wGGHkWaYk_v4');
      final sent =
          verify(() => api.identifyCompany(captureAny())).captured.single
              as LegalCompanyCredentialsDto;
      expect(sent.toJson(), {'username': 'exicol', 'password': 'User123*'});
    });

    test('una persona con documento null no rompe', () async {
      when(() => api.identifyCompany(any())).thenAnswer(
        (_) async => LegalIdentificationDto.fromJson(_matrixWithoutDocument),
      );

      final result = await repository.identifyCompany(
        username: 'matrixtv',
        password: 'x',
      );

      expect(result.valueOrNull?.people.single.role, 'Accionista');
    });

    test('sin vinculadas (ambiente viejo) el vinculo queda desconocido', () {
      // `null` no es "nadie vinculado": la app decide entonces con SAREN.
      expect(LegalIdentificationDto.fromJson(_exicol).vinculadas, isNull);
      expect(
        LegalIdentificationDto.fromJson(const {
          ..._exicol,
          'vinculadas': null,
        }).vinculadas,
        isNull,
      );
      expect(
        LegalIdentificationDto.fromJson(const {
          ..._exicol,
          'vinculadas': <Object>[],
        }).vinculadas,
        isEmpty,
      );
    });

    test('las vinculadas de la coleccion: letra y numero, cargo y '
        'authorized', () async {
      when(() => api.identifyCompany(any())).thenAnswer(
        (_) async => LegalIdentificationDto.fromJson(const {
          ..._matrixWithoutDocument,
          'vinculadas': [
            {
              'nombre': 'PEDRO JOSE',
              'apellido': 'PEREZ GOMEZ',
              'codigoRelacion': '01',
              'tipoRelacion': 'REPRESENTANTE LEGAL',
              'tipoDocumento': 'V',
              'documento': '12345678',
              'authorized': true,
            },
            {
              'nombre': 'ANA MARIA',
              'apellido': 'GOMEZ RIVAS',
              'codigoRelacion': '06',
              'tipoRelacion': 'AUTORIZADO USO INTERNET',
              'tipoDocumento': 'E',
              'documento': '15678901',
              'authorized': false,
            },
          ],
        }),
      );

      final result = await repository.identifyCompany(
        username: 'matrixtv',
        password: 'x',
      );

      expect(result.valueOrNull?.linked, const [
        LinkedCompanyPerson(
          nationality: 'V',
          idNumber: '12345678',
          fullName: 'PEDRO JOSE PEREZ GOMEZ',
          relationCode: '01',
          relation: 'Representante legal',
          authorized: true,
        ),
        LinkedCompanyPerson(
          nationality: 'E',
          idNumber: '15678901',
          fullName: 'ANA MARIA GOMEZ RIVAS',
          relationCode: '06',
          relation: 'Autorizado uso internet',
          authorized: false,
        ),
      ]);
      expect(result.valueOrNull?.linked?.first.matches('V', '12345678'), true);
    });

    test('un 404 llega como NotFoundFailure con su mensaje', () async {
      when(
        () => api.identifyCompany(any()),
      ).thenThrow(_status(404, 'Credenciales incorrectas.'));

      final result = await repository.identifyCompany(
        username: 'exicol',
        password: 'mala',
      );

      expect(result.failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('personNextStep', () {
    final document = IdentityDocument.fromParts(
      nationality: 'V',
      number: '17855550',
    );

    void answer(String nextStep) =>
        when(() => api.personStatus(any())).thenAnswer(
          (_) async => CompanyPersonStatusDto.fromJson({
            'nextStep': nextStep,
            'hasAccount': nextStep != 'NEW_PERSON',
            'onboardingPending': nextStep == 'OPEN_PROCESS',
            'linked': true,
            'relationType': '01',
          }),
        );

    test('manda el token y la cedula como join-person', () async {
      answer('SIGN_IN');

      final result = await repository.personNextStep(
        token: 'legal',
        document: document,
      );

      expect(result.valueOrNull, CompanyPersonNextStep.signIn);
      final sent =
          verify(() => api.personStatus(captureAny())).captured.single
              as JoinPersonRequestDto;
      expect(sent.toJson(), {
        'legalSessionToken': 'legal',
        'identificationCode': 'CI',
        'identificationSerial': 'V-17855550',
      });
    });

    test('lee los tres caminos', () async {
      for (final (wire, step) in [
        ('NEW_PERSON', CompanyPersonNextStep.newPerson),
        ('OPEN_PROCESS', CompanyPersonNextStep.openProcess),
        ('SIGN_IN', CompanyPersonNextStep.signIn),
      ]) {
        answer(wire);
        final result = await repository.personNextStep(
          token: 'legal',
          document: document,
        );
        expect(result.valueOrNull, step, reason: wire);
      }
    });

    test('un nextStep desconocido es un error de contrato', () async {
      answer('OTRO');

      final result = await repository.personNextStep(
        token: 'legal',
        document: document,
      );

      expect(result.failureOrNull, isA<UnknownFailure>());
    });

    test('el token vencido llega como error', () async {
      when(() => api.personStatus(any())).thenThrow(
        _status(
          400,
          'La identificación de la empresa no es válida o ya venció.',
          code: 'LEGAL_ONBOARDING_SESSION_INVALID',
        ),
      );

      final result = await repository.personNextStep(
        token: 'legal',
        document: document,
      );

      expect(result.failureOrNull?.code, 'LEGAL_ONBOARDING_SESSION_INVALID');
    });
  });

  group('companyRegistration', () {
    void answer(Map<String, Object?> json) => when(
      () => api.companyActivation(any()),
    ).thenAnswer((_) async => CompanyActivationStatusDto.fromJson(json));

    test('activada', () async {
      answer({'taxpayerId': 7562240, 'companyActivated': true});

      final result = await repository.companyRegistration(' J313371661 ');

      expect(result.valueOrNull, CompanyRegistration.activated);
      verify(() => api.companyActivation('J313371661')).called(1);
    });

    test('registrada sin activar', () async {
      answer({'taxpayerId': 4966180, 'companyActivated': false});

      expect(
        (await repository.companyRegistration('J300614760')).valueOrNull,
        CompanyRegistration.registered,
      );
    });

    test('el 404 de empresa no encontrada es una empresa nueva, no un '
        'error', () async {
      when(() => api.companyActivation(any())).thenThrow(
        _status(
          404,
          'Empresa no encontrada.',
          code: 'LEGAL_ONBOARDING_COMPANY_NOT_FOUND',
        ),
      );

      expect(
        (await repository.companyRegistration('J999999990')).valueOrNull,
        CompanyRegistration.notRegistered,
      );
    });

    test('un 404 sin code (ambiente viejo) tambien', () async {
      when(
        () => api.companyActivation(any()),
      ).thenThrow(_status(404, 'Empresa no encontrada.'));

      expect(
        (await repository.companyRegistration('J999999990')).valueOrNull,
        CompanyRegistration.notRegistered,
      );
    });

    test('un 500 o un 400 son errores', () async {
      when(() => api.companyActivation(any())).thenThrow(
        _status(
          400,
          'El RIF no corresponde a una persona jurídica.',
          code: 'LEGAL_ONBOARDING_INVALID_RIF',
        ),
      );
      expect(
        (await repository.companyRegistration('V123456789')).failureOrNull,
        isNotNull,
      );

      when(
        () => api.companyActivation(any()),
      ).thenThrow(_status(500, 'Ha ocurrido un error.'));
      expect(
        (await repository.companyRegistration('J313371661')).failureOrNull,
        isA<ServerFailure>(),
      );
    });

    test('un 404 con otro code no se toma por empresa nueva', () async {
      when(() => api.companyActivation(any())).thenThrow(
        _status(404, 'Ninguna ruta coincide.', code: 'NOT_FOUND'),
      );

      expect(
        (await repository.companyRegistration('J313371661')).failureOrNull,
        isA<NotFoundFailure>(),
      );
    });
  });

  group('submitNewCompany', () {
    test('el cuerpo es el de la coleccion de backend', () {
      expect(
        jsonDecode(
          jsonEncode(NewCompanyRequestDto.fromApplication(_application)),
        ),
        _collectionBody,
      );
    });

    test('devuelve el token del 202', () async {
      when(() => api.submitNewCompany(any())).thenAnswer(
        (_) async => InscriptionStatusDto.fromJson(_status202('EN_PROCESO')),
      );

      final result = await repository.submitNewCompany(_application);

      expect(
        result.valueOrNull,
        'Xy3kP9qL2mR7tV1wZ8nB4cD6fG0hJ5sA2eU9iO3yT7x',
      );
    });

    test('un 400 llega como ValidationFailure', () async {
      when(() => api.submitNewCompany(any())).thenThrow(
        _status(
          400,
          'La empresa existe, para vincular personas diríjase al flujo de '
          'personas jurídicas existentes.',
        ),
      );

      final result = await repository.submitNewCompany(_application);

      expect(result.failureOrNull, isA<ValidationFailure>());
    });
  });

  group('inscriptionStatus', () {
    test('EN_PROCESO sigue en proceso', () async {
      when(() => api.inscriptionStatus('t')).thenAnswer(
        (_) async => InscriptionStatusDto.fromJson(_status202('EN_PROCESO')),
      );

      final result = await repository.inscriptionStatus('t');

      expect(result.valueOrNull, isA<InscriptionInProgress>());
    });

    test('COMPLETADA trae la empresa con su token', () async {
      when(() => api.inscriptionStatus('t')).thenAnswer(
        (_) async => InscriptionStatusDto.fromJson(
          _status202('COMPLETADA', razon: 'PRUEBA CAMBIO DE NOMBRE'),
        ),
      );

      final result = await repository.inscriptionStatus('t');

      final completed = result.valueOrNull! as InscriptionCompleted;
      expect(completed.identification.legalName, 'PRUEBA CAMBIO DE NOMBRE');
      expect(completed.identification.rif, 'J456789004');
      expect(
        completed.identification.token,
        'Xy3kP9qL2mR7tV1wZ8nB4cD6fG0hJ5sA2eU9iO3yT7x',
      );
      expect(
        completed.identification.expiresAt,
        DateTime.utc(2026, 10, 29, 12, 30),
      );
    });

    test('RECHAZADA trae el mensaje del backend', () async {
      when(() => api.inscriptionStatus('t')).thenAnswer(
        (_) async => InscriptionStatusDto.fromJson(
          _status202(
            'RECHAZADA',
            msg:
                'Ha ocurrido un problema al intentar registrar la empresa en '
                'SENIAT.',
          ),
        ),
      );

      final result = await repository.inscriptionStatus('t');

      expect(
        (result.valueOrNull! as InscriptionRejected).message,
        'Ha ocurrido un problema al intentar registrar la empresa en SENIAT.',
      );
    });

    test('un 404 es un token vencido', () async {
      when(() => api.inscriptionStatus('t')).thenThrow(
        _status(
          404,
          'La identificación de la empresa no es válida o ya venció. '
          'Comience de nuevo.',
        ),
      );

      final result = await repository.inscriptionStatus('t');

      expect(isExpiredLegalSession(result.failureOrNull!), isTrue);
    });
  });

  group('linkPerson', () {
    test('envia la cedula como CI y devuelve la sesion', () async {
      when(() => api.joinPerson(any())).thenAnswer(
        (_) async => JoinPersonResponseDto.fromJson(const {
          'session': {
            'sessionToken': '9mQ2sVbT7xK1pR4yJ0nL6wE3hC8dA5fZ2gU7iO1kS9Q',
            'expiresAt': '2026-10-28T00:00:00Z',
            'email': {'confirmed': false, 'masked': null, 'value': null},
            'phone': {'confirmed': false, 'masked': null, 'value': null},
            'nextStep': 'CONFIRM_EMAIL',
          },
          'companyRif': 'J297655948',
          'relationType': '06',
        }),
      );

      final result = await repository.linkPerson(
        token: 'legal',
        document: IdentityDocument.fromParts(
          nationality: 'V',
          number: '17855550',
        ),
      );

      final link = result.valueOrNull!;
      expect(link.session?.nextStep, OnboardingNextStep.confirmEmail);
      expect(link.relationType, '06');
      expect(link.companyRif, 'J297655948');
      final sent =
          verify(() => api.joinPerson(captureAny())).captured.single
              as JoinPersonRequestDto;
      expect(sent.toJson(), {
        'legalSessionToken': 'legal',
        'identificationCode': 'CI',
        'identificationSerial': 'V-17855550',
      });
    });

    test('la sesion trae los contactos completos para precargar', () async {
      when(() => api.joinPerson(any())).thenAnswer(
        (_) async => JoinPersonResponseDto.fromJson(const {
          'session': {
            'sessionToken': 'onb',
            'email': {
              'confirmed': true,
              'masked': 'p***@correo.test',
              'value': 'pedro@correo.test',
            },
            'phone': {'confirmed': false, 'masked': null, 'value': null},
            'nextStep': 'CONFIRM_PHONE',
          },
          'companyRif': 'J297655948',
          'relationType': '06',
        }),
      );

      final result = await repository.linkPerson(
        token: 'legal',
        document: IdentityDocument.fromParts(nationality: 'V', number: '1'),
      );

      expect(result.valueOrNull?.session?.email.value, 'pedro@correo.test');
      expect(result.valueOrNull?.session?.phone.value, isNull);
    });

    test('lista para activar sin token de sesion: sigue sin sesion', () async {
      // Respuesta real de dev (2026-11-10) para una persona que ya termino
      // su onboarding: no queda nada que confirmar y no abre sesion.
      when(() => api.joinPerson(any())).thenAnswer(
        (_) async => JoinPersonResponseDto.fromJson(const {
          'session': {
            'sessionToken': null,
            'expiresAt': null,
            'email': {'confirmed': true, 'masked': null, 'value': null},
            'phone': {'confirmed': true, 'masked': null, 'value': null},
            'nextStep': 'READY_TO_REGISTER',
          },
          'companyRif': 'J500950314',
          'relationType': '06',
        }),
      );

      final result = await repository.linkPerson(
        token: 'legal',
        document: IdentityDocument.fromParts(nationality: 'V', number: '1'),
      );

      final link = result.valueOrNull;
      expect(link, isNotNull, reason: '${result.failureOrNull}');
      expect(link!.session, isNull);
      expect(link.companyRif, 'J500950314');
    });

    test('faltan contactos y no llega token: error de formato', () async {
      when(() => api.joinPerson(any())).thenAnswer(
        (_) async => JoinPersonResponseDto.fromJson(const {
          'session': {
            'sessionToken': null,
            'email': {'confirmed': false, 'masked': null, 'value': null},
            'phone': {'confirmed': false, 'masked': null, 'value': null},
            'nextStep': 'CONFIRM_EMAIL',
          },
          'companyRif': 'J500950314',
          'relationType': '06',
        }),
      );

      final result = await repository.linkPerson(
        token: 'legal',
        document: IdentityDocument.fromParts(nationality: 'V', number: '1'),
      );

      expect(result.failureOrNull, isA<UnknownFailure>());
    });

    test('el 400 de token vencido se reconoce', () async {
      when(() => api.joinPerson(any())).thenThrow(
        _status(
          400,
          'La identificación de la empresa no es válida o ya venció. '
          'Comience de nuevo.',
        ),
      );

      final result = await repository.linkPerson(
        token: 'legal',
        document: IdentityDocument.fromParts(nationality: 'V', number: '1'),
      );

      expect(isExpiredLegalSession(result.failureOrNull!), isTrue);
    });
  });

  group('activateCompany', () {
    test('devuelve cuantas personas se comprobaron', () async {
      when(() => api.activateCompany(any())).thenAnswer(
        (_) async => ActivateCompanyResponseDto.fromJson(const {
          'companyRif': 'J297655948',
          'companyActivated': true,
          'linkedPersons': 2,
        }),
      );

      final result = await repository.activateCompany('legal');

      expect(result.valueOrNull?.linkedPersons, 2);
      expect(result.valueOrNull?.companyRif, 'J297655948');
    });

    test('companyActivated false es un fallo de contrato', () async {
      when(() => api.activateCompany(any())).thenAnswer(
        (_) async => ActivateCompanyResponseDto.fromJson(const {
          'companyRif': 'J297655948',
          'companyActivated': false,
          'linkedPersons': 0,
        }),
      );

      final result = await repository.activateCompany('legal');

      expect(result.failureOrNull, isA<UnknownFailure>());
    });
  });
}
