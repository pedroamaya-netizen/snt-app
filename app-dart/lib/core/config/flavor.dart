/// Entornos de ejecucion de la app.
///
/// Cada flavor tiene su propio application id / bundle id y su propio nombre
/// visible, para que las tres builds convivan en el mismo dispositivo.
enum Flavor {
  /// Desarrollo. Es el unico flavor donde se permite el datasource falso.
  dev,

  /// Preproduccion, contra backend real.
  staging,

  /// Produccion.
  prod;

  /// Convierte el valor recibido por `--dart-define` en un [Flavor].
  ///
  /// Lanza [ArgumentError] si el nombre no corresponde a ningun flavor: es
  /// preferible fallar al arrancar que correr con una configuracion silenciosa
  /// e incorrecta.
  static Flavor fromName(String name) {
    return Flavor.values.firstWhere(
      (flavor) => flavor.name == name,
      orElse: () => throw ArgumentError.value(
        name,
        'FLAVOR',
        'Flavor desconocido. Validos: ${Flavor.values.map((f) => f.name)}',
      ),
    );
  }
}
