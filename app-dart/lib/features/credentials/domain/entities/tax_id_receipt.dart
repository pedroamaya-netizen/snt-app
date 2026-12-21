import 'package:freezed_annotation/freezed_annotation.dart';

part 'tax_id_receipt.freezed.dart';

/// Si el comprobante es de una persona o de una entidad.
///
/// Decide que datos fiscales lleva el documento: la cedula y el estado civil
/// son de una persona; el registro mercantil, de una empresa.
enum TaxIdReceiptKind {
  /// Persona natural.
  natural,

  /// Persona juridica, organismo o sucesion.
  legal,
}

/// El Comprobante de RIF del perfil activo, tal como lo imprime el SENIAT.
///
/// Todos los datos fiscales son nullable a proposito: `null` es "el padron
/// no lo tiene" y el comprobante no muestra ese dato. Un comprobante fiscal
/// con un dato inventado es peor que uno con un hueco.
///
/// Sin colecciones: freezed 3.2.5 no las soporta (CLAUDE.md, seccion 7).
/// Las firmas personales van en [TaxIdReceiptSignatures], escrita a mano.
@freezed
abstract class TaxIdReceipt with _$TaxIdReceipt {
  /// Crea el comprobante.
  const factory TaxIdReceipt({
    /// Persona o entidad.
    required TaxIdReceiptKind kind,

    /// Nombre o razon social.
    required String holderName,

    /// RIF formateado.
    required String taxId,

    /// `true` si es el expediente de quien inicio sesion: los endpoints de
    /// actualizacion solo escriben ese.
    required bool canUpdate,

    /// Fecha de emision, `dd/MM/yyyy`.
    String? issuedAt,

    /// Numero del comprobante (`certificateNumber`). Va en el QR.
    String? receiptNumber,

    /// Firma autorizada (`1268486930-NVF`): codigo derivado del RIF que la
    /// verificacion del QR recalcula. No es de ningun funcionario.
    String? authorizedSignature,

    /// Inscripcion en el RIF, `dd/MM/yyyy`.
    String? registeredAt,

    /// Ultima actualizacion del expediente, `dd/MM/yyyy`.
    String? lastUpdatedAt,

    /// Domicilio fiscal completo en el orden del comprobante de la web, en
    /// mayusculas. Es el mismo en la pantalla y en el PDF: la pantalla
    /// mostraba uno sin parroquia ni municipio (QA, STAPPCONTR-6).
    String? printedAddress,

    /// Actividad economica principal, `4719 — DESCRIPCION`.
    String? economicActivity,

    /// Cierre fiscal, `31/Diciembre`.
    String? fiscalYearEnd,

    /// Tipo de contribuyente del padron (`CONTRIBUYENTE NO ESPECIAL`). Sin
    /// el, el que da el regimen de la sesion.
    String? contributorType,

    /// Condicion IVA que imprime el comprobante ("Contribuyente No Especial
    /// del IVA"). Falta si el contribuyente no tiene obligaciones de IVA
    /// vigentes.
    String? vatClass,

    /// `true` si el contribuyente tiene la obligacion que lleva la retencion
    /// del 75 %; si no, el comprobante imprime la del 100 %.
    @Default(false) bool vatWithholdingObligation,

    /// Unidad de adscripcion: la gerencia regional del contribuyente.
    String? regionalOffice,

    /// Sede de la unidad de adscripcion. El comprobante la imprime despues
    /// de [regionalOffice], tras una barra.
    String? regionalHeadquarters,

    /// Nombre como lo imprime el comprobante: en mayusculas y, en una
    /// sucesion o una comuna, con esa palabra delante. Sin el, [holderName].
    String? printedHolderName,

    /// Numero del registro nacional de exportadores, si es exportador.
    String? exporterRegistrationNumber,

    /// Firmas personales que lista el comprobante, si tiene.
    TaxIdReceiptSignatures? personalSignatures,

    /// Cedula, solo persona natural.
    String? nationalId,

    /// Estado civil (`SOLTERO`), solo persona natural.
    String? maritalStatus,

    /// Fecha de nacimiento (`dd/mm/aaaa`), solo persona natural.
    String? birthDate,

    /// Nacionalidad (`VENEZUELA`), solo persona natural.
    String? nationality,

    /// Tipo de sociedad (`COMPANIA O SOCIEDAD ANONIMA`), solo persona
    /// juridica.
    String? companyType,

    /// Registro mercantil (oficina · numero), solo persona juridica.
    String? commercialRegistry,

    /// Fecha de inscripcion en el registro, solo persona juridica.
    String? registryDate,
  }) = _TaxIdReceipt;
}

/// Nombres de las firmas personales del comprobante.
///
/// **Escrita a mano**: freezed 3.2.5 genera codigo que no compila para un
/// campo de coleccion, asi que [TaxIdReceipt] guarda este envoltorio.
@immutable
class TaxIdReceiptSignatures {
  /// Crea la lista.
  const TaxIdReceiptSignatures(this.names);

  /// Los nombres, en el orden del padron.
  final List<String> names;

  @override
  bool operator ==(Object other) {
    if (other is! TaxIdReceiptSignatures) return false;
    if (other.names.length != names.length) return false;
    for (var i = 0; i < names.length; i++) {
      if (other.names[i] != names[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(names);
}
