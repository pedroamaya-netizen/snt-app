import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/company/data/company_relations_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

/// `profile/me` de una persona juridica, con la forma que devuelve dev.
const _legalProfileJson = <String, dynamic>{
  'rif': 'J000000027',
  'lastName': 'EMPRESA DE PRUEBA C.A',
  'personhood': {'code': '3', 'description': 'PERSONA JURIDICA'},
  'legalRepresentative': {
    'rif': 'V000000027',
    'nationalId': '00000002',
    'firstName': 'CARLOS',
    'lastName': 'RIVAS',
  },
  'shareholders': [
    {
      'rif': 'V000000043',
      'nationalId': '00000004',
      'firstName': 'PERSONA',
      'lastName': 'AUTORIZADA',
      'relationDescription': 'AUTORIZADO USO INTERNET',
    },
    {
      'rif': 'J000000051',
      'lastName': 'HOLDING  SOCIA C.A',
      'relationDescription': 'SOCIO',
    },
    // Sin nombre ni documento: no hay nada que mostrar.
    {'relationDescription': 'DIRECTIVO'},
    'no es un objeto',
  ],
};

class _Source implements TaxpayerProfileSource {
  _Source(this.result);

  final Result<TaxpayerProfileDto> result;

  @override
  Future<Result<TaxpayerProfileDto>> me() async => result;

  @override
  void invalidate() {}
}

void main() {
  group('TaxpayerProfileDto', () {
    test('lee el representante y los accionistas', () {
      final dto = TaxpayerProfileDto.fromJson(_legalProfileJson);

      expect(dto.legalRepresentative?.firstName, 'CARLOS');
      expect(dto.shareholders?.items, hasLength(3));
      expect(
        dto.shareholders?.items.first.relationDescription,
        'AUTORIZADO USO INTERNET',
      );
    });

    test('sin las secciones quedan vacias, sin romper el perfil', () {
      final dto = TaxpayerProfileDto.fromJson(const {
        'rif': 'J000000027',
        'shareholders': 'no es una lista',
      });

      expect(dto.legalRepresentative, isNull);
      expect(dto.shareholders?.items, isEmpty);
    });
  });

  group('ApiCompanyRelationsRepository', () {
    test('mapea el representante; los socios del padron ya no', () async {
      final repository = ApiCompanyRelationsRepository(
        _Source(Success(TaxpayerProfileDto.fromJson(_legalProfileJson))),
      );

      final result = await repository.load();

      expect(
        (result as Success<CompanyRelations>).value,
        const CompanyRelations(
          legalRepresentative: CompanyRelatedPerson(
            name: 'CARLOS RIVAS',
            document: 'V-00***002',
            relation: 'Representante legal',
          ),
        ),
      );
    });

    test('propaga el fallo del perfil', () async {
      const failure = NetworkFailure();
      final repository = ApiCompanyRelationsRepository(
        _Source(const Error(failure)),
      );

      final result = await repository.load();

      expect((result as Error<CompanyRelations>).failure, same(failure));
    });
  });

  test('la demo trae el representante', () async {
    final result = await const DemoCompanyRelationsRepository(
      latency: Duration.zero,
    ).load();

    final relations = (result as Success<CompanyRelations>).value;
    expect(relations.legalRepresentative?.name, 'Carlos Rivas');
  });
}
