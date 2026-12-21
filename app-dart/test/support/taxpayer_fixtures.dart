/// Respuestas de `GET /api/auth/me` y `GET /api/taxpayers/profile/me` con la
/// forma exacta de las capturadas en dev el 2026-09-24, una por tipo de
/// cuenta: natural, juridica ordinaria y juridica especial.
///
/// **Los datos son ficticios.** Las respuestas reales traen nombre, correo,
/// telefono y domicilio de contribuyentes existentes y no se versionan. Lo que
/// se conserva es lo que importa para los tests: que campos vienen, cuales
/// faltan, los centinelas (`NO APLICA`, `NO INDICA`, la cadena `"null"`) y los
/// espacios dobles.
library;

const naturalMeJson = <String, dynamic>{
  'apellidoContribuyente': 'PÉREZ GÓMEZ',
  'codDependencia': 202060000,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'emailUsuario': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'N',
  'name': 'pnatural',
  'nombreCompleto': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  'nombreContribuyente': 'JOSÉ ÁNGEL',
  'personalidad': '1',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000001',
  'tipoContribuyente': '00',
  'userId': 1000001,
  'userRif': 'V000000019',
  'username': 'pnatural',
};

const ordinaryMeJson = <String, dynamic>{
  'apellidoContribuyente': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'codDependencia': 202060000,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'ORDINARIA@EJEMPLO.TEST',
  'emailUsuario': 'ORDINARIA@EJEMPLO.TEST',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'N',
  'name': 'eordinaria',
  'nombreCompleto': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'nombreContribuyente': null,
  'personalidad': '3',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000002',
  'tipoContribuyente': '00',
  'userId': 1000002,
  'userRif': 'J000000027',
  'username': 'eordinaria',
};

const specialMeJson = <String, dynamic>{
  'apellidoContribuyente': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'codDependencia': 202030800,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'ESPECIAL@EJEMPLO.TEST',
  // Asi llega en dev: la cadena "null", no el valor null.
  'emailUsuario': 'null',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'S',
  'name': 'eespecial',
  'nombreCompleto': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'nombreContribuyente': null,
  'personalidad': '3',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000003',
  'tipoContribuyente': '10',
  'userId': 1000003,
  'userRif': 'J000000035',
  'username': 'eespecial',
};

const naturalProfileJson = <String, dynamic>{
  'rif': 'V000000019',
  'nationalId': '00000001',
  'firstName': 'JOSÉ ÁNGEL',
  'lastName': 'PÉREZ GÓMEZ',
  'personhood': {'code': '1', 'description': 'PERSONA NATURAL VENEZOLANA'},
  'email': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'fiscalYearEnd': '2024-12-31',
  'certificateIssuedOn': '2024-03-16',
  'certificateExpiry': '2027-03-16',
  'companyClass': 'NO APLICA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '01', 'description': 'CALLE  1'},
    'buildingType': {'code': '04', 'description': 'NRO 10'},
    'premisesType': {'code': null, 'description': 'NO APLICA'},
    'sectorType': {'code': '03', 'description': 'SECTOR DE PRUEBA'},
    'city': {'code': '001', 'description': 'CARACAS'},
    'parish': {'code': '10', 'description': 'EL VALLE'},
    'municipality': {'code': '01', 'description': 'LIBERTADOR'},
    'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
    'reference': 'NO INDICA',
    'postalCode': '1010',
    'primaryPhone': '0212-0000001',
    'secondaryPhone': '0416-0000001',
  },
  'shareholders': <Object>[],
  'personalSignatures': <Object>[],
  'taxObligations': <Object>[],
};

const ordinaryProfileJson = <String, dynamic>{
  'rif': 'J000000027',
  'lastName': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'personhood': {'code': '3', 'description': 'PERSONA JURIDICA'},
  'email': 'ORDINARIA@EJEMPLO.TEST',
  'fiscalYearEnd': '2022-12-31',
  'certificateIssuedOn': '2026-07-09',
  'certificateExpiry': '2029-07-09',
  'companyClass': 'PRIVADA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '02', 'description': 'AV DE PRUEBA'},
    'buildingType': {'code': '01', 'description': 'TORRE 1 PISO 6'},
    'premisesType': {'code': '01', 'description': '6-2'},
    'sectorType': {'code': '04', 'description': 'SECTOR UNO'},
    'city': {'code': '001', 'description': 'CARACAS'},
    'parish': {'code': '21', 'description': 'SUCRE'},
    'municipality': {'code': '01', 'description': 'LIBERTADOR'},
    'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
    'reference': 'FRENTE A LA PLAZA',
    'postalCode': '1030',
    'primaryPhone': '0212-0000002',
    'secondaryPhone': '0414-0000002',
  },
  'shareholders': [
    {
      'rif': 'V000000043',
      'nationalId': '00000004',
      'firstName': 'PERSONA',
      'lastName': 'AUTORIZADA',
      'relationDescription': 'AUTORIZADO USO INTERNET',
    },
  ],
  'personalSignatures': <Object>[],
  'taxObligations': [
    {
      'code': '30',
      'description': '30-IMPUESTO AL VALOR AGREGADO',
      'startDate': '2022-12-07',
    },
  ],
};

const specialProfileJson = <String, dynamic>{
  'rif': 'J000000035',
  'lastName': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'personhood': {'code': '3', 'description': 'PERSONA JURIDICA'},
  'email': 'ESPECIAL@EJEMPLO.TEST',
  'fiscalYearEnd': '2005-12-31',
  'certificateIssuedOn': '2024-11-27',
  'certificateExpiry': '2027-11-27',
  'companyClass': 'PRIVADA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '06', 'description': '19 CRUCE CON CALLE 13'},
    'buildingType': {
      'code': '01',
      'description': 'EDIFICIO UNO PISO  MEZZANINA',
    },
    'premisesType': {'code': '02', 'description': 'M-1'},
    'sectorType': {'code': '03', 'description': 'CENTRO'},
    'city': {'code': '001', 'description': 'BARQUISIMETO'},
    'parish': {'code': '01', 'description': 'CATEDRAL'},
    'municipality': {'code': '03', 'description': 'IRIBARREN'},
    'state': {'code': '13', 'description': 'LARA'},
    'reference': 'FRENTE AL PARQUE',
    'postalCode': '3001',
    'primaryPhone': '0251-0000003',
    'secondaryPhone': '0424-0000003',
  },
  'shareholders': [
    {
      'rif': 'E000000051',
      'nationalId': '00000005',
      'firstName': 'OTRA PERSONA',
      'lastName': 'AUTORIZADA',
      'relationDescription': 'AUTORIZADO USO INTERNET',
    },
  ],
  'personalSignatures': <Object>[],
  'taxObligations': [
    {
      'code': '26',
      'description': '26-IMPUESTO SOBRE LA RENTA A PERSONAS JURÍDICAS',
      'startDate': '2005-05-10',
    },
  ],
};

/// `GET /api/auth/me` de una persona con empresas relacionadas, con la forma
/// del claim `empresas` del JWT de ejemplo de la coleccion Bruno
/// (2026-10-05). Datos ficticios.
const linkedMeJson = <String, dynamic>{
  ...naturalMeJson,
  'empresas': [
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'DIRECTIVO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'SOCIO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'PAGADOR AUTORIZADO',
      'rifRelacion': 'V138546221',
      'relacionRazonSocial': 'CANO PIRA FABIOLA',
    },
  ],
  'origen': null,
  'origenUsername': null,
};

/// El mismo usuario despues de `signin-switch` a `J401084400`.
// `final` y no `const`: pisa claves de [ordinaryMeJson], y un mapa const no
// admite claves repetidas.
final switchedMeJson = <String, dynamic>{
  ...ordinaryMeJson,
  'username': 'J401084400',
  'userRif': 'J401084400',
  'nombreCompleto': 'MEDICAL & SAFETY GROUP, C.A',
  'empresas': [
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'DIRECTIVO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
  ],
  'origen': 1000001,
  'origenUsername': 'pnatural',
};
