import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/tax_account/obligation_naming.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/account_statement/data/tax_catalog_labels.dart';
import 'package:seniat/features/account_statement/domain/account_statement_repository.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';

/// [AccountStatementRepository] sobre `tax-account-service`.
///
/// **Muestra todas las filas**, como el portal: declaraciones, retenciones,
/// anticipos, montos en cero y negativos. «Mis pagos» filtraba solo los
/// debitos conciliados; el diseño del 21/11 lo reemplazo por esto.
///
/// El titulo lo arma la app con el impuesto y el periodo («IVA de marzo
/// 2025»): la descripcion del backend es texto del cursor de Oracle («TOTAL A
/// PAGAR IVAOriginal   Periodo: 03/2025»).
class AccountStatementRepositoryImpl implements AccountStatementRepository {
  /// Crea el repositorio.
  const AccountStatementRepositoryImpl({required this._taxAccount});

  final TaxAccountSource _taxAccount;

  @override
  Future<Result<List<AccountTransaction>>> transactions({
    required DateTime from,
    required DateTime to,
  }) async => switch (await _taxAccount.transactions(from: from, to: to)) {
    Success(:final value) => Success(_sortedByDateDesc(value)),
    Error(:final failure) => Error(failure),
  };

  @override
  Future<Result<List<PaymentCommitment>>> commitments() async =>
      switch (await _taxAccount.commitments()) {
        Success(:final value) => Success(_sortedByDueDate(value)),
        Error(:final failure) => Error(failure),
      };

  @override
  Future<Result<List<UnreconciledPayment>>> unreconciled({
    required DateTime from,
    required DateTime to,
  }) async => switch (await _taxAccount.unreconciled(from: from, to: to)) {
    Success(:final value) => Success([
      for (final (index, dto) in value.indexed) _unreconciled(dto, index),
    ]),
    Error(:final failure) => Error(failure),
  };

  @override
  Future<Result<PaymentSlip>> paymentSlip(int commitmentId) async =>
      switch (await _taxAccount.electronicPayment(commitmentId)) {
        Success(:final value) => Success(_slip(value)),
        Error(:final failure) => Error(failure),
      };

  @override
  Future<Result<List<TaxCatalogEntry>>> taxCatalog() async =>
      switch (await _taxAccount.taxCatalog()) {
        Success(:final value) => Success([
          for (final dto in value)
            if (dto.codigo.trim().isNotEmpty)
              TaxCatalogEntry(
                code: dto.codigo.trim(),
                label: taxCatalogLabel(dto.codigo, dto.descripcion),
              ),
        ]),
        Error(:final failure) => Error(failure),
      };

  static List<AccountTransaction> _sortedByDateDesc(
    List<AccountTransactionDto> rows,
  ) {
    final items =
        [
          for (final (index, dto) in rows.indexed)
            (index, _transaction(dto, index)),
        ]..sort((a, b) {
          // De la mas reciente a la mas antigua; sin fecha, al final. Los
          // empates conservan el orden del backend.
          final byDate = switch ((a.$2.date, b.$2.date)) {
            (null, null) => 0,
            (null, _) => 1,
            (_, null) => -1,
            (final x?, final y?) => y.compareTo(x),
          };
          return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
        });
    return [for (final (_, item) in items) item];
  }

  static List<PaymentCommitment> _sortedByDueDate(
    List<PaymentCommitmentDto> rows,
  ) {
    final items =
        [
          for (final (index, dto) in rows.indexed)
            (index, _commitment(dto, index)),
        ]..sort((a, b) {
          // Del vencimiento mas cercano al mas lejano; sin fecha, por periodo
          // y al final.
          final byDate = switch ((a.$2.dueDate, b.$2.dueDate)) {
            (null, null) => 0,
            (null, _) => 1,
            (_, null) => -1,
            (final x?, final y?) => x.compareTo(y),
          };
          if (byDate != 0) return byDate;
          final byPeriod = (fiscalPeriodKey(a.$2.period) ?? 0).compareTo(
            fiscalPeriodKey(b.$2.period) ?? 0,
          );
          return byPeriod != 0 ? byPeriod : a.$1.compareTo(b.$1);
        });
    return [for (final (_, item) in items) item];
  }

  static AccountTransaction _transaction(AccountTransactionDto dto, int index) {
    final label = taxLabelFor(impuesto: dto.impuesto, nombre: dto.renta);
    return AccountTransaction(
      id:
          'transaccion-${dto.idOrigen ?? dto.idDocumentoOrigen ?? index}'
          '-${dto.nroDocumento ?? index}',
      title: _title(label, dto.periodo),
      group: TaxGroup.of(dto.impuesto),
      taxCode: collapseSpaces(dto.impuesto),
      taxLabel: label,
      documentType: _withAccents(collapseSpaces(dto.tipoDocumento)),
      documentNumber: collapseSpaces(dto.nroDocumento),
      concept: collapseSpaces(dto.concepto),
      period: collapseSpaces(dto.periodo),
      date: parseIsoDate(dto.fechaOperacion),
      amount: dto.monto,
      origin: collapseSpaces(dto.origen),
    );
  }

  static PaymentCommitment _commitment(PaymentCommitmentDto dto, int index) {
    final label = taxLabelFor(impuesto: dto.impuesto, nombre: dto.renta);
    return PaymentCommitment(
      id: 'compromiso-${dto.idCompromiso ?? index}-${dto.nroDocumento ?? ''}',
      commitmentId: dto.idCompromiso,
      title: _title(label, dto.periodo),
      group: TaxGroup.of(dto.impuesto),
      taxCode: collapseSpaces(dto.impuesto),
      taxLabel: label,
      documentType: _withAccents(collapseSpaces(dto.tipoDocumento)),
      originDocument: collapseSpaces(dto.nroDocumento),
      concept: collapseSpaces(dto.concepto),
      period: collapseSpaces(dto.periodo),
      dueDate: parseIsoDate(dto.fechaVencimiento),
      amount: dto.monto,
      origin: collapseSpaces(dto.origen),
    );
  }

  static UnreconciledPayment _unreconciled(
    UnreconciledPaymentDto dto,
    int index,
  ) {
    final label = taxLabelFor(impuesto: dto.impuesto, nombre: dto.renta);
    return UnreconciledPayment(
      id: 'no-conciliado-$index-${dto.nroDocumento ?? ''}',
      title: _title(label, dto.periodo),
      group: TaxGroup.of(dto.impuesto),
      taxCode: collapseSpaces(dto.impuesto),
      taxLabel: label,
      period: collapseSpaces(dto.periodo),
      paymentDate: parseIsoDate(dto.fechaRecaudacion ?? dto.fechaOperacion),
      documentNumber: collapseSpaces(dto.nroDocumento),
      bank: formatBankName(dto.nombreBanco),
      amount: dto.monto,
    );
  }

  /// Solo los bancos con nombre y una pagina `https` con host: otra cosa no
  /// se abre (`ExternalLinkService` tampoco la abriria).
  static PaymentSlip _slip(ElectronicPaymentDto dto) => PaymentSlip(
    slipNumber: collapseSpaces(dto.planilla),
    amount: dto.monto,
    dueDate: parseIsoDate(dto.fechaVencimiento),
    banks: [
      for (final bank in dto.bancos)
        if ((collapseSpaces(bank.nombre), Uri.tryParse(bank.url?.trim() ?? ''))
            case (final name?, final site?)
            when site.isScheme('https') && site.host.isNotEmpty)
          CollectingBank(name: name, site: site),
    ],
  );

  /// «IVA de marzo 2025»; sin periodo, solo el impuesto.
  static String _title(String tax, String? period) {
    final readable = formatFiscalPeriod(period);
    return readable == null ? tax : '$tax de $readable';
  }

  /// El backend manda los tipos de documento sin acentos («Declaracion»).
  static String? _withAccents(String? value) => value?.replaceAllMapped(
    RegExp('(Declaraci|Retenci|Liquidaci|Resoluci|Sanci|Porci)on'),
    (match) => '${match[1]}ón',
  );
}
