/// Como se leen los compromisos de pago de `GET /api/compromisos`, en un solo
/// lugar.
///
/// Los muestran la Cartelera, el Calendario y "Mis próximas fechas" del
/// Inicio, y viven en `core` (regla 6 de CLAUDE.md) para que esas pantallas no
/// puedan discrepar: con dos copias, una podria ordenar distinto o pintar
/// como vencido un compromiso que la otra da por pendiente. Cada feature
/// convierte el resultado a su propia entity en su `data/`.
library;

import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';

/// Mapea [commitments] con [map] en el orden de la Cartelera.
///
/// **Del periodo mas antiguo al mas reciente.** El backend no manda fecha de
/// vencimiento, asi que no hay forma de ordenar por urgencia; lo mas atrasado
/// primero es lo mas cercano. Un periodo que no se puede leer va al final, y
/// los empates conservan el orden del backend.
///
/// [map] recibe la posicion **original** del compromiso, no la ordenada: es el
/// respaldo de [PaymentCommitmentRules.routeId], y tiene que dar lo mismo
/// para quien ordene la lista y para quien no.
List<T> mapCommitmentsInPeriodOrder<T>(
  List<PaymentCommitmentDto> commitments,
  T Function(PaymentCommitmentDto commitment, int index) map,
) {
  final indexed =
      [
        for (var i = 0; i < commitments.length; i++) (i, commitments[i]),
      ]..sort((a, b) {
        final byPeriod = _periodKey(
          a.$2.periodo,
        ).compareTo(_periodKey(b.$2.periodo));
        return byPeriod != 0 ? byPeriod : a.$1.compareTo(b.$1);
      });
  return [for (final (index, dto) in indexed) map(dto, index)];
}

/// Reglas de lectura de un compromiso.
extension PaymentCommitmentRules on PaymentCommitmentDto {
  /// Id del compromiso en la app: la clave de la ruta de detalle
  /// (`/obligacion/:id`).
  ///
  /// [fallbackIndex] solo se usa si el backend no manda ni `idCompromiso` ni
  /// el par documento de origen / numero: el id no puede quedar vacio.
  String routeId(int fallbackIndex) {
    if (idCompromiso case final id?) return 'compromiso-$id';
    if ((idDocumentoOrigen, nroDocumento) case (final origin?, final number?)) {
      return 'compromiso-$origin-$number';
    }
    return 'compromiso-sin-id-$fallbackIndex';
  }

  /// "IVA — Período febrero 2026", como en el diseño.
  String get displayTitle {
    final tax = collapseSpaces(renta) ?? 'Compromiso de pago';
    final period = formatFiscalPeriod(periodo);
    return period == null ? tax : '$tax — Período $period';
  }

  /// `true` si la situacion dice "vencido" (o "vencida").
  ///
  /// ⚠️ **Lee texto libre.** El compromiso no trae un codigo de situacion ni
  /// una fecha de vencimiento, y esta es la unica señal de urgencia
  /// disponible. Si el backend cambia la redaccion, lo peor que pasa es que un
  /// compromiso vencido se muestre como pendiente. Esta anotado como pedido a
  /// backend en `docs/backend-api.md`.
  bool get isOverdue => situacion?.toLowerCase().contains('vencid') ?? false;
}

/// `YYYYMM` para ordenar, o un valor que va al final si no se lee.
int _periodKey(String? period) => fiscalPeriodKey(period) ?? 999999;
