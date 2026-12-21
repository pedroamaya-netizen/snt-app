import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

part 'personal_data.freezed.dart';

/// Estado civil, con los codigos que acepta `new-person/registration`.
enum MaritalStatus {
  /// Soltero.
  single(1, 'Soltero(a)'),

  /// Casado.
  married(2, 'Casado(a)'),

  /// Viudo.
  widowed(3, 'Viudo(a)'),

  /// Divorciado.
  divorced(4, 'Divorciado(a)'),

  /// Concubinato.
  cohabiting(5, 'Concubinato');

  const MaritalStatus(this.code, this.label);

  /// Codigo del contrato: un entero de 1 a 5.
  final int code;

  /// Texto para la persona.
  final String label;
}

/// Datos personales de "Soy nuevo" para `new-person/registration`.
///
/// El servidor solo los usa para completar lo que SAIME no devolvio: si SAIME
/// trae un dato, gana el de SAIME. En dev, mientras este activo
/// `ACCEPT_UNVERIFIED_CERTIFICATION`, se descarta todo lo de SAIME y valen
/// estos. La app los pide siempre (Ezequiel, 2026-11-11).
@freezed
abstract class PersonalData with _$PersonalData {
  /// Crea los datos.
  const factory PersonalData({
    /// Primer nombre.
    required String firstName,

    /// Primer apellido.
    required String firstSurname,

    /// Fecha de nacimiento, sin hora. Real y no futura.
    required DateTime birthDate,

    /// Sexo.
    required Sex sex,

    /// Estado civil.
    required MaritalStatus maritalStatus,

    /// Segundo nombre, si tiene.
    String? secondName,

    /// Segundo apellido, si tiene.
    String? secondSurname,
  }) = _PersonalData;
}
