import 'package:freezed_annotation/freezed_annotation.dart';

/// Personalidad del contribuyente, reducida a lo que decide la app.
///
/// El padron distingue seis personalidades, pero la app solo necesita saber
/// si detras de la cuenta hay una persona o una entidad: eso decide con que
/// Inicio arranca y si existe un perfil personal al cual volver.
enum Personhood {
  /// Persona natural (personalidades 1, 2 y 4).
  natural,

  /// Persona juridica, organismo o sucesion (personalidades 3, 5 y 6).
  legal,
}

/// Traduce el codigo de personalidad del backend.
///
/// Un codigo desconocido o ausente cuenta como [Personhood.natural], que es
/// el comportamiento que la app tenia antes de conocer la personalidad.
Personhood personhoodFromCode(String? code) => switch (code?.trim()) {
  '3' || '5' || '6' => Personhood.legal,
  _ => Personhood.natural,
};

final _rifPattern = RegExp(r'^[VEJPGC]\d{9}$');

/// El RIF como se muestra: letra y nueve digitos, **sin guiones**
/// (`J-31337166-1` -> `J313371661`).
///
/// Es la regla del diseno del 21/11 (DECISIONES, punto 10: "El RIF se
/// muestra sin guiones (V123456783)"; `fmtRif` del kit). Acepta el RIF crudo
/// o con guiones y siempre da lo mismo, asi que sirve tambien de clave: dos
/// RIF iguales escritos distinto quedan iguales.
///
/// Si no tiene la forma letra + nueve digitos se devuelve tal cual, recortado
/// y en mayusculas: mostrar lo que mando el backend es mejor que inventar un
/// formato sobre un dato que no se entiende.
String formatRif(String raw) {
  final value = raw.trim().toUpperCase();
  final compact = value.replaceAll(RegExp(r'[\s-]'), '');
  return _rifPattern.hasMatch(compact) ? compact : value;
}

/// RIF sin guiones ni espacios y en mayusculas (`J-40108440-0` ->
/// `J401084400`).
///
/// Es la forma que exige el backend en `POST /api/auth/signin/switch`. Desde
/// que [formatRif] tampoco lleva guiones casi siempre coinciden, pero esta no
/// valida la forma: limpia lo que le llegue.
String rawRif(String value) => value.replaceAll('-', '').trim().toUpperCase();

/// Quien es el contribuyente de la sesion.
///
/// Es estado de sesion, del mismo rango que `SessionController`: la cuenta es
/// **del contribuyente**, y el contribuyente puede ser una empresa. De aca
/// sale con que perfil arranca la app y que Inicio se muestra.
///
/// Lo produce la feature de auth desde `GET /api/auth/me` y se inyecta en
/// `sessionTaxpayerProvider` desde `bootstrap.dart`.
@immutable
final class TaxpayerIdentity {
  /// Crea la identidad.
  const TaxpayerIdentity({
    required this.rif,
    required this.displayName,
    required this.personhood,
    this.regimeCode,
    this.withholdingAgent = false,
  });

  /// Arma la identidad desde los valores crudos del backend.
  ///
  /// Devuelve `null` sin RIF: sin RIF no hay contribuyente que identificar, y
  /// la app se comporta como antes de conocer la identidad.
  static TaxpayerIdentity? tryParse({
    String? rif,
    String? displayName,
    String? personhoodCode,
    String? regimeCode,
    String? withholdingFlag,
  }) {
    final cleanRif = rif?.trim().toUpperCase();
    if (cleanRif == null || cleanRif.isEmpty) return null;

    final name = displayName?.trim();
    return TaxpayerIdentity(
      rif: cleanRif,
      displayName: name == null || name.isEmpty ? formatRif(cleanRif) : name,
      personhood: personhoodFromCode(personhoodCode),
      regimeCode: regimeCode?.trim(),
      withholdingAgent: withholdingFlag?.trim().toUpperCase() == 'S',
    );
  }

  /// Codigo de `tipoContribuyente` del contribuyente especial.
  ///
  /// Es el unico que cuenta como especial. El `12` ("especiales/ordinarios")
  /// no, a proposito: nadie tiene que verse como especial sin serlo.
  static const specialRegimeCode = '10';

  /// RIF crudo, sin guiones (`J313371661`).
  final String rif;

  /// Nombre completo o razon social (`nombreCompleto`).
  final String displayName;

  /// Persona o entidad.
  final Personhood personhood;

  /// Codigo de `tipoContribuyente`, o `null` si no vino.
  final String? regimeCode;

  /// `true` si es agente de retencion (`indAgenteRet == 'S'`).
  final bool withholdingAgent;

  /// `true` si es contribuyente especial.
  bool get isSpecial => regimeCode == specialRegimeCode;

  /// `true` si detras de la cuenta no hay una persona natural.
  bool get isLegalEntity => personhood == Personhood.legal;

  /// RIF formateado. Es la clave de `CompanyProfileSelection`.
  String get displayRif => formatRif(rif);

  @override
  bool operator ==(Object other) =>
      other is TaxpayerIdentity &&
      other.rif == rif &&
      other.displayName == displayName &&
      other.personhood == personhood &&
      other.regimeCode == regimeCode &&
      other.withholdingAgent == withholdingAgent;

  @override
  int get hashCode =>
      Object.hash(rif, displayName, personhood, regimeCode, withholdingAgent);

  @override
  String toString() =>
      'TaxpayerIdentity($rif, $personhood, regime: $regimeCode)';
}
