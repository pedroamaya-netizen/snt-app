/// Una gerencia regional de tributos internos del SENIAT.
class SeniatOffice {
  /// Crea la oficina.
  const SeniatOffice({required this.name, required this.address});

  /// Region y ciudad ("Región Capital, Caracas").
  final String name;

  /// Direccion, tal como la muestra el diseno.
  final String address;

  /// Busqueda de la oficina en el mapa, para «Cómo llegar».
  ///
  /// Es la misma consulta del diseno (`SENIAT <direccion>`). Se abre en el
  /// navegador o en la app de mapas que el sistema elija.
  Uri get mapsUri => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': 'SENIAT $address',
  });
}

/// Horario de atencion de las oficinas.
const seniatOfficeHours = 'De lunes a viernes, de 8:00 a. m. a 3:30 p. m.';

/// Las oficinas que muestra «Oficinas del SENIAT» (`OFICINAS` de
/// `grupos/ayuda.tsx`, diseno del 21/11).
///
/// **Fijas en la app**: no hay servicio de oficinas. El diseno aclara que las
/// direcciones salen de directorios publicos y hay que confirmarlas con el
/// SENIAT antes de publicar. Agendar una cita no existe (reunion del 05/11),
/// asi que aca solo se ubican.
const seniatOffices = <SeniatOffice>[
  SeniatOffice(
    name: 'Región Capital, Caracas',
    address:
        'Torre SENIAT, final Gran Avenida de Sabana Grande, Plaza Venezuela, '
        'Caracas',
  ),
  SeniatOffice(
    name: 'Región Central, Valencia',
    address:
        'Torre SENIAT, Paseo Cabriales, a una cuadra de la Escuela de '
        'Policía, Valencia, Carabobo',
  ),
  SeniatOffice(
    name: 'Región Zuliana, Maracaibo',
    address:
        'Edificio SENIAT, calle 77 (Boulevard 5 de Julio), entre avenidas '
        '12 y 13, Maracaibo, Zulia',
  ),
  SeniatOffice(
    name: 'Región Los Andes, San Cristóbal',
    address: 'San Cristóbal, Táchira',
  ),
  SeniatOffice(
    name: 'Región Nor-Oriental, Barcelona',
    address: 'Barcelona, Anzoátegui',
  ),
];
