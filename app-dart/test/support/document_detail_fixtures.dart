import 'dart:typed_data';
import 'dart:ui';

import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Un documento completo (lineas, firma, QR y acuse) para los tests del
/// detalle. El emisor es `J-40345678-9`; el receptor, `J-00000001-1`.
FiscalDocument fullDoc({
  String id = 'doc-1',
  FiscalDocumentType type = FiscalDocumentType.invoice,
  FiscalDocumentStatus status = FiscalDocumentStatus.issued,
  String number = '000086',
  String issuedAt = '2026-10-28T10:00:00-04:00',
  String issuerTaxId = 'J-40345678-9',
  String receiverTaxId = 'J-00000001-1',
  String issuerName = 'EDITORIAL CARABOBO C.A.',
  String receiverName = 'COMERCIAL LOS ANDES C.A.',
  String? receiverAddress,
  int generalBase = 20000000,
  int generalVat = 3200000,
  int exempt = 0,
  int igtf = 0,
  int? foreignEquivalentCents = 35692,
  FiscalDocumentReference? reference,
  String? reason,
  FiscalDocumentContingency? contingency,
  bool signed = true,
  DateTime? expiresAt,
  DateTime? paymentDueAt,
  CurrencyEquivalent? currencyEquivalent,
  String? fingerprint,
  String? invoiceId,
  String paymentForm = 'BOLIVARES',
  String paymentCondition = 'CONTADO',
  int? creditDays,
  List<FiscalDocumentLine>? lines,
  List<String> legends = const [],
  DateTime? controlAssignedAt,
  IssuerVatCondition? issuerVatCondition,
}) {
  final proforma = type == FiscalDocumentType.proforma;
  final total = generalBase + generalVat + exempt;
  return FiscalDocument(
    id: id,
    type: type,
    typeLabel: '',
    number: number,
    controlNumber: proforma ? null : '00000086',
    status: status,
    issuedAt: DateTime.parse(issuedAt),
    place: 'Caracas',
    issuer: FiscalParty(
      taxId: issuerTaxId,
      name: issuerName,
      address: 'AV. URDANETA, CARACAS',
      vatCondition: issuerVatCondition,
    ),
    receiver: FiscalParty(
      taxId: receiverTaxId,
      name: receiverName,
      address: receiverAddress,
      email: 'cliente@example.test',
    ),
    lines:
        lines ??
        [
          FiscalDocumentLine(
            line: 1,
            description: 'Elaboración de libros',
            quantity: 1,
            unitPriceCents: generalBase,
            rateCode: 'G',
            rateLabel: '16 % (general)',
            amountCents: generalBase,
          ),
        ],
    pricesIncludeVat: false,
    paymentForm: paymentForm,
    paymentCondition: paymentCondition,
    creditDays: creditDays,
    bcvRate: 650,
    foreignEquivalentCents: foreignEquivalentCents,
    expiresAt: expiresAt,
    paymentDueAt: paymentDueAt,
    currencyEquivalent: currencyEquivalent,
    reference: reference,
    reason: reason,
    totals: FiscalDocumentTotals(
      generalBase: generalBase,
      reducedBase: 0,
      exempt: exempt,
      generalVat: generalVat,
      reducedVat: 0,
      totalVat: generalVat,
      subtotal: generalBase + exempt,
      total: total,
      igtf: igtf,
      totalToPay: total + igtf,
    ),
    signature: signed && !proforma
        ? FiscalDocumentSignature(
            certificateSerial: 'FE-2026-9C41D7E2',
            signer: 'MARIANA SALAS',
            method: 'PIN',
            signedAt: DateTime.parse(issuedAt),
          )
        : null,
    fingerprint:
        fingerprint ?? (signed && !proforma ? 'ABCDEF0123456789' : null),
    qrUrl: proforma ? null : 'https://verificar.example.test/factura?c=86',
    legends: legends,
    controlAssignedAt: controlAssignedAt,
    receiptId: proforma ? null : 'AC-1',
    contingency: contingency,
    invoiceId: invoiceId,
  );
}

/// [FileShareService] de prueba: anota lo que se le pide compartir.
class FakeFileShareService implements FileShareService {
  /// Archivos compartidos: nombre y contenido.
  final files = <(String, String)>[];

  /// Textos compartidos.
  final texts = <String>[];

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async => files.add((fileName, String.fromCharCodes(bytes)));

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async => texts.add(text);
}
