import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';

/// Mapeo de `forma30` del libro de ventas del core (guia del core §6.3) a
/// [Forma30]. Los montos en `null` (las partes de la adicional fuera de
/// ella) quedan en `null`; los demas ausentes, en 0.
abstract final class Forma30Dto {
  /// El resumen, o `null` si el core no lo manda (libros anteriores al
  /// 11/12).
  static Forma30? forma30(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return Forma30(
      contributors: _block(json['contribuyentes']),
      nonContributors: _block(json['noContribuyentes']),
      total: _block(json['total']),
    );
  }

  static Forma30Block _block(Object? json) {
    if (json is! Map<String, dynamic>) return const Forma30Block();
    return Forma30Block(
      general: _movements(json['general']),
      reduced: _movements(json['reducida']),
      additional: _movements(json['adicional']),
      exempt: _movements(json['exento']),
      fiscalDebit: bookCentsOrZero(json['debitoFiscal']),
      withheld: bookCentsOrZero(json['ivaRetenido']),
    );
  }

  static Forma30Movements _movements(Object? json) {
    if (json is! Map<String, dynamic>) return const Forma30Movements();
    return Forma30Movements(
      invoices: _line(json['facturas']),
      debitNotes: _line(json['notasDebito']),
      creditNotes: _line(json['notasCredito']),
      net: _line(json['neto']),
    );
  }

  static Forma30Line _line(Object? json) {
    if (json is! Map<String, dynamic>) return const Forma30Line();
    final general = json['ivaGeneralSobreAdicional'];
    final additional = json['ivaAdicional15'];
    return Forma30Line(
      base: bookCentsOrZero(json['baseImponible']),
      vat: bookCentsOrZero(json['impuesto']),
      vatGeneralPart: general == null ? null : bookCentsOrZero(general),
      vatAdditionalPart: additional == null
          ? null
          : bookCentsOrZero(additional),
    );
  }
}
