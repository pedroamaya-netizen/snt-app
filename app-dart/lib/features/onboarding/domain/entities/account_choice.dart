/// Tipo de persona que activa la cuenta.
///
/// Solo [natural] tiene diseno; [juridica] esta declarada igual porque la
/// pantalla de seleccion la ofrece, y una opcion que existe en la UI tiene que
/// existir en el modelo aunque su pantalla siguiente todavia no este hecha.
enum AccountProfile {
  /// Persona natural.
  natural(
    title: 'Persona natural',
    subtitle: 'Para gestionar tus obligaciones y datos personales',
    durationLabel: '~8 min',
    requirements: 'Cédula · Correo · Teléfono · Domicilio',
  ),

  /// Persona juridica.
  juridica(
    title: 'Persona jurídica',
    subtitle: 'Para activar o actualizar una empresa',
    durationLabel: '~15 min',
    requirements: 'RIF · Representante · Expediente SENIAT',
  );

  const AccountProfile({
    required this.title,
    required this.subtitle,
    required this.durationLabel,
    required this.requirements,
  });

  /// Nombre de la opcion.
  final String title;

  /// Descripcion corta de para que sirve.
  final String subtitle;

  /// Duracion estimada del tramite.
  final String durationLabel;

  /// Que hace falta tener a mano.
  final String requirements;
}

/// Situacion del usuario dentro de la persona natural.
///
/// Determina el camino completo: [existingUser] conserva su usuario y solo
/// actualiza datos; [newUser] crea una cuenta desde cero. Los dos caminos
/// comparten los pasos 2 a 7 y 9, y difieren en el 1 y el 8.
enum AccountSituation {
  /// Ya tiene usuario SENIAT.
  existingUser(
    title: 'Ya tengo usuario SENIAT',
    subtitle: 'Iniciar sesión y completar mi perfil digital',
    requirements: 'Necesitas: usuario y contraseña · ~3 min',
    urlSegment: 'existing',
  ),

  /// No tiene cuenta todavia.
  newUser(
    title: 'Soy nuevo, no tengo cuenta SENIAT',
    subtitle: 'Crear mi cuenta desde cero con mi cédula',
    requirements: 'Necesitas: cédula · correo · teléfono · ~8 min',
    urlSegment: 'new',
  );

  const AccountSituation({
    required this.title,
    required this.subtitle,
    required this.requirements,
    required this.urlSegment,
  });

  /// Nombre de la opcion.
  final String title;

  /// Descripcion corta.
  final String subtitle;

  /// Que hace falta tener a mano.
  final String requirements;

  /// Segmento que identifica a esta situacion en la URL.
  ///
  /// Los dos caminos comparten diecinueve de sus rutas y solo difieren en dos
  /// pasos. Con este segmento como parametro, esas diecinueve se declaran una
  /// vez en vez de duplicarse: una ruta duplicada es una ruta que en algun
  /// momento se corrige en una copia y no en la otra.
  final String urlSegment;

  /// Situacion cuyo [urlSegment] coincide con [segment].
  ///
  /// Cae en [existingUser] ante un segmento desconocido: es el camino que
  /// exige credenciales, asi que equivocarse hacia ese lado no habilita nada.
  static AccountSituation fromUrlSegment(String? segment) => values.firstWhere(
    (situation) => situation.urlSegment == segment,
    orElse: () => AccountSituation.existingUser,
  );
}

/// Como termino un intento de prueba de vida.
///
/// Los dos modos de fallo estan separados porque el mensaje que corresponde es
/// distinto: si SAIME no responde, reintentar no sirve de nada.
enum LivenessOutcome {
  /// SAIME confirmo la identidad.
  success,

  /// SAIME proceso la imagen y no reconocio a la persona.
  failed,

  /// El servicio de SAIME no respondio.
  unavailable,
}
