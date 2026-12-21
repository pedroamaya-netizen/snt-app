import 'package:flutter/foundation.dart';

/// Una empresa con la que la persona verificada tiene relacion en el padron
/// (`companies` de `process/identity` y `new-person/identity`, B-35).
///
/// La comparten la reactivacion y «Soy nuevo»: por eso vive en `core`.
@immutable
class PersonCompany {
  /// Crea la empresa.
  const PersonCompany({
    required this.rif,
    required this.legalName,
    required this.role,
    required this.activated,
  });

  /// RIF compacto (`J313371661`).
  final String rif;

  /// Razon social del padron. Si el padron no la tiene, el RIF.
  final String legalName;

  /// Relacion de la persona con la empresa, como la manda el padron
  /// (`REPRESENTANTE LEGAL`), o vacia si no vino.
  final String role;

  /// `true` si la empresa ya esta activada en el sistema nuevo. Una empresa
  /// sin activar nunca se muestra como «Vinculada».
  final bool activated;

  /// [role] con mayuscula inicial y el resto en minusculas:
  /// `Representante legal`.
  String get roleLabel {
    final text = role.trim().toLowerCase();
    if (text.isEmpty) return '';
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  bool operator ==(Object other) =>
      other is PersonCompany &&
      other.rif == rif &&
      other.legalName == legalName &&
      other.role == role &&
      other.activated == activated;

  @override
  int get hashCode => Object.hash(rif, legalName, role, activated);
}

/// Las empresas de la persona, ya leidas.
///
/// Es una clase y no una `List` suelta porque `freezed` 3.2.5 no compila con
/// un campo de coleccion: asi puede viajar en `OnboardingData`. Donde se
/// guarda, `null` es «no se pudieron leer» (no decir «sin empresas») y una
/// lista vacia es «no tiene».
@immutable
class PersonCompanies {
  /// Crea la lista.
  const PersonCompanies(this.items);

  /// Empresas, en el orden del servidor (razon social y RIF).
  final List<PersonCompany> items;

  /// `true` si alguna todavia no esta activada.
  bool get hasUnactivated => items.any((company) => !company.activated);

  /// Lee `companies` del JSON, o `null` si no vino como lista (`null` es lo
  /// que manda el servidor cuando no pudo leerlas o la identidad ya estaba
  /// confirmada).
  ///
  /// Una entrada sin `rif` se salta; una razon social en blanco pasa a ser
  /// el RIF; el cargo sale de `role.name` o, si falta, de `role.code`; y
  /// `activated` solo vale con `true`.
  static PersonCompanies? fromJson(Object? raw) {
    if (raw is! List) return null;
    final items = <PersonCompany>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final rif = _text(entry['rif']);
      if (rif.isEmpty) continue;
      final legalName = _text(entry['legalName']);
      final role = entry['role'];
      items.add(
        PersonCompany(
          rif: rif,
          legalName: legalName.isEmpty ? rif : legalName,
          role: role is Map
              ? (_text(role['name']).isEmpty
                    ? _text(role['code'])
                    : _text(role['name']))
              : '',
          activated: entry['activated'] == true,
        ),
      );
    }
    return PersonCompanies(List.unmodifiable(items));
  }

  @override
  bool operator ==(Object other) {
    if (other is! PersonCompanies || other.items.length != items.length) {
      return false;
    }
    for (var i = 0; i < items.length; i++) {
      if (other.items[i] != items[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(items);
}

String _text(Object? value) => value is String ? value.trim() : '';
