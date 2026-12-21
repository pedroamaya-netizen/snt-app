import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';

/// Datos de demostracion del flujo de persona juridica.
///
/// Mismo criterio que `OnboardingDemoSource`: es el unico lugar con datos
/// inventados de empresas, y es el archivo que se reemplaza cuando existan las
/// integraciones reales con SENIAT y SAREN.
///
/// Nada de lo que hay aca es un dato real: son los valores que muestran las
/// maquetas.
abstract final class CompanyDemoSource {
  /// Empresa que ya tiene usuario SENIAT (camino A).
  static const existingCompany = CompanyProfile(
    legalName: 'Comercializadora Horizonte, C.A.',
    tradeName: 'Horizonte',
    rif: 'J000000011',
    kind: 'Persona Jurídica',
    acronym: 'CH, C.A.',
    companyClass: 'Compañía Anónima',
    nationality: 'Venezolana',
    society: 'Compañía Anónima',
    office: 'Registro Mercantil II · Caracas',
    document: 'Nro. 12 Tomo 3-A',
    folio: '87',
    protocol: 'Primero',
    registrationDate: '02/02/2021',
    incorporationDate: '28/01/2021',
    activityStartDate: '01/03/2021',
    economicActivity: '4690 · Comercio al por mayor no especializado',
  );

  /// RIF que SAREN reconoce (camino B).
  ///
  /// Es una empresa que el SAREN de dev si tiene, con personas cargadas: asi
  /// la ayuda de demo sirve igual con el backend real que con el fake. Se
  /// guarda solo el cuerpo: el prefijo y el digito verificador son campos
  /// aparte en el formulario.
  static const knownRifBody = '50073378';

  /// Digito verificador del RIF conocido.
  static const knownRifCheckDigit = '0';

  /// Empresa que devuelve el SAREN fake para [knownRifBody].
  ///
  /// Con el backend real ese RIF es de otra empresa; el nombre de aca solo
  /// aparece con `USE_FAKE_AUTH`.
  static const sarenCompany = CompanyProfile(
    legalName: 'Inversiones Orinoco Digital, C.A.',
    tradeName: 'Orinoco Digital',
    rif: 'J500733780',
    kind: 'Persona Jurídica',
    acronym: 'IOD, C.A.',
    companyClass: 'Compañía Anónima',
    nationality: 'Venezolana',
    society: 'Compañía Anónima',
    office: 'Registro Mercantil I · Caracas',
    document: 'Nro. 45 Tomo 6-A',
    folio: '123',
    protocol: 'Primero',
    registrationDate: '15/03/2024',
    incorporationDate: '10/03/2024',
    activityStartDate: '01/05/2024',
    economicActivity: '0421 · Desarrollo de software y servicios digitales',
  );

  /// Personas autorizadas de la empresa.
  ///
  /// `idNumber` no se muestra en ninguna pantalla: existe para poder resolver
  /// contra quien coincide la cedula que se escribe al identificarse.
  static const authorizedPeople = [
    AuthorizedPerson(
      id: 'p1',
      fullName: 'Carlos Rivas',
      username: 'CRIVAS-DEMO',
      idNumber: '10000001',
      role: 'Representante Legal',
      source: AuthorizedPersonSource.seniat,
    ),
    AuthorizedPerson(
      id: 'p2',
      fullName: 'Mariana Salas',
      username: 'MSALAS-DEMO',
      idNumber: '20365362',
      role: 'Accionista · 55%',
      source: AuthorizedPersonSource.seniat,
    ),
    AuthorizedPerson(
      id: 'p3',
      fullName: 'Andrés León',
      username: 'ALEON-DEMO',
      idNumber: '30000003',
      role: 'Accionista · 45%',
      source: AuthorizedPersonSource.seniat,
    ),
    AuthorizedPerson(
      id: 'p4',
      fullName: 'Lucía Torres',
      username: 'LTORRES-DEMO',
      idNumber: '40000004',
      role: 'Directora',
      source: AuthorizedPersonSource.seniat,
    ),
  ];

  /// Las mismas personas, pero rotuladas como venidas de SAREN.
  ///
  /// En el camino B no hay expediente SENIAT todavia: contra quien se compara
  /// la cedula sale de la integracion con el registro. La procedencia no se
  /// muestra en pantalla, pero define de que fuente responde el dato.
  static List<AuthorizedPerson> get sarenPeople => authorizedPeople
      .map((p) => p.copyWith(source: AuthorizedPersonSource.saren))
      .toList();

  /// La empresa del SAREN fake con sus personas.
  static SarenCompany get sarenRecord =>
      SarenCompany(profile: sarenCompany, people: sarenPeople);

  /// Crea el operador demo conservando la cédula real que verificará SAIME.
  ///
  /// La empresa y el resto del expediente siguen siendo demostrativos; solo
  /// el documento proviene del campo para que la integración de prueba de vida
  /// reciba un valor válido elegido por quien ejecuta el recorrido.
  static AuthorizedPerson operatorForLiveness({
    required String nationality,
    required String idNumber,
    required AuthorizedPersonSource source,
  }) {
    return AuthorizedPerson(
      id: 'liveness-$nationality-$idNumber',
      fullName: 'Persona autorizada',
      username: 'OPERADOR-DEMO',
      idNumber: idNumber,
      role: 'Operador en validación',
      source: source,
      nationality: nationality,
    );
  }
}
