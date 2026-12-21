import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/document_tracking_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';

part 'document_tracking_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Cada cuanto y cuantas veces se vuelve a pedir el seguimiento mientras el
/// aviso al receptor esta en cola. Los tests lo acortan.
class TrackingRefreshPolicy {
  /// Crea la politica.
  const TrackingRefreshPolicy({
    this.interval = trackingRefreshInterval,
    this.maxRefreshes = trackingMaxRefreshes,
  });

  /// Espera entre una consulta y la siguiente.
  final Duration interval;

  /// Consultas de refresco como maximo, sin contar la primera.
  final int maxRefreshes;
}

/// La politica de refresco del seguimiento.
@riverpod
TrackingRefreshPolicy trackingRefreshPolicy(Ref ref) =>
    const TrackingRefreshPolicy();

/// El seguimiento del core de un documento emitido: emision, aviso por
/// correo al receptor y retencion del IVA.
///
/// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
/// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
/// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
/// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
/// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
/// refresco se detiene.
@Riverpod(retry: _noAutoRetry)
class DocumentTrackingNotifier extends _$DocumentTrackingNotifier {
  Timer? _timer;
  int _refreshes = 0;

  /// Pide el seguimiento del documento [id].
  @override
  Future<DocumentTracking?> build(String id) async {
    _refreshes = 0;
    ref.onDispose(() => _timer?.cancel());
    final tracking = await _fetch();
    _scheduleIfPending(tracking);
    return tracking;
  }

  Future<DocumentTracking?> _fetch() async =>
      switch (await ref.read(fiscalDocumentsRepositoryProvider).tracking(id)) {
        Success(:final value) => value,
        Error() => null,
      };

  void _scheduleIfPending(DocumentTracking? tracking) {
    _timer?.cancel();
    final policy = ref.read(trackingRefreshPolicyProvider);
    if (!isReceiverNoticePending(tracking) ||
        _refreshes >= policy.maxRefreshes) {
      return;
    }
    _timer = Timer(policy.interval, () => unawaited(_refresh()));
  }

  Future<void> _refresh() async {
    _refreshes++;
    final tracking = await _fetch();
    if (!ref.mounted) return;
    // Un fallo de refresco no borra lo que ya se mostraba.
    final current = tracking ?? state.value;
    if (tracking != null) state = AsyncData(tracking);
    _scheduleIfPending(current);
  }
}
