import 'package:flutter/foundation.dart';

/// Estado de un requerimiento de la Cartelera Fiscal o de uno de sus soportes.
enum RequirementStatus {
  /// Al dia.
  valid('Vigente'),

  /// Todavia sirve pero vence pronto.
  expiringSoon('Vence pronto'),

  /// Falta presentarlo.
  pending('Pendiente'),

  /// No corresponde a este perfil fiscal.
  notApplicable('No aplica');

  const RequirementStatus(this.label);

  /// Como se rotula en la pastilla.
  final String label;

  /// `true` si el documento cuenta como "al dia".
  ///
  /// Un documento que vence pronto **sigue siendo valido**: separar esto de
  /// [valid] es lo que permite que el contador diga "8 de 10 al dia" y que la
  /// tarjeta igual muestre el aviso ambar.
  bool get isUpToDate =>
      this == RequirementStatus.valid || this == RequirementStatus.expiringSoon;
}

/// Un soporte documental de un requerimiento.
@immutable
class RequirementDocument {
  /// Crea el documento.
  const RequirementDocument({
    required this.name,
    required this.type,
    required this.status,
    required this.date,
  });

  /// Nombre que lee el usuario.
  final String name;

  /// Formato o clase ("PDF").
  final String type;

  /// Estado del soporte.
  final RequirementStatus status;

  /// Fecha de emision ya formateada.
  final String date;

  @override
  bool operator ==(Object other) =>
      other is RequirementDocument &&
      other.name == name &&
      other.type == type &&
      other.status == status &&
      other.date == date;

  @override
  int get hashCode => Object.hash(name, type, status, date);
}

/// Un par etiqueta/valor del bloque "Detalles del cumplimiento".
///
/// Es una lista de pares y no un `Map<String, String>` a proposito: la demo
/// guarda las claves en camelCase y las des-camelCasea en la vista para
/// mostrarlas, lo que produce rotulos como "estado pago". Con un par explicito,
/// el rotulo se escribe una vez, bien, en el demo source.
@immutable
class RequirementDetail {
  /// Crea el par.
  const RequirementDetail(this.label, this.value);

  /// Rotulo ("Periodo", "Estado del pago").
  final String label;

  /// Valor ya formateado.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is RequirementDetail &&
      other.label == label &&
      other.value == value;

  @override
  int get hashCode => Object.hash(label, value);
}

/// Un requerimiento obligatorio de la Cartelera Fiscal.
///
/// **Escrito a mano y no con freezed**: tiene dos campos de coleccion, y
/// `freezed` 3.2.5 genera para ellos codigo que no compila. Ver la seccion 7 de
/// CLAUDE.md.
@immutable
class PortfolioRequirement {
  /// Crea el requerimiento.
  const PortfolioRequirement({
    required this.id,
    required this.group,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.available,
    required this.current,
    this.details = const [],
    this.documents = const [],
    this.alert,
    this.notApplicableReason,
  });

  /// Identificador estable. Es la clave de la ruta de detalle.
  final String id;

  /// Numero de grupo del requerimiento, como lo numera el SENIAT.
  final int group;

  /// Titulo del requerimiento.
  final String title;

  /// Aclaracion debajo del titulo.
  final String subtitle;

  /// Estado del requerimiento.
  final RequirementStatus status;

  /// `true` si el contribuyente tiene el soporte cargado.
  final bool available;

  /// `true` si ese soporte esta vigente.
  ///
  /// Se separa de [available] porque son dos fallas distintas: no haberlo
  /// cargado nunca, y tenerlo cargado pero vencido. La tarjeta muestra las dos
  /// marcas por separado para que se vea cual de las dos falta.
  final bool current;

  /// Pares del bloque "Detalles del cumplimiento".
  final List<RequirementDetail> details;

  /// Soportes documentales.
  final List<RequirementDocument> documents;

  /// Aviso ambar, si hay algo que atender.
  final String? alert;

  /// Por que no aplica, cuando [status] es [RequirementStatus.notApplicable].
  final String? notApplicableReason;

  /// Si es el requerimiento del RIF (grupo 1), que no vence.
  bool get isTaxId => group == 1;

  @override
  bool operator ==(Object other) =>
      other is PortfolioRequirement &&
      other.id == id &&
      other.group == group &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.status == status &&
      other.available == available &&
      other.current == current &&
      listEquals(other.details, details) &&
      listEquals(other.documents, documents) &&
      other.alert == alert &&
      other.notApplicableReason == notApplicableReason;

  @override
  int get hashCode => Object.hash(
    id,
    group,
    title,
    subtitle,
    status,
    available,
    current,
    Object.hashAll(details),
    Object.hashAll(documents),
    alert,
    notApplicableReason,
  );
}

/// La Cartelera Fiscal completa de un perfil.
///
/// **Escrita a mano**, por la misma razon que [PortfolioRequirement].
///
/// Los contadores son campos derivados y se calculan aca, no en la vista: la
/// pantalla de Mi Cartelera y el Inicio muestran los mismos numeros, y si cada
/// una los sumara por su cuenta terminarian discrepando.
@immutable
class TaxPortfolio {
  /// Crea la cartelera.
  const TaxPortfolio({
    required this.ownerName,
    required this.ownerTaxId,
    required this.requirements,
  });

  /// A nombre de quien esta la cartelera.
  final String ownerName;

  /// RIF del titular.
  final String ownerTaxId;

  /// Requerimientos, en orden de grupo.
  final List<PortfolioRequirement> requirements;

  /// Requerimientos que corresponden a este perfil fiscal.
  List<PortfolioRequirement> get applicable => requirements
      .where((r) => r.status != RequirementStatus.notApplicable)
      .toList();

  /// Cuantos de los aplicables estan vigentes.
  int get fulfilled =>
      requirements.where((r) => r.status == RequirementStatus.valid).length;

  /// Cuantos requerimientos no aplican a este perfil.
  int get notApplicable => requirements.length - applicable.length;

  /// Porcentaje de cumplimiento, de 0 a 100.
  ///
  /// Sin requerimientos aplicables devuelve 100 y no lanza: un perfil sin
  /// obligaciones esta al dia, y dividir por cero seria la otra opcion.
  int get compliance => applicable.isEmpty
      ? 100
      : ((fulfilled / applicable.length) * 100).round();

  /// `true` si no queda nada por resolver.
  bool get isFullyCompliant => compliance == 100;

  /// Todos los soportes de todos los requerimientos.
  List<RequirementDocument> get documents => [
    for (final requirement in requirements) ...requirement.documents,
  ];

  /// Cuantos soportes estan al dia.
  int get documentsUpToDate =>
      documents.where((d) => d.status.isUpToDate).length;

  /// Cuantos soportes hay en total.
  int get documentsTotal => documents.length;

  /// Porcentaje de soportes al dia, de 0 a 100. Sin soportes devuelve 100.
  ///
  /// No es [compliance]: un requerimiento se cumple entero o no, y por eso
  /// la empresa puede tener 8 de 10 soportes al dia y 2 de 4 requerimientos.
  /// El resumen de la Cartelera y el Inicio cuentan soportes; Mi cartelera,
  /// requerimientos.
  int get documentsCompliance => documentsTotal == 0
      ? 100
      : ((documentsUpToDate / documentsTotal) * 100).round();

  @override
  bool operator ==(Object other) =>
      other is TaxPortfolio &&
      other.ownerName == ownerName &&
      other.ownerTaxId == ownerTaxId &&
      listEquals(other.requirements, requirements);

  @override
  int get hashCode =>
      Object.hash(ownerName, ownerTaxId, Object.hashAll(requirements));
}
