import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';

/// Traduccion de las respuestas de la retencion de ISLR a entidades.
abstract final class IslrWithholdingDto {
  /// `{ documentoId, estado: PENDIENTE|EMITIDO|NO_APLICA, documento?:
  /// { numero }, beneficiario: { rif, nombre }, conceptos: [{ codigo,
  /// descripcion, porcentajes }], comprobante?, motivo? }`.
  static IslrWithholdingState state(Map<String, dynamic> json) {
    final raw = json['comprobante'];
    return IslrWithholdingState(
      documentId: json['documentoId']! as String,
      status: switch (json['estado']) {
        'EMITIDO' => IslrStatus.issued,
        'PENDIENTE' => IslrStatus.pending,
        _ => IslrStatus.notApplicable,
      },
      beneficiary: party(json['beneficiario']! as Map<String, dynamic>),
      documentNumber:
          (json['documento'] as Map<String, dynamic>?)?['numero'] as String?,
      concepts: [
        for (final item in (json['conceptos'] as List<dynamic>?) ?? const [])
          IslrConcept(
            code: (item as Map<String, dynamic>)['codigo']! as String,
            description: item['descripcion']! as String,
            percentages: [
              for (final p in item['porcentajes']! as List<dynamic>)
                (p as num).toInt(),
            ],
          ),
      ],
      voucher: raw is Map<String, dynamic> ? voucher(raw) : null,
      reason: json['motivo'] as String?,
    );
  }

  /// `{ base, porcentaje, bruto, sustraendo, retenido }` (bolivares).
  static IslrCalculation calculation(Map<String, dynamic> json) =>
      IslrCalculation(
        baseCents: centsOf(json['base']),
        percentage: (json['porcentaje']! as num).toInt(),
        grossCents: centsOf(json['bruto']),
        subtrahendCents: centsOf(json['sustraendo']),
        withheldCents: centsOf(json['retenido']),
      );

  /// `{ id, numero, fechaEmision, concepto: { codigo, descripcion },
  /// beneficiario, base, porcentaje, bruto, sustraendo, retenido }`.
  static IslrVoucher voucher(Map<String, dynamic> json) {
    final concept = json['concepto']! as Map<String, dynamic>;
    return IslrVoucher(
      id: json['id']! as String,
      number: json['numero']! as String,
      issuedAt: DateTime.parse(json['fechaEmision']! as String),
      conceptCode: concept['codigo']! as String,
      conceptDescription: concept['descripcion']! as String,
      calculation: calculation(json),
      beneficiary: party(json['beneficiario']! as Map<String, dynamic>),
    );
  }

  /// `{ rif, nombre }`.
  static WithholdingParty party(Map<String, dynamic> json) => WithholdingParty(
    taxId: ((json['rif'] as String?) ?? '').replaceAll('-', ''),
    name: (json['nombre'] as String?) ?? '',
  );
}
