import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/tax_account/tax_account_providers.dart';
import 'package:seniat/features/account_statement/data/account_statement_repository_impl.dart';
import 'package:seniat/features/account_statement/domain/account_statement_repository.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';

part 'account_statement_providers.g.dart';

/// Desactiva el reintento automatico de Riverpod: el default de Riverpod 3
/// son reintentos ilimitados ante cualquier fallo, y cada uno de estos hace
/// I/O. La recuperacion es explicita, con «Reintentar».
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio del Estado de cuenta, sobre la cuenta tributaria activa (real,
/// o el fake de `USE_FAKE_AUTH`).
@Riverpod(keepAlive: true)
AccountStatementRepository accountStatementRepository(Ref ref) =>
    AccountStatementRepositoryImpl(
      taxAccount: ref.watch(taxAccountSourceProvider),
    );

/// Transacciones entre [from] y [to].
///
/// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
/// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
/// recarga la cuenta del token nuevo.
@Riverpod(retry: _noAutoRetry)
Future<List<AccountTransaction>> accountTransactions(
  Ref ref, {
  required DateTime from,
  required DateTime to,
}) async {
  ref.watch(activeProfileProvider);
  final repository = ref.watch(accountStatementRepositoryProvider);
  return _unwrap(await repository.transactions(from: from, to: to));
}

/// Compromisos por pagar.
@Riverpod(retry: _noAutoRetry)
Future<List<PaymentCommitment>> paymentCommitments(Ref ref) async {
  ref.watch(activeProfileProvider);
  final repository = ref.watch(accountStatementRepositoryProvider);
  return _unwrap(await repository.commitments());
}

/// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
/// las fechas aunque el diseño no filtre esta vista por periodo.
@Riverpod(retry: _noAutoRetry)
Future<List<UnreconciledPayment>> unreconciledPayments(
  Ref ref, {
  required DateTime from,
  required DateTime to,
}) async {
  ref.watch(activeProfileProvider);
  final repository = ref.watch(accountStatementRepositoryProvider);
  return _unwrap(await repository.unreconciled(from: from, to: to));
}

/// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
/// internet». Se pide al abrir la hoja y se descarta al cerrarla.
@Riverpod(retry: _noAutoRetry)
Future<PaymentSlip> paymentSlip(Ref ref, int commitmentId) async {
  ref.watch(activeProfileProvider);
  final repository = ref.watch(accountStatementRepositoryProvider);
  return _unwrap(await repository.paymentSlip(commitmentId));
}

/// `true` si quien mira paga los compromisos por internet.
///
/// La persona paga los suyos. En una empresa, solo con `PAY_ONLINE` de
/// `/companies/me/session` (el 01 y el 07, y la cuenta de la empresa):
/// `pago-electronico` no lo exige, porque no paga nada, pero el diseño le
/// dice a los demas que lo paga el representante legal. Falla cerrado.
@riverpod
bool canPayOnline(Ref ref) => switch (ref.watch(activeProfileProvider)) {
  PersonalProfile() => true,
  CompanyProfileSelection() => ref.watch(
    companyCanProvider(CompanyAction.payOnline),
  ),
};

/// La lista completa de impuestos del portal (filtro de la empresa).
@Riverpod(retry: _noAutoRetry)
Future<List<TaxCatalogEntry>> statementTaxCatalog(Ref ref) async {
  final repository = ref.watch(accountStatementRepositoryProvider);
  return _unwrap(await repository.taxCatalog());
}

T _unwrap<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw FailureException(failure),
};
