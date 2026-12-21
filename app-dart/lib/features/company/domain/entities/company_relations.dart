import 'package:flutter/foundation.dart';

/// Una persona relacionada con la empresa: el representante legal del padron
/// o una persona vinculada en el SAREN (accionista, presidente…).
///
/// Sin beneficiario final ni estado de cuenta, porque el backend no los
/// informa. La participacion, solo si el SAREN la manda.
@immutable
class CompanyRelatedPerson {
  /// Crea la persona.
  const CompanyRelatedPerson({
    required this.name,
    required this.relation,
    this.document,
    this.shareholding,
  });

  /// Nombre completo, o la razon social si es otra empresa.
  final String name;

  /// Documento ya formateado (cedula enmascarada o RIF), si llego.
  final String? document;

  /// Relacion con la empresa, ya en oracion ("Accionista", "Presidente").
  final String relation;

  /// Participacion en porcentaje (`25.5`), si el SAREN la informa. Hoy
  /// nunca llega.
  final num? shareholding;

  @override
  bool operator ==(Object other) =>
      other is CompanyRelatedPerson &&
      other.name == name &&
      other.document == document &&
      other.relation == relation &&
      other.shareholding == shareholding;

  @override
  int get hashCode => Object.hash(name, document, relation, shareholding);
}

/// El representante legal de la empresa, segun el padron.
///
/// Hasta el 2026-12-07 traia tambien los socios, directivos y autorizados del
/// padron; desde T4 la pestaña Accionistas lee el SAREN
/// ([CompanyShareholders]).
@immutable
class CompanyRelations {
  /// Crea las relaciones.
  const CompanyRelations({this.legalRepresentative});

  /// Representante legal, si el padron lo tiene.
  final CompanyRelatedPerson? legalRepresentative;

  @override
  bool operator ==(Object other) =>
      other is CompanyRelations &&
      other.legalRepresentative == legalRepresentative;

  @override
  int get hashCode => legalRepresentative.hashCode;
}

/// Las personas vinculadas a la empresa en el SAREN.
///
/// **Escrita a mano** con `@immutable`: tiene una lista, y `freezed` 3.2.5
/// genera para esos casos codigo que no compila.
@immutable
class CompanyShareholders {
  /// Crea la lista.
  const CompanyShareholders({required this.people, this.inRegistry = true});

  /// La empresa no aparece en el SAREN: no hay de donde leer accionistas.
  static const notInRegistry = CompanyShareholders(
    people: [],
    inRegistry: false,
  );

  /// En el orden del SAREN. Vacia si no hay o si la empresa no esta ahi.
  final List<CompanyRelatedPerson> people;

  /// `false` si el SAREN no tiene registrada la empresa.
  final bool inRegistry;

  @override
  bool operator ==(Object other) =>
      other is CompanyShareholders &&
      other.inRegistry == inRegistry &&
      listEquals(other.people, people);

  @override
  int get hashCode => Object.hash(inRegistry, Object.hashAll(people));
}
