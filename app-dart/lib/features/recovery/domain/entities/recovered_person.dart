import 'package:flutter/foundation.dart';
import 'package:seniat/core/identity/person_company.dart';

/// Quien recupera sus datos, despues de validar su rostro con el SAIME.
@immutable
class RecoveredPerson {
  /// Crea la persona.
  const RecoveredPerson({
    required this.fullName,
    required this.rif,
    required this.email,
    required this.phone,
    this.username,
    this.companies,
  });

  /// Nombre completo, para mostrar.
  final String fullName;

  /// RIF sin separadores. Desde el 12/11 ya no es su usuario. Vacio en
  /// "Recuperar mis datos": `/api/recovery/identity` dejo de mandarlo
  /// (backend `1b3b9374`).
  final String rif;

  /// Correo registrado, entero.
  final String email;

  /// Telefono registrado, entero.
  final String phone;

  /// Usuario de siempre, con el que ingresa. "Recuperar mis datos" lo recibe
  /// desde backend `1b3b9374`; la reactivacion todavia no (punto 6 del
  /// flujo 4 de `docs/backend-pendientes.md`). Sin el, la app no lo muestra.
  final String? username;

  /// Empresas de la persona en el padron (B-35), o `null` si no se
  /// pudieron leer o no aplica ("Recuperar mis datos").
  final PersonCompanies? companies;

  /// Primer nombre, para saludar.
  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// Copia con el contacto que cambio.
  RecoveredPerson copyWith({
    String? email,
    String? phone,
    PersonCompanies? companies,
  }) => RecoveredPerson(
    fullName: fullName,
    rif: rif,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    username: username,
    companies: companies ?? this.companies,
  );

  @override
  bool operator ==(Object other) =>
      other is RecoveredPerson &&
      other.fullName == fullName &&
      other.rif == rif &&
      other.email == email &&
      other.phone == phone &&
      other.username == username &&
      other.companies == companies;

  @override
  int get hashCode =>
      Object.hash(fullName, rif, email, phone, username, companies);
}
