import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';

/// Estado de cuenta: las tres consultas de «Consultas › Estado de cuenta» del
/// portal y su lista de impuestos.
///
/// Ninguna lleva identificador: el contribuyente sale del token de la
/// sesion, asi que en el perfil de empresa son los datos de la empresa.
abstract interface class AccountStatementRepository {
  /// Transacciones entre [from] y [to] (como mucho un año, lo valida el
  /// backend), de la mas reciente a la mas antigua.
  Future<Result<List<AccountTransaction>>> transactions({
    required DateTime from,
    required DateTime to,
  });

  /// Compromisos por pagar, del vencimiento mas cercano al mas lejano.
  Future<Result<List<PaymentCommitment>>> commitments();

  /// Pagos sin conciliar entre [from] y [to].
  Future<Result<List<UnreconciledPayment>>> unreconciled({
    required DateTime from,
    required DateTime to,
  });

  /// La planilla del compromiso [commitmentId] y los bancos donde pagarla
  /// por internet.
  Future<Result<PaymentSlip>> paymentSlip(int commitmentId);

  /// La lista completa de impuestos del portal.
  Future<Result<List<TaxCatalogEntry>>> taxCatalog();
}
