import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';

/// Mapeo de las respuestas de declaraciones de IVA del core a las entidades.
/// Se escribe a mano, como los demas DTO de listas y mapas.
abstract final class VatDeclarationDto {
  /// `GET`: `{ periodo, declaracion?, puedePresentar, puedeSustituir,
  /// motivo? }`.
  static VatDeclarationState state(Map<String, dynamic> json, String period) {
    final declaration = json['declaracion'];
    return VatDeclarationState(
      period: period,
      declaration: declaration is Map<String, dynamic>
          ? declarationOf(declaration)
          : null,
      canPresent: json['puedePresentar'] == true,
      canSubstitute: json['puedeSustituir'] == true,
      reason: json['motivo'] as String?,
    );
  }

  /// `GET` de la forma 35: `{ periodo, quincena, comprobantes,
  /// totalRetenido, declaracion?, puedePresentar, puedeSustituir, motivo? }`.
  static WithholdingDeclarationState withholdings(
    Map<String, dynamic> json,
    String period,
    Fortnight fortnight,
  ) {
    final declaration = json['declaracion'];
    return WithholdingDeclarationState(
      period: period,
      fortnight: fortnight,
      voucherCount: (json['comprobantes'] as num?)?.toInt() ?? 0,
      withheldCents: json['totalRetenido'] == null
          ? 0
          : centsOf(json['totalRetenido']),
      declaration: declaration is Map<String, dynamic>
          ? declarationOf(declaration)
          : null,
      canPresent: json['puedePresentar'] == true,
      canSubstitute: json['puedeSustituir'] == true,
      reason: json['motivo'] as String?,
    );
  }

  /// `GET` de las declaraciones de renta: `{ opciones: [{ ejercicio, forma,
  /// puedeIniciar, extemporanea?, declaracion?, motivo? }] }`. Las formas que
  /// esta version no conoce se saltan.
  static List<IslrReturnOption> islrReturnOptions(Map<String, dynamic> json) =>
      [
        for (final raw in (json['opciones'] as List<dynamic>?) ?? const [])
          if (IslrReturnForm.fromCode(
                (raw as Map<String, dynamic>)['forma']! as String,
              )
              case final form?)
            IslrReturnOption(
              year: (raw['ejercicio']! as num).toInt(),
              form: form,
              canStart: raw['puedeIniciar'] == true,
              late: raw['extemporanea'] == true,
              declaration: raw['declaracion'] is Map<String, dynamic>
                  ? declarationOf(raw['declaracion'] as Map<String, dynamic>)
                  : null,
              reason: raw['motivo'] as String?,
            ),
      ];

  /// El borrador de renta: `{ id, ejercicio, forma, secciones: [{ id,
  /// titulo, casillas: [{ numero, etiqueta, valor, editable, ayuda? }] }],
  /// totalAPagar, credito, puedeRegistrar, motivo? }`.
  static IslrReturnDraft islrReturnDraft(Map<String, dynamic> json) =>
      IslrReturnDraft(
        id: json['id']! as String,
        year: (json['ejercicio']! as num).toInt(),
        form:
            IslrReturnForm.fromCode(json['forma']! as String) ??
            (throw const FormatException('forma de renta desconocida')),
        sections: [
          for (final raw in json['secciones']! as List<dynamic>)
            IslrReturnSection(
              id: (raw as Map<String, dynamic>)['id']! as String,
              title: raw['titulo']! as String,
              casillas: [
                for (final c in raw['casillas']! as List<dynamic>)
                  IslrReturnCasilla(
                    number: '${(c as Map<String, dynamic>)['numero']!}',
                    label: c['etiqueta']! as String,
                    valueCents: centsOf(c['valor']),
                    editable: c['editable'] == true,
                    help: c['ayuda'] as String?,
                  ),
              ],
            ),
        ],
        payableCents: centsOf(json['totalAPagar']),
        creditCents: centsOf(json['credito']),
        canRegister: json['puedeRegistrar'] == true,
        reason: json['motivo'] as String?,
      );

  /// `GET` de la forma 99019: `{ periodo, declaracion?, puedePresentar,
  /// extemporanea, motivo? }`.
  static DppDeclarationState dpp(Map<String, dynamic> json, String period) {
    final declaration = json['declaracion'];
    return DppDeclarationState(
      period: period,
      declaration: declaration is Map<String, dynamic>
          ? declarationOf(declaration)
          : null,
      canPresent: json['puedePresentar'] == true,
      late: json['extemporanea'] == true,
      reason: json['motivo'] as String?,
    );
  }

  /// El calculo de la forma 99019: `{ moneda, salarioMinimoDivisa,
  /// tasaCambio, numeroEmpleados, baseMinima, sueldosDeclarados?,
  /// baseImponible, alicuota, impuesto, motivo? }`.
  static DppCalculation dppCalculation(Map<String, dynamic> json) {
    final salaries = json['sueldosDeclarados'];
    return DppCalculation(
      currency: (json['moneda'] as String?) ?? 'USD',
      minimumWageForeign: json['salarioMinimoDivisa']! as num,
      exchangeRate: json['tasaCambio']! as num,
      employees: (json['numeroEmpleados']! as num).toInt(),
      minimumBaseCents: centsOf(json['baseMinima']),
      declaredSalariesCents: salaries == null ? null : centsOf(salaries),
      taxableBaseCents: centsOf(json['baseImponible']),
      ratePercent: json['alicuota']! as num,
      taxCents: centsOf(json['impuesto']),
      reason: json['motivo'] as String?,
    );
  }

  /// `GET` de la forma 99021: `{ periodo, quincena, items: [{ descripcion,
  /// alicuota, cantidadOperaciones, baseImponible }], impuesto, declaracion?,
  /// puedePresentar, puedeComplementar, motivo? }`.
  static IgtfDeclarationState igtf(
    Map<String, dynamic> json,
    String period,
    Fortnight fortnight,
  ) {
    final declaration = json['declaracion'];
    return IgtfDeclarationState(
      period: period,
      fortnight: fortnight,
      items: [
        for (final item in (json['items'] as List<dynamic>?) ?? const [])
          IgtfItem(
            description:
                (item as Map<String, dynamic>)['descripcion']! as String,
            rate: item['alicuota']! as num,
            operations: (item['cantidadOperaciones']! as num).toInt(),
            baseCents: centsOf(item['baseImponible']),
          ),
      ],
      taxCents: json['impuesto'] == null ? 0 : centsOf(json['impuesto']),
      declaration: declaration is Map<String, dynamic>
          ? declarationOf(declaration)
          : null,
      canPresent: json['puedePresentar'] == true,
      canSupplement: json['puedeComplementar'] == true,
      reason: json['motivo'] as String?,
    );
  }

  /// Una declaracion: `{ id, periodo, estado, montoAPagar, fechaPresentacion,
  /// numeroPlanilla?, sustitutiva? }`. Un estado desconocido es un
  /// `FormatException`: sin el no se sabe si falta pagar.
  static VatDeclaration declarationOf(Map<String, dynamic> json) {
    final code = json['estado']! as String;
    return VatDeclaration(
      id: json['id']! as String,
      period: json['periodo']! as String,
      status:
          VatDeclarationStatus.fromCode(code) ??
          (throw FormatException('estado desconocido: $code')),
      amountCents: centsOf(json['montoAPagar']),
      submittedAt: DateTime.parse(json['fechaPresentacion']! as String),
      formNumber: json['numeroPlanilla'] as String?,
      isSubstitute: json['sustitutiva'] == true,
    );
  }
}
