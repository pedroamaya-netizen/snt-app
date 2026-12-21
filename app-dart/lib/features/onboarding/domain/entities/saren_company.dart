import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';

/// Una empresa tal como la encontro SAREN, con las personas que registra.
///
/// [people] es contra quien se compara la cedula en los pasos siguientes del
/// camino B: en SAREN la empresa ya existe, pero en el SENIAT todavia no, asi
/// que no hay otra fuente de quien puede activarla. Puede venir vacia: hay
/// empresas en SAREN sin ninguna persona cargada.
///
/// **Escrita a mano y no con freezed** por el campo [people]: freezed 3.2.5
/// genera codigo que no compila con campos de coleccion (ver CLAUDE.md).
@immutable
class SarenCompany {
  /// Crea la empresa.
  const SarenCompany({
    required this.profile,
    this.people = const [],
    this.registry,
  });

  /// Datos de la empresa en el registro.
  final CompanyProfile profile;

  /// Personas relacionadas con la empresa en SAREN.
  final List<AuthorizedPerson> people;

  /// Datos crudos del registro mercantil, para precargar la inscripcion de
  /// la empresa en el camino B. `null` en las empresas de demo.
  final SarenRegistry? registry;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SarenCompany &&
          other.profile == profile &&
          other.registry == registry &&
          _samePeople(other.people, people);

  @override
  int get hashCode => Object.hash(profile, registry, Object.hashAll(people));

  static bool _samePeople(List<AuthorizedPerson> a, List<AuthorizedPerson> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Lo que SAREN sabe del documento de registro de la empresa, sin formatear.
///
/// [CompanyProfile.document] ya los junta en un texto para mostrar; la
/// inscripcion necesita cada uno por separado.
@immutable
class SarenRegistry {
  /// Crea los datos.
  const SarenRegistry({this.number, this.volume, this.date});

  /// Numero del documento (`numdoctomo`).
  final String? number;

  /// Tomo.
  final String? volume;

  /// Fecha del registro (`fechacreacion`).
  final DateTime? date;

  @override
  bool operator ==(Object other) =>
      other is SarenRegistry &&
      other.number == number &&
      other.volume == volume &&
      other.date == date;

  @override
  int get hashCode => Object.hash(number, volume, date);
}
