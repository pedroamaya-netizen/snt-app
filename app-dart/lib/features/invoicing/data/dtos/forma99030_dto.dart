import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';

/// Mapeo de la planilla de la forma 99030 que arma el core a [Forma99030].
///
/// El cuerpo es `{periodo, casillas: {"42": 1000.5, ...}}` con los montos en
/// bolivares; una casilla ausente queda en 0.
abstract final class Forma99030Dto {
  /// La planilla de [json], o `null` si no trae `casillas`.
  static Forma99030? forma99030(Object? json, String period) {
    if (json is! Map<String, dynamic>) return null;
    final boxes = json['casillas'];
    if (boxes is! Map<String, dynamic>) return null;
    return Forma99030(
      period: json['periodo'] as String? ?? period,
      boxes: {
        for (final entry in boxes.entries)
          ?int.tryParse(entry.key): bookCentsOrZero(entry.value),
      },
    );
  }
}
