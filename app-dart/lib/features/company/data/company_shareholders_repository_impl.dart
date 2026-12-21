import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/features/company/data/company_shareholders_api.dart';
import 'package:seniat/features/company/data/company_shareholders_dto.dart';
import 'package:seniat/features/company/domain/company_shareholders_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

/// Mapeo de la lista del SAREN.
extension CompanyShareholdersMapping on CompanyShareholdersDto {
  /// Las personas para mostrar, en el orden del SAREN. Una sin nombre ni
  /// documento se descarta: no hay nada que mostrar de ella.
  CompanyShareholders toEntity() => CompanyShareholders(
    people: [for (final person in personas) ?person.toPerson()],
  );
}

/// Mapeo de una persona del SAREN.
extension CompanyShareholderMapping on CompanyShareholderDto {
  /// Relacion de una persona que llega sin ella.
  static const unknownRelation = 'Relacionado';

  /// La persona, o `null` si no trae nombre ni documento.
  ///
  /// La cedula se enmascara como en «Personas y accesos» (`V-12***678`); el
  /// documento de una empresa vinculada va completo. Los textos del SAREN
  /// llegan en mayusculas y se muestran asi, como los del padron.
  CompanyRelatedPerson? toPerson() {
    final document = _document();
    final names = [
      TaxpayerFormat.clean(nombre),
      TaxpayerFormat.clean(apellido),
    ].nonNulls;
    if (names.isEmpty && document == null) return null;
    final relation = TaxpayerFormat.clean(tipoRelacion);
    return CompanyRelatedPerson(
      name: names.isEmpty ? document! : names.join(' '),
      document: document,
      relation: relation == null ? unknownRelation : companyCargoName(relation),
      shareholding: porcentajeAccionario,
    );
  }

  String? _document() {
    final letter = TaxpayerFormat.clean(tipoDocumento)?.toUpperCase();
    final number = TaxpayerFormat.clean(documento)?.replaceAll(
      RegExp(r'[\s.-]'),
      '',
    );
    if (number == null) return null;
    if (letter == null) return number;
    final document = '$letter-$number';
    // Con menos de seis digitos la mascara dejaria todo a la vista.
    final person = letter == 'V' || letter == 'E';
    return person && number.length >= 6 ? maskDocument(document) : document;
  }
}

/// [CompanyShareholdersRepository] sobre `tax-payer`.
class ApiCompanyShareholdersRepository
    implements CompanyShareholdersRepository {
  /// Crea el repositorio.
  const ApiCompanyShareholdersRepository(this._api);

  final CompanyShareholdersApi _api;

  /// `code` del 404 de una empresa que el SAREN no tiene. El otro 404
  /// (`TAXPAYER_NOT_FOUND`) si es un error.
  static const notInRegistryCode = 'COMPANY_SHAREHOLDERS_NOT_FOUND';

  @override
  Future<Result<CompanyShareholders>> load() async {
    try {
      final json = await _api.shareholders() as Map<String, dynamic>;
      return Success(CompanyShareholdersDto.fromJson(json).toEntity());
    } on DioException catch (exception) {
      return switch (failureFrom(exception)) {
        NotFoundFailure(code: notInRegistryCode) => const Success(
          CompanyShareholders.notInRegistry,
        ),
        final failure => Error(failure),
      };
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// [CompanyShareholdersRepository] del modo `USE_FAKE_AUTH`.
///
/// **No inventa datos**: devuelve el ejemplo de la guia de backend.
class DemoCompanyShareholdersRepository
    implements CompanyShareholdersRepository {
  /// Crea el repositorio. [latency] simula la red; cero en los tests.
  const DemoCompanyShareholdersRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada.
  final Duration latency;

  /// El ejemplo «200 - con accionistas» de la guia (2026-12-07).
  static const example = <String, dynamic>{
    'personas': [
      {
        'tipoDocumento': 'V',
        'documento': '12345678',
        'nombre': 'ANA',
        'apellido': 'PEREZ',
        'tipoRelacion': 'Accionista',
        'porcentajeAccionario': null,
      },
      {
        'tipoDocumento': 'E',
        'documento': '8765432',
        'nombre': 'LUIS',
        'apellido': 'GOMEZ',
        'tipoRelacion': 'Presidente',
        'porcentajeAccionario': null,
      },
    ],
  };

  @override
  Future<Result<CompanyShareholders>> load() async {
    await Future<void>.delayed(latency);
    return Success(CompanyShareholdersDto.fromJson(example).toEntity());
  }
}
