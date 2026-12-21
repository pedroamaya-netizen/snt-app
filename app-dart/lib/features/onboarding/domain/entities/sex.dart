/// Sexo de una persona natural, como lo guarda el padron.
enum Sex {
  /// Masculino.
  male('M'),

  /// Femenino.
  female('F');

  const Sex(this.code);

  /// Codigo del padron: `M` o `F`.
  final String code;
}
