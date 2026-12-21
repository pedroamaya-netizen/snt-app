import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/relationship_format.dart';

/// Una fila del claim `empresas` de `/api/auth/me`, ya sin la forma del DTO.
///
/// Es un record y no una clase porque solo viaja de `data` a
/// [SessionCompany.fromRelations]: nadie mas lo guarda.
typedef CompanyRelation = ({String? rif, String? legalName, String? relation});

final _companyRif = RegExp(r'^[JG]\d{9}$');

/// Empresa a la que la sesion puede cambiarse con `signin-switch`.
///
/// Escrita a mano y no con freezed: [relations] es una coleccion (ver trampas
/// de CLAUDE.md).
@immutable
final class SessionCompany {
  /// Crea la empresa.
  const SessionCompany({
    required this.rif,
    required this.legalName,
    required this.relations,
  });

  /// Agrupa las relaciones del claim en una empresa por RIF.
  ///
  /// El backend manda una fila por relacion: la misma empresa aparece como
  /// DIRECTIVO y como SOCIO, y mezcla personas naturales (V/E) que no tienen
  /// panel de empresa. Se quedan solo los RIF `J` y `G`, en el orden en que
  /// llegan, con sus relaciones sin repetir y con mayuscula inicial.
  static List<SessionCompany> fromRelations(
    Iterable<CompanyRelation> relations,
  ) {
    final byRif = <String, ({String name, List<String> relations})>{};
    for (final row in relations) {
      final rif = rawRif(row.rif ?? '');
      if (!_companyRif.hasMatch(rif)) continue;

      final entry = byRif.putIfAbsent(
        rif,
        () => (name: _clean(row.legalName) ?? formatRif(rif), relations: []),
      );
      final relation = _sentenceCase(_clean(row.relation));
      if (relation != null && !entry.relations.contains(relation)) {
        entry.relations.add(relation);
      }
    }
    return [
      for (final MapEntry(:key, :value) in byRif.entries)
        SessionCompany(
          rif: key,
          legalName: value.name,
          relations: List.unmodifiable(value.relations),
        ),
    ];
  }

  /// Recorta, colapsa espacios y trata la cadena `"null"` como ausencia.
  static String? _clean(String? value) {
    final text = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text == null || text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }
    return text;
  }

  static String? _sentenceCase(String? value) {
    if (value == null) return null;
    final lower = value.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  /// RIF crudo (`J401084400`).
  final String rif;

  /// Razon social.
  final String legalName;

  /// Relaciones del usuario de origen con la empresa ("Directivo").
  final List<String> relations;

  /// RIF formateado (`J401084400`). Es la clave de
  /// `CompanyProfileSelection`.
  String get displayRif => formatRif(rif);

  /// Relaciones en una linea ("Directivo · Socio").
  String get relationsLabel => relations.join(' · ');

  /// El rol que muestra el diseño, uno solo ("Accionista"). Ver
  /// [companyRoleLabel].
  String get roleLabel => companyRoleLabel(relations);

  @override
  bool operator ==(Object other) =>
      other is SessionCompany &&
      other.rif == rif &&
      other.legalName == legalName &&
      _sameList(other.relations, relations);

  @override
  int get hashCode => Object.hash(rif, legalName, Object.hashAll(relations));

  @override
  String toString() => 'SessionCompany($rif, $relations)';
}

/// Los cargos del catalogo de relaciones (01 a 09), en su orden, con el
/// nombre que les da el diseño del 21/11.
///
/// El diseño tiene un solo rol por empresa: Accionista, Representante legal o
/// Autorizado. Los demas cargos conservan su nombre (decidido por Ezequiel el
/// 2026-11-22).
const _roleNames = <String, String>{
  'REPRESENTANTE LEGAL': 'Representante legal',
  'SOCIO': 'Accionista',
  'DIRECTIVO': 'Directivo',
  'COMISARIO': 'Comisario',
  'ADMINISTRADOR': 'Administrador',
  'AUTORIZADO USO INTERNET': 'Autorizado',
  'PAGADOR AUTORIZADO': 'Pagador autorizado',
  'APODERADO': 'Apoderado',
  'VOCERO CUENTADANTE': 'Vocero cuentadante',
};

/// Un solo rol para varias relaciones con la misma empresa: el del cargo de
/// menor codigo, como el claim `cargo` del token de `signin-switch`. Un cargo
/// que no esta en el catalogo va despues, con su nombre; sin ninguno, vacio.
String companyRoleLabel(Iterable<String> relations) {
  final keys = _roleNames.keys.toList();
  String? best;
  var bestRank = keys.length + 1;
  for (final relation in relations) {
    final key = _roleKey(relation);
    final rank = keys.indexOf(key);
    final effective = rank < 0 ? keys.length : rank;
    if (best == null || effective < bestRank) {
      best = _roleNames[key] ?? relation.trim();
      bestRank = effective;
    }
  }
  return best ?? '';
}

/// El nombre de un cargo del catalogo, el mismo en todas las vistas:
/// `SOCIO` es «Accionista» y `AUTORIZADO USO INTERNET` es «Autorizado». Un
/// cargo que no esta en el catalogo pasa a oracion.
///
/// La empresa mostraba «Socio» y la persona «Accionista» (QA,
/// STAPPCONTR-2): todo nombre de cargo que llega del backend pasa por aca.
String companyCargoName(String description) =>
    _roleNames[_roleKey(description)] ?? sentenceCase(description.trim());

/// [relation] como clave de [_roleNames]: mayusculas y espacios simples.
String _roleKey(String relation) =>
    relation.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');

/// Cuenta desde la que se hizo el switch, a la que vuelve `signin-back`.
///
/// `/api/auth/me` en modo empresa solo trae `origenUsername`. El nombre, el
/// RIF y si es una empresa salen del snapshot que guarda la app al hacer el
/// primer switch (`SessionOriginStore`).
@immutable
final class SessionOrigin {
  /// Crea el origen.
  const SessionOrigin({
    required this.username,
    this.displayName,
    this.rif,
    this.isLegalEntity = false,
  });

  /// Lee el snapshot guardado. Devuelve `null` si no tiene la forma esperada.
  static SessionOrigin? tryParse(Object? json) {
    if (json is! Map) return null;
    final username = json['username'];
    if (username is! String || username.isEmpty) return null;
    final displayName = json['displayName'];
    final rif = json['rif'];
    return SessionOrigin(
      username: username,
      displayName: displayName is String ? displayName : null,
      rif: rif is String ? rif : null,
      isLegalEntity: json['isLegalEntity'] == true,
    );
  }

  /// Usuario del portal (`origenUsername`).
  final String username;

  /// Nombre o razon social, si se conoce.
  final String? displayName;

  /// RIF crudo, si se conoce.
  final String? rif;

  /// `true` si el origen es una empresa (su "perfil" no es personal).
  final bool isLegalEntity;

  /// Como se nombra el origen en "Volver a ...".
  String get label => displayName ?? 'Mi cuenta ($username)';

  /// Completa este origen con [snapshot] si es del mismo usuario.
  ///
  /// Un snapshot de otro usuario es residuo de otra sesion y se ignora.
  SessionOrigin mergedWith(SessionOrigin? snapshot) =>
      snapshot != null && snapshot.username == username ? snapshot : this;

  /// Forma en la que se guarda.
  Map<String, Object?> toJson() => {
    'username': username,
    'displayName': displayName,
    'rif': rif,
    'isLegalEntity': isLegalEntity,
  };

  @override
  bool operator ==(Object other) =>
      other is SessionOrigin &&
      other.username == username &&
      other.displayName == displayName &&
      other.rif == rif &&
      other.isLegalEntity == isLegalEntity;

  @override
  int get hashCode => Object.hash(username, displayName, rif, isLegalEntity);

  @override
  String toString() => 'SessionOrigin($username)';
}

/// Lo que la sesion sabe de sus empresas y de su origen.
///
/// Vive aparte de `TaxpayerIdentity` a proposito: la identidad dice quien es
/// el contribuyente; esto dice a donde puede ir y de donde vino.
@immutable
final class SessionLinks {
  /// Crea los vinculos.
  const SessionLinks({this.companies = const [], this.origin});

  /// Sin empresas ni origen. Es el default sin sesion.
  static const none = SessionLinks();

  /// Empresas del usuario de **origen** (en un token de switch, siguen siendo
  /// las de quien hizo el cambio).
  final List<SessionCompany> companies;

  /// Cuenta a la que se vuelve, o `null` si la sesion no viene de un switch.
  final SessionOrigin? origin;

  /// `true` si la sesion actual es un switch.
  bool get isSwitched => origin != null;

  /// Empresas que ofrece el selector: todas menos la cuenta de origen.
  List<SessionCompany> selectable({required String? homeRif}) => [
    for (final company in companies)
      if (company.rif != homeRif) company,
  ];

  /// Razon social de la empresa con este RIF crudo, si esta en la lista.
  String? nameOf(String rawRif) {
    for (final company in companies) {
      if (company.rif == rawRif) return company.legalName;
    }
    return null;
  }

  /// Copia con otro [origin].
  SessionLinks withOrigin(SessionOrigin? origin) =>
      SessionLinks(companies: companies, origin: origin);

  @override
  bool operator ==(Object other) =>
      other is SessionLinks &&
      other.origin == origin &&
      _sameList(other.companies, companies);

  @override
  int get hashCode => Object.hash(origin, Object.hashAll(companies));

  @override
  String toString() => 'SessionLinks(${companies.length}, origin: $origin)';
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
