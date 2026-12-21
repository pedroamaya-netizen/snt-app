import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/contingency_api.dart';
import 'package:seniat/features/invoicing/domain/contingency_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'contingency_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod: este provider pega a la red.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de las facturas de contingencia.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).
@Riverpod(keepAlive: true)
ContingencyRepository contingencyRepository(Ref ref) =>
    ContingencyApi(ref.watch(invoicingDioProvider));

/// Las facturas de contingencia que registro la cuenta activa, la ultima
/// primero.
///
/// Observa la cuenta de facturacion: un cambio de perfil o de identidad la
/// recarga. Un fallo llega como `FailureException`.
@Riverpod(retry: _noAutoRetry)
class ContingencyList extends _$ContingencyList {
  /// Lee las contingencias de la cuenta activa.
  @override
  Future<List<FiscalDocument>> build() async {
    final account = requireInvoicingAccount(ref);
    final repository = ref.watch(contingencyRepositoryProvider);
    return switch (await repository.registered(account.taxId)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Vuelve a leer la lista (tras un error o un registro nuevo).
  void reload() => ref.invalidateSelf();
}
