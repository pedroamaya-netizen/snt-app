import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';

/// El RIF del titular en los tests del inicio de facturacion.
const ownTaxId = 'J-00000001-1';

/// Un documento fiscal minimo para los tests; todo lo que no se pide queda en
/// un valor neutro. Los montos van en centimos.
FiscalDocument fiscalDoc({
  required String id,
  String issuedAt = '2026-10-28T10:00:00-04:00',
  FiscalDocumentType type = FiscalDocumentType.invoice,
  FiscalDocumentStatus status = FiscalDocumentStatus.issued,
  String number = '000001',
  String? controlNumber,
  String issuerName = 'EMISOR C.A.',
  String issuerTaxId = 'J-40345678-9',
  String receiverName = 'CLIENTE C.A.',
  String receiverTaxId = 'J-40123456-7',
  int total = 11600,
  int vat = 1600,
  FiscalDocumentContingency? contingency,
  String? referenceId,
}) => FiscalDocument(
  id: id,
  type: type,
  typeLabel: '',
  number: number,
  controlNumber: controlNumber,
  status: status,
  issuedAt: DateTime.parse(issuedAt),
  issuer: FiscalParty(taxId: issuerTaxId, name: issuerName),
  receiver: FiscalParty(taxId: receiverTaxId, name: receiverName),
  lines: const [],
  pricesIncludeVat: false,
  totals: FiscalDocumentTotals(
    generalBase: total - vat,
    reducedBase: 0,
    exempt: 0,
    generalVat: vat,
    reducedVat: 0,
    totalVat: vat,
    subtotal: total - vat,
    total: total,
    igtf: 0,
    totalToPay: total,
  ),
  contingency: contingency,
  reference: referenceId == null
      ? null
      : FiscalDocumentReference(
          id: referenceId,
          type: FiscalDocumentType.invoice,
          number: '000001',
          controlNumber: null,
          issuedAt: DateTime.parse(issuedAt),
        ),
);

/// Un modulo de facturacion para los tests: con certificado activo y todas
/// las acciones salvo que se pida otra cosa.
InvoicingModule invoicingModule({
  CertificateStatus certificate = CertificateStatus.active,
  CertificateStatus? server,
  CertificateStatus? device,
  Set<InvoicingAction> actions = const {
    InvoicingAction.createProforma,
    InvoicingAction.viewIssued,
    InvoicingAction.viewReceived,
    InvoicingAction.viewCertificate,
  },
}) => InvoicingModule(
  taxId: ownTaxId,
  certificateStatus: certificate,
  serverCertificateStatus: server,
  deviceCertificateStatus: device,
  actions: actions,
);
