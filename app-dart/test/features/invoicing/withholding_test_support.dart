import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/withholding_dto.dart';
import 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/withholding_repository.dart';

/// Repositorio de retenciones simulado.
class MockWithholdingRepository extends Mock implements WithholdingRepository {}

/// Un repositorio que dice que la cuenta tiene [states] y, como proveedor,
/// los comprobantes [received]. Sirve de valor por defecto en las pruebas
/// que no miran la retencion.
MockWithholdingRepository withholdingRepositoryWith({
  List<WithholdingDocumentState> states = const [],
  List<WithholdingVoucher> received = const [],
}) {
  final repository = MockWithholdingRepository();
  when(repository.documentStates).thenAnswer((_) async => Success(states));
  when(
    () => repository.vouchers(WithholdingRole.received),
  ).thenAnswer((_) async => Success(received));
  when(
    () => repository.vouchers(WithholdingRole.issued),
  ).thenAnswer((_) async => const Success([]));
  return repository;
}

/// Un estado de retencion.
WithholdingDocumentState withholdingState(
  String documentId,
  WithholdingStatus status, {
  String? voucherId,
  String? voucherNumber,
}) => WithholdingDocumentState(
  documentId: documentId,
  status: status,
  voucherId: voucherId,
  voucherNumber: voucherNumber,
);

/// Un comprobante con la forma de `ComprobanteRetencionResponse` del
/// core-facturador. Los RIF y montos son de prueba.
Map<String, dynamic> withholdingVoucherJson({
  String id = 'c0000000-0000-4000-8000-000000000001',
  String number = '20261200000001',
  String documentId = 'doc-1',
  String kind = '01',
  int percentage = 75,
  String? affectedInvoice,
  String? affectedVoucher,
  bool legacy = false,
}) => {
  'id': id,
  'numero': number,
  'fechaEmision': '2026-12-07T10:15:30-04:00',
  'fechaEntrega': '2026-12-07T10:15:30-04:00',
  'agente': {'rif': 'J000000011', 'nombre': 'AGENTE DE RETENCIÓN'},
  'proveedor': {'rif': 'J000000020', 'nombre': 'PROVEEDOR DE PRUEBA'},
  'documentoId': documentId,
  'tipoDocumento': kind,
  'numeroDocumento': '00000010',
  'numeroControl': '00-00000010',
  'fechaDocumento': '2026-12-06T09:00:00-04:00',
  'facturaAfectada': affectedInvoice,
  'comprobanteAfectado': affectedVoucher,
  'totalDocumento': 1160.00,
  'montoExento': 0.00,
  'porcentaje': percentage,
  'lineas': [
    {
      'alicuota': 'G',
      'baseImponible': 1000.00,
      'porcentajeAlicuota': 16.00,
      'impuesto': 160.00,
      'retenido': 120.00,
    },
  ],
  'impuestoTotal': 160.00,
  'retenidoTotal': 120.00,
  'huella': 'abc123',
  'metodoFirma': 'DISPOSITIVO',
  'serieCertificado': 'FE-2026-0001',
  // Desde el 14/12; [legacy] los quita, como un comprobante viejo.
  if (!legacy) ...{
    'numeroControlComprobante': '00-00000077',
    'qrUrl': 'https://snfe.seniat.gob.ve/verificar/c0000000',
    'rangoControl': {
      'desde': '00-00000001',
      'hasta': '00-00100000',
      'generadoEn': '2026-12-01T08:00:00-04:00',
    },
    'leyendas': [
      providenciaLegend,
      'SENIAT.',
      'Números de control desde 00-00000001 hasta 00-00100000',
    ],
  },
};

/// [withholdingVoucherJson] ya mapeado.
WithholdingVoucher sampleWithholdingVoucher({
  String id = 'c0000000-0000-4000-8000-000000000001',
  String number = '20261200000001',
  String documentId = 'doc-1',
  String kind = '01',
  int percentage = 75,
  bool legacy = false,
}) => WithholdingDto.voucher(
  withholdingVoucherJson(
    id: id,
    number: number,
    documentId: documentId,
    kind: kind,
    percentage: percentage,
    legacy: legacy,
  ),
);
