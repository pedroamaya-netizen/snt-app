// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_statement_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio del Estado de cuenta, sobre la cuenta tributaria activa (real,
/// o el fake de `USE_FAKE_AUTH`).

@ProviderFor(accountStatementRepository)
final accountStatementRepositoryProvider =
    AccountStatementRepositoryProvider._();

/// Repositorio del Estado de cuenta, sobre la cuenta tributaria activa (real,
/// o el fake de `USE_FAKE_AUTH`).

final class AccountStatementRepositoryProvider
    extends
        $FunctionalProvider<
          AccountStatementRepository,
          AccountStatementRepository,
          AccountStatementRepository
        >
    with $Provider<AccountStatementRepository> {
  /// Repositorio del Estado de cuenta, sobre la cuenta tributaria activa (real,
  /// o el fake de `USE_FAKE_AUTH`).
  AccountStatementRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountStatementRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountStatementRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccountStatementRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountStatementRepository create(Ref ref) {
    return accountStatementRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountStatementRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountStatementRepository>(value),
    );
  }
}

String _$accountStatementRepositoryHash() =>
    r'695767758406dfca90daa335b48ea8029e74ff56';

/// Transacciones entre [from] y [to].
///
/// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
/// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
/// recarga la cuenta del token nuevo.

@ProviderFor(accountTransactions)
final accountTransactionsProvider = AccountTransactionsFamily._();

/// Transacciones entre [from] y [to].
///
/// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
/// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
/// recarga la cuenta del token nuevo.

final class AccountTransactionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AccountTransaction>>,
          List<AccountTransaction>,
          FutureOr<List<AccountTransaction>>
        >
    with
        $FutureModifier<List<AccountTransaction>>,
        $FutureProvider<List<AccountTransaction>> {
  /// Transacciones entre [from] y [to].
  ///
  /// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
  /// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
  /// recarga la cuenta del token nuevo.
  AccountTransactionsProvider._({
    required AccountTransactionsFamily super.from,
    required ({DateTime from, DateTime to}) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'accountTransactionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountTransactionsHash();

  @override
  String toString() {
    return r'accountTransactionsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<AccountTransaction>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AccountTransaction>> create(Ref ref) {
    final argument = this.argument as ({DateTime from, DateTime to});
    return accountTransactions(ref, from: argument.from, to: argument.to);
  }

  @override
  bool operator ==(Object other) {
    return other is AccountTransactionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountTransactionsHash() =>
    r'150041ac119eed7493d8b7c77a7028fe2b871779';

/// Transacciones entre [from] y [to].
///
/// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
/// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
/// recarga la cuenta del token nuevo.

final class AccountTransactionsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<AccountTransaction>>,
          ({DateTime from, DateTime to})
        > {
  AccountTransactionsFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'accountTransactionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Transacciones entre [from] y [to].
  ///
  /// Cada vista se carga sola y cuando se abre: entrar a Compromisos no espera
  /// a las transacciones. **Observa `activeProfileProvider`**: cambiar de perfil
  /// recarga la cuenta del token nuevo.

  AccountTransactionsProvider call({
    required DateTime from,
    required DateTime to,
  }) =>
      AccountTransactionsProvider._(argument: (from: from, to: to), from: this);

  @override
  String toString() => r'accountTransactionsProvider';
}

/// Compromisos por pagar.

@ProviderFor(paymentCommitments)
final paymentCommitmentsProvider = PaymentCommitmentsProvider._();

/// Compromisos por pagar.

final class PaymentCommitmentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PaymentCommitment>>,
          List<PaymentCommitment>,
          FutureOr<List<PaymentCommitment>>
        >
    with
        $FutureModifier<List<PaymentCommitment>>,
        $FutureProvider<List<PaymentCommitment>> {
  /// Compromisos por pagar.
  PaymentCommitmentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'paymentCommitmentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentCommitmentsHash();

  @$internal
  @override
  $FutureProviderElement<List<PaymentCommitment>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PaymentCommitment>> create(Ref ref) {
    return paymentCommitments(ref);
  }
}

String _$paymentCommitmentsHash() =>
    r'03dcc145688a75e586520b2392e87e825ee75fed';

/// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
/// las fechas aunque el diseño no filtre esta vista por periodo.

@ProviderFor(unreconciledPayments)
final unreconciledPaymentsProvider = UnreconciledPaymentsFamily._();

/// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
/// las fechas aunque el diseño no filtre esta vista por periodo.

final class UnreconciledPaymentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UnreconciledPayment>>,
          List<UnreconciledPayment>,
          FutureOr<List<UnreconciledPayment>>
        >
    with
        $FutureModifier<List<UnreconciledPayment>>,
        $FutureProvider<List<UnreconciledPayment>> {
  /// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
  /// las fechas aunque el diseño no filtre esta vista por periodo.
  UnreconciledPaymentsProvider._({
    required UnreconciledPaymentsFamily super.from,
    required ({DateTime from, DateTime to}) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'unreconciledPaymentsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$unreconciledPaymentsHash();

  @override
  String toString() {
    return r'unreconciledPaymentsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<UnreconciledPayment>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<UnreconciledPayment>> create(Ref ref) {
    final argument = this.argument as ({DateTime from, DateTime to});
    return unreconciledPayments(ref, from: argument.from, to: argument.to);
  }

  @override
  bool operator ==(Object other) {
    return other is UnreconciledPaymentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$unreconciledPaymentsHash() =>
    r'9afffd9a075796307aa022b30f3890fe440bdd4b';

/// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
/// las fechas aunque el diseño no filtre esta vista por periodo.

final class UnreconciledPaymentsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<UnreconciledPayment>>,
          ({DateTime from, DateTime to})
        > {
  UnreconciledPaymentsFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'unreconciledPaymentsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Pagos sin conciliar entre [from] y [to] (solo empresa). El backend exige
  /// las fechas aunque el diseño no filtre esta vista por periodo.

  UnreconciledPaymentsProvider call({
    required DateTime from,
    required DateTime to,
  }) => UnreconciledPaymentsProvider._(
    argument: (from: from, to: to),
    from: this,
  );

  @override
  String toString() => r'unreconciledPaymentsProvider';
}

/// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
/// internet». Se pide al abrir la hoja y se descarta al cerrarla.

@ProviderFor(paymentSlip)
final paymentSlipProvider = PaymentSlipFamily._();

/// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
/// internet». Se pide al abrir la hoja y se descarta al cerrarla.

final class PaymentSlipProvider
    extends
        $FunctionalProvider<
          AsyncValue<PaymentSlip>,
          PaymentSlip,
          FutureOr<PaymentSlip>
        >
    with $FutureModifier<PaymentSlip>, $FutureProvider<PaymentSlip> {
  /// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
  /// internet». Se pide al abrir la hoja y se descarta al cerrarla.
  PaymentSlipProvider._({
    required PaymentSlipFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'paymentSlipProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$paymentSlipHash();

  @override
  String toString() {
    return r'paymentSlipProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PaymentSlip> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PaymentSlip> create(Ref ref) {
    final argument = this.argument as int;
    return paymentSlip(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PaymentSlipProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$paymentSlipHash() => r'95ddee4d86b1fbe3203cfb022297c2daddc25a8a';

/// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
/// internet». Se pide al abrir la hoja y se descarta al cerrarla.

final class PaymentSlipFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PaymentSlip>, int> {
  PaymentSlipFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'paymentSlipProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La planilla del compromiso [commitmentId] y sus bancos, para «Pagar por
  /// internet». Se pide al abrir la hoja y se descarta al cerrarla.

  PaymentSlipProvider call(int commitmentId) =>
      PaymentSlipProvider._(argument: commitmentId, from: this);

  @override
  String toString() => r'paymentSlipProvider';
}

/// `true` si quien mira paga los compromisos por internet.
///
/// La persona paga los suyos. En una empresa, solo con `PAY_ONLINE` de
/// `/companies/me/session` (el 01 y el 07, y la cuenta de la empresa):
/// `pago-electronico` no lo exige, porque no paga nada, pero el diseño le
/// dice a los demas que lo paga el representante legal. Falla cerrado.

@ProviderFor(canPayOnline)
final canPayOnlineProvider = CanPayOnlineProvider._();

/// `true` si quien mira paga los compromisos por internet.
///
/// La persona paga los suyos. En una empresa, solo con `PAY_ONLINE` de
/// `/companies/me/session` (el 01 y el 07, y la cuenta de la empresa):
/// `pago-electronico` no lo exige, porque no paga nada, pero el diseño le
/// dice a los demas que lo paga el representante legal. Falla cerrado.

final class CanPayOnlineProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `true` si quien mira paga los compromisos por internet.
  ///
  /// La persona paga los suyos. En una empresa, solo con `PAY_ONLINE` de
  /// `/companies/me/session` (el 01 y el 07, y la cuenta de la empresa):
  /// `pago-electronico` no lo exige, porque no paga nada, pero el diseño le
  /// dice a los demas que lo paga el representante legal. Falla cerrado.
  CanPayOnlineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'canPayOnlineProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$canPayOnlineHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return canPayOnline(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$canPayOnlineHash() => r'245719959883fc5eb57c4b6ebf7b60ad718c5dfc';

/// La lista completa de impuestos del portal (filtro de la empresa).

@ProviderFor(statementTaxCatalog)
final statementTaxCatalogProvider = StatementTaxCatalogProvider._();

/// La lista completa de impuestos del portal (filtro de la empresa).

final class StatementTaxCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TaxCatalogEntry>>,
          List<TaxCatalogEntry>,
          FutureOr<List<TaxCatalogEntry>>
        >
    with
        $FutureModifier<List<TaxCatalogEntry>>,
        $FutureProvider<List<TaxCatalogEntry>> {
  /// La lista completa de impuestos del portal (filtro de la empresa).
  StatementTaxCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'statementTaxCatalogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statementTaxCatalogHash();

  @$internal
  @override
  $FutureProviderElement<List<TaxCatalogEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<TaxCatalogEntry>> create(Ref ref) {
    return statementTaxCatalog(ref);
  }
}

String _$statementTaxCatalogHash() =>
    r'd37e026c148e787e6b6778ba38ff856c62d7884a';
