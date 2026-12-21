import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/withholding_api.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/domain/withholding_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'withholding_providers.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de los comprobantes de retencion de IVA.
@Riverpod(keepAlive: true)
WithholdingRepository withholdingRepository(Ref ref) =>
    WithholdingApi(ref.watch(invoicingDioProvider));

/// Los documentos recibidos con su estado de retencion, o `null` si la
/// cuenta no es agente de retencion (`NO_ES_AGENTE_RETENCION`). Cualquier
/// otro fallo se lanza.
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.
@Riverpod(retry: _noAutoRetry)
Future<List<WithholdingDocumentState>?> withholdingStates(Ref ref) async {
  requireInvoicingAccount(ref);
  final result = await ref
      .watch(withholdingRepositoryProvider)
      .documentStates();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) when failure.code == notWithholdingAgentCode => null,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Si la cuenta es agente de retencion, segun el core. Un fallo al saberlo
/// cuenta como que no: es solo para mostrar u ocultar opciones (la
/// autorizacion la hace el core).
@Riverpod(retry: _noAutoRetry)
Future<bool> isWithholdingAgent(Ref ref) async {
  try {
    return await ref.watch(withholdingStatesProvider.future) != null;
  } on Object {
    return false;
  }
}

/// El comprobante [id], para el agente o para el proveedor.
@Riverpod(retry: _noAutoRetry)
Future<WithholdingVoucher> withholdingVoucher(Ref ref, String id) async {
  requireInvoicingAccount(ref);
  return switch (await ref.watch(withholdingRepositoryProvider).voucher(id)) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}
