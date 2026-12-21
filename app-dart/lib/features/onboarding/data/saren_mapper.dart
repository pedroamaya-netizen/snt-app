import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/features/onboarding/data/dtos/legal_onboarding_dtos.dart';
import 'package:seniat/features/onboarding/data/dtos/saren_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';

/// Traduce la empresa de SAREN a la del negocio.
extension SarenCompanyResponseDtoMapper on SarenCompanyResponseDto {
  /// La empresa y sus personas.
  ///
  /// Lo que SAREN no trae —nombre comercial, siglas, actividad economica,
  /// inicio de actividad— queda vacio. No se completa con nada: un dato
  /// inventado en una ficha oficial es peor que un hueco.
  SarenCompany toEntity() => SarenCompany(
    profile: CompanyProfile(
      legalName: data.denominacionm.trim(),
      tradeName: '',
      rif: data.rif.trim(),
      kind: '',
      acronym: '',
      companyClass: '',
      nationality: '',
      society: '',
      office: data.oficina?.trim() ?? '',
      document: _document(),
      folio: '',
      protocol: '',
      registrationDate: TaxpayerFormat.date(data.fechacreacion) ?? '',
      incorporationDate: '',
      activityStartDate: '',
      economicActivity: '',
    ),
    people: [for (final person in data.personas) person.toEntity()],
    registry: SarenRegistry(
      number: TaxpayerFormat.clean(data.numdoctomo),
      volume: TaxpayerFormat.clean(data.tomo),
      date: switch (TaxpayerFormat.clean(data.fechacreacion)) {
        final String iso => DateTime.tryParse(iso),
        null => null,
      },
    ),
  );

  /// `Nro. 11 · Tomo 2 · Año 2021`, con lo que haya de los tres.
  String _document() => [
    if (TaxpayerFormat.clean(data.numdoctomo) case final number?)
      'Nro. $number',
    if (TaxpayerFormat.clean(data.tomo) case final volume?) 'Tomo $volume',
    if (TaxpayerFormat.clean(data.annotomo) case final year?) 'Año $year',
  ].join(' · ');
}

/// Traduce una fila de `vinculadas` de `identification-company`.
extension LinkedPersonDtoMapper on LinkedPersonDto {
  /// La persona vinculada, con la letra y el numero separados.
  ///
  /// Backend manda la letra en `tipoDocumento` y el numero sin ella en
  /// `documento`. Si el numero llegara con su letra (`V-12345678`), gana esa.
  LinkedCompanyPerson toEntity() {
    final document = (documento ?? '').trim().toUpperCase();
    final separator = document.indexOf('-');
    final letter = (tipoDocumento ?? '').trim().toUpperCase();
    final fullName = [
      nombre,
      apellido,
    ].map((part) => part?.trim() ?? '').where((p) => p.isNotEmpty).join(' ');

    return LinkedCompanyPerson(
      nationality: separator > 0
          ? document.substring(0, separator)
          : (letter.isEmpty ? 'V' : letter),
      idNumber: separator > 0 ? document.substring(separator + 1) : document,
      fullName: fullName,
      relationCode: codigoRelacion?.trim() ?? '',
      relation: sentenceCase(tipoRelacion?.trim() ?? ''),
      authorized: authorized,
    );
  }
}

/// Traduce una persona de SAREN a una persona autorizada.
extension SarenPersonDtoMapper on SarenPersonDto {
  /// La persona, con la cedula partida en letra y numero.
  ///
  /// El documento es tambien su `id`: es lo unico que la distingue dentro de
  /// la empresa. Sin documento —`identification-company` lo manda en `null`
  /// para una persona juridica accionista— queda vacio y no coincide con
  /// ninguna cedula.
  AuthorizedPerson toEntity() {
    final document = (documento ?? '').trim().toUpperCase();
    final separator = document.indexOf('-');
    final fullName = [
      nombre,
      apellido,
    ].map((part) => part?.trim() ?? '').where((p) => p.isNotEmpty).join(' ');

    return AuthorizedPerson(
      id: document,
      fullName: fullName,
      role: tipoRelacion?.trim() ?? '',
      source: AuthorizedPersonSource.saren,
      nationality: separator > 0 ? document.substring(0, separator) : 'V',
      idNumber: separator > 0 ? document.substring(separator + 1) : document,
    );
  }
}
