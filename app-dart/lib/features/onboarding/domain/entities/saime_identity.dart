import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

part 'saime_identity.freezed.dart';

/// Lo que SAIME informo de la persona al aprobar la prueba de vida.
///
/// Cada campo es opcional: es lo que SAIME logro informar. Hoy el puente del
/// backend no reenvia esos datos (ver `docs/backend-api.md`), asi que lo
/// normal en dev es que no llegue nada. Un dato presente se muestra bloqueado
/// en "Confirma tus datos"; uno ausente se le pide a la persona.
@freezed
abstract class SaimeIdentity with _$SaimeIdentity {
  /// Crea la identidad.
  const factory SaimeIdentity({
    /// Nombres, en mayusculas: `PEDRO JOSE`.
    String? givenNames,

    /// Apellidos, en mayusculas: `CASTILLO ROJAS`.
    String? surnames,

    /// Fecha de nacimiento, sin hora.
    DateTime? birthDate,

    /// Sexo.
    Sex? sex,

    /// Codigo del catalogo `estados-civiles`: de `1` a `4`.
    String? maritalStatusCode,
  }) = _SaimeIdentity;
}
