import 'package:seniat/core/error/failure.dart';

/// Resultado de una operacion que puede fallar de forma esperada.
///
/// Se consume con pattern matching exhaustivo:
///
/// ```dart
/// switch (await repository.login(email, password)) {
///   case Success(:final value):
///     // usar value
///   case Error(:final failure):
///     // mostrar failure.message
/// }
/// ```
///
/// No usamos `Either` de una libreria externa: `sealed class` + `switch` de
/// Dart 3 da exhaustividad verificada por el compilador sin dependencias.
///
/// Nota sobre el nombre [Error]: choca con `Error` de `dart:core`. Dentro de un
/// archivo que importe este, gana el nuestro (un import explicito tiene
/// prioridad sobre el implicito de `dart:core`), asi que compila y funciona.
/// Igual conviene saberlo: si alguna vez necesitas el `Error` de `dart:core` en
/// el mismo archivo, vas a tener que importarlo con prefijo.
sealed class Result<T> {
  /// Constructor const para las variantes.
  const Result();

  /// `true` si la operacion salio bien.
  bool get isSuccess => this is Success<T>;

  /// El valor si hubo exito, o `null` si fallo.
  ///
  /// Atajo para lecturas puntuales. Para manejar ambos casos usa `switch`: te
  /// obliga a contemplar el error en vez de olvidarlo.
  T? get valueOrNull => switch (this) {
    Success(:final value) => value,
    Error() => null,
  };

  /// El failure si fallo, o `null` si salio bien.
  Failure? get failureOrNull => switch (this) {
    Success() => null,
    Error(:final failure) => failure,
  };
}

/// Variante exitosa: contiene el [value] producido por la operacion.
final class Success<T> extends Result<T> {
  /// Crea un resultado exitoso.
  const Success(this.value);

  /// El valor producido.
  final T value;
}

/// Variante fallida: contiene el [failure] que explica que paso.
final class Error<T> extends Result<T> {
  /// Crea un resultado fallido.
  const Error(this.failure);

  /// El error de dominio.
  final Failure failure;
}
