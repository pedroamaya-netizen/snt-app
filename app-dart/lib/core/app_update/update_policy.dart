/// Lo que la consola de Remote Config pide de la version instalada.
///
/// Es Dart puro: la regla de comparacion se prueba sin Firebase.
class UpdatePolicy {
  /// Crea la politica.
  const UpdatePolicy({required this.minimumBuild, this.updateUrl});

  /// Sin minimo: ninguna version se bloquea. Es la politica mientras no se
  /// sepa otra, y la de un telefono sin Firebase.
  static const none = UpdatePolicy(minimumBuild: 0);

  /// Numero de build mas bajo que puede seguir usandose: el `+N` del
  /// `pubspec.yaml`, igual en iOS y Android. `0` no bloquea nada.
  final int minimumBuild;

  /// Pagina para actualizar (la tienda, TestFlight), siempre `https`, o
  /// `null` si la consola no la tiene.
  final Uri? updateUrl;

  /// `true` si [installedBuild] ya no puede usarse.
  ///
  /// Sin build conocido no bloquea: dejar a todos afuera por no poder leer un
  /// numero seria peor que dejar pasar una version vieja, que de todos modos
  /// el backend rechaza.
  bool blocks(int? installedBuild) =>
      installedBuild != null && installedBuild < minimumBuild;
}
