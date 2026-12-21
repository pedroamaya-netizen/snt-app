/// Numero, total y tema de un paso, listos para dibujar.
///
/// Existe para que el encabezado no dependa de *cual* enum de pasos se use: el
/// flujo de persona natural tiene nueve y el de persona juridica cuatro, y los
/// dos tienen que verse igual arriba. Cada enum sabe producir su indicador; el
/// widget solo sabe pintarlo.
///
/// El numero y el total siguen viniendo derivados del enum de origen, asi que
/// este tipo no abre la puerta a escribirlos a mano.
class StepIndicator {
  /// Crea el indicador.
  const StepIndicator({
    required this.number,
    required this.total,
    required this.label,
  });

  /// Numero visible del paso, empezando en 1.
  final int number;

  /// Cantidad total de pasos del flujo.
  final int total;

  /// Tema del paso.
  final String label;

  /// Texto completo: `Paso 2 de 9 · Verificar correo electrónico`.
  String get progressLabel => 'Paso $number de $total · $label';
}

/// Los pasos del flujo de activacion, en orden.
///
/// **Es la unica fuente de verdad del contador.** El diseno adjunto es
/// inconsistente —unas pantallas dicen "de 10" y otras "de 9"— porque cada
/// maqueta escribia su propio texto. Aca el numero sale de [index] y el total
/// de la cantidad de variantes, asi que insertar, sacar o mover un paso corrige
/// todos los encabezados a la vez y es imposible que vuelvan a desincronizarse.
enum OnboardingStep {
  /// Confirmacion de la cedula asociada a la cuenta.
  identity('Identidad'),

  /// Prueba de vida en vivo contra SAIME.
  ///
  /// Va **antes** del correo: la sesion de inscripcion, sin la cual no se
  /// puede pedir ningun codigo, solo se abre sobre una cedula verificada.
  liveness('Prueba de vida SAIME'),

  /// Verificacion del correo electronico con codigo.
  email('Verificar correo electrónico'),

  /// Verificacion del telefono movil con codigo.
  phone('Verificar teléfono móvil'),

  /// Copia del documento de identidad para el expediente.
  idDocument('Copia de cédula'),

  /// Fotografia facial para el expediente.
  facePhoto('Fotografía facial'),

  /// Actualizacion del domicilio fiscal.
  address('Domicilio fiscal'),

  /// Eleccion sobre la contrasena.
  password('Seguridad · Contraseña'),

  /// Activacion del acceso biometrico.
  biometrics('Acceso biométrico');

  const OnboardingStep(this.label);

  /// Nombre del paso, tal como aparece en el encabezado.
  final String label;

  /// Numero visible del paso, empezando en 1.
  ///
  /// Se deriva de [index] en vez de guardarse: un numero escrito a mano es
  /// exactamente lo que se desincronizo en el diseno original.
  int get number => index + 1;

  /// Cantidad total de pasos del flujo.
  static int get total => values.length;

  /// Texto del encabezado: `Paso 2 de 9 · Verificar correo electrónico`.
  String get progressLabel => 'Paso $number de $total · $label';

  /// Indicador listo para el encabezado.
  StepIndicator get indicator =>
      StepIndicator(number: number, total: total, label: label);

  /// Indicador con un tema propio, para los pasos que cada camino nombra
  /// distinto. El numero y el total se siguen derivando.
  StepIndicator indicatorWith(String label) =>
      StepIndicator(number: number, total: total, label: label);

  /// Igual que [progressLabel] pero nombrando el tema con [label].
  ///
  /// Lo usan los dos pasos que cada camino llama distinto. El numero y el total
  /// se siguen derivando, asi que un tema propio no puede alterar el contador.
  String progressLabelWith(String label) => 'Paso $number de $total · $label';

  /// Paso siguiente, o `null` si este es el ultimo.
  OnboardingStep? get next =>
      index + 1 < values.length ? values[index + 1] : null;
}
