import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'company_organisation.freezed.dart';

/// Un accionista de la empresa.
@freezed
abstract class CompanyShareholder with _$CompanyShareholder {
  /// Crea el accionista.
  const factory CompanyShareholder({
    /// Nombre completo.
    required String name,

    /// Documento de identidad.
    required String document,

    /// Participacion ya formateada.
    required String share,

    /// `true` si esta declarado como beneficiario final.
    required bool isBeneficialOwner,

    /// Estado de su cuenta digital.
    required String accountStatus,
  }) = _CompanyShareholder;

  const CompanyShareholder._();

  /// `true` si ya tiene su cuenta digital activa.
  bool get hasActiveAccount => accountStatus == 'Activa';
}

/// Un representante legal de la empresa.
@freezed
abstract class CompanyRepresentative with _$CompanyRepresentative {
  /// Crea el representante.
  const factory CompanyRepresentative({
    /// Nombre completo.
    required String name,

    /// Documento de identidad.
    required String document,

    /// Cargo.
    required String position,

    /// Vigencia del poder.
    required String term,

    /// Estado de su cuenta digital.
    required String accountStatus,
  }) = _CompanyRepresentative;
}

/// Un establecimiento de la empresa: su sede (el domicilio fiscal) o una
/// sucursal.
///
/// Sale de las direcciones del padron (`GET /api/taxpayers/addresses/me`).
/// El padron no guarda un nombre ni el estado de la cartelera de cada uno:
/// [name] lo arma la app con el tipo y la ciudad.
@freezed
abstract class Establishment with _$Establishment {
  /// Crea el establecimiento.
  const factory Establishment({
    /// Identificador de la fila en el padron.
    required String id,

    /// "Sede principal", o el tipo con la ciudad ("Sucursal, Maracay").
    required String name,

    /// `true` en la sede: el domicilio fiscal.
    required bool isMain,

    /// Tipo para la etiqueta: "Principal", "Sucursal" o el que diga el
    /// padron.
    required String kind,

    /// Direccion en una linea.
    required String address,

    /// Punto de referencia, si lo tiene.
    String? reference,

    /// Telefono principal, si lo tiene.
    String? phone,

    /// Correo de esa direccion, si lo tiene.
    String? email,
  }) = _Establishment;
}

/// La estructura societaria: accionistas, representantes y beneficiarios.
///
/// **Escrita a mano** con `@immutable`: tiene colecciones, y `freezed` 3.2.5
/// genera para esos casos codigo que no compila.
@immutable
class CompanyStructure {
  /// Crea la estructura.
  const CompanyStructure({
    required this.shareholders,
    required this.representatives,
    required this.beneficialOwnersUpdatedAt,
  });

  /// Accionistas.
  final List<CompanyShareholder> shareholders;

  /// Representantes legales.
  final List<CompanyRepresentative> representatives;

  /// Cuando se declararon los beneficiarios finales.
  final String beneficialOwnersUpdatedAt;

  /// Los accionistas declarados como beneficiarios finales.
  List<CompanyShareholder> get beneficialOwners =>
      shareholders.where((s) => s.isBeneficialOwner).toList();

  /// `true` si todos los accionistas tienen su cuenta digital activa.
  ///
  /// Es lo que el Inicio informa como "1 accionista con onboarding pendiente":
  /// vive aca para que las dos pantallas no lo cuenten distinto.
  bool get allShareholdersOnboarded =>
      shareholders.every((s) => s.hasActiveAccount);

  @override
  bool operator ==(Object other) =>
      other is CompanyStructure &&
      listEquals(other.shareholders, shareholders) &&
      listEquals(other.representatives, representatives) &&
      other.beneficialOwnersUpdatedAt == beneficialOwnersUpdatedAt;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(shareholders),
    Object.hashAll(representatives),
    beneficialOwnersUpdatedAt,
  );
}
