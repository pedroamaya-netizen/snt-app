import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

void main() {
  group('CatalogEntryDto.toEntity', () {
    test('lee codigo y descripcion del JSON real de dev', () {
      final dto = CatalogEntryDto.fromJson(const {
        'codigo': '01',
        'descripcion': 'LIBERTADOR',
        'terminal': true,
      });

      expect(
        dto.toEntity(),
        const CatalogOption(code: '01', label: 'LIBERTADOR'),
      );
    });

    test('recorta espacios del CHAR del padron', () {
      const dto = CatalogEntryDto(codigo: ' 001 ', descripcion: ' CARACAS ');

      expect(
        dto.toEntity(),
        const CatalogOption(code: '001', label: 'CARACAS'),
      );
    });

    test('sin codigo no hay opcion', () {
      expect(const CatalogEntryDto(descripcion: 'X').toEntity(), isNull);
      expect(const CatalogEntryDto(codigo: '  ').toEntity(), isNull);
    });

    test('sin descripcion muestra el codigo', () {
      // Las zonas postales vienen asi: el codigo es lo que se lee.
      expect(
        const CatalogEntryDto(codigo: '1010').toEntity(),
        const CatalogOption(code: '1010', label: '1010'),
      );
    });
  });
}
