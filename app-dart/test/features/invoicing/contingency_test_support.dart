import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/contingency_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/domain/contingency_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../support/fixtures.dart';

/// La cuenta con la que se factura en los tests: la empresa del mock.
const contingencyAccount = InvoicingAccount(
  taxId: 'J000000022',
  name: 'INVERSIONES ORINOCO DIGITAL, C.A.',
);

/// Una lectura limpia: todo con confianza alta y el total cuadra.
PaperReading cleanReading() => const PaperReading(
  legible: true,
  number: ReadField(value: '000451', confidence: 0.98),
  control: ReadField(value: '00-000451', confidence: 0.97),
  date: ReadField(value: '2026-10-26', confidence: 0.96),
  receiverTaxId: ReadField(value: 'J-40123456-7', confidence: 0.95),
  receiverName: ReadField(value: 'COMERCIAL LOS ANDES C.A.', confidence: 0.92),
  issuerTaxId: ReadField(value: 'J-00000002-2', confidence: 0.97),
  issuerName: ReadField(value: 'INVERSIONES ORINOCO', confidence: 0.95),
  items: [
    ReadItem(
      description: 'Honorarios por diseño',
      quantity: 1,
      priceCents: 8500000,
      vat: VatRate.general,
      confidence: 0.94,
    ),
    ReadItem(
      description: 'Asesoría de usabilidad',
      quantity: 2,
      priceCents: 1250000,
      vat: VatRate.general,
      confidence: 0.91,
    ),
  ],
  paperTotal: ReadField(value: 12760000, confidence: 0.96),
  threshold: 0.85,
);

/// La muestra «difícil» tal como la devolvió el mock.
ContingencySample hardSample() => ContingencyDto.sample(
  Map<String, dynamic>.from(
    fixture('invoicing/contingency_sample_hard.json') as Map,
  ),
);

/// Las contingencias registradas, tal como las devolvió el mock.
List<FiscalDocument> registeredDocuments() => [
  for (final item
      in fixture('invoicing/contingency_list.json') as List<dynamic>)
    FiscalDocumentDto.fromJson(item as Map<String, dynamic>).toEntity(),
];

/// La foto de la factura clara, para los tests.
const clearPhoto = PhotoReference(
  name: 'factura-en-papel.jpg',
  size: 3,
  sha256: 'abc',
);

/// Una firma abierta de la factura clara.
const openSignature = ContingencySignature(
  id: 'firma-1',
  receiverName: 'COMERCIAL LOS ANDES C.A.',
  receiverTaxId: 'J-40123456-7',
  number: '000451',
  control: '00-000451',
  totalCents: 12760000,
);

/// La factura ya registrada.
const registeredInvoice = ContingencyRegistered(
  documentId: 'doc-451',
  number: '000451',
  control: '00-000451',
);

/// Un fallo del facturador con su detalle.
Failure detailedFailure(String code, ContingencyErrorDetail detail) =>
    ValidationFailure(message: 'mensaje $code', code: code, cause: detail);

/// Repositorio de contingencia a mano: cada respuesta se configura y cada
/// llamada queda anotada.
class FakeContingencyRepository implements ContingencyRepository {
  /// Lo que devuelve [registered].
  Result<List<FiscalDocument>> registeredResult = const Success([]);

  /// Lo que devuelve [lastRegisteredPhoto].
  Result<PhotoReference?> lastPhotoResult = const Success(
    PhotoReference(name: 'factura-000450.jpg', size: 7440, sha256: 'dc34'),
  );

  /// Lo que devuelve [sample].
  Result<ContingencySample>? sampleResult;

  /// Lo que devuelve [read].
  Result<PaperReadingResult> readResult = Success(
    PaperReadingResult(reading: cleanReading()),
  );

  /// Lo que devuelve [startSignature].
  Result<ContingencySignature> signatureResult = const Success(openSignature);

  /// Lo que devuelve [confirmWithPin].
  Result<ContingencyRegistered> confirmResult = const Success(
    registeredInvoice,
  );

  /// Las fotos que se pidio leer.
  final reads = <PhotoReference>[];

  /// Los `muestra` con los que se pidio leer.
  final readSamples = <String?>[];

  /// Las muestras pedidas.
  final samples = <String>[];

  /// Las solicitudes de firma.
  final signatures = <ContingencyRequest>[];

  /// Las claves de firma confirmadas.
  final pins = <String>[];

  @override
  Future<Result<List<FiscalDocument>>> registered(String taxId) async =>
      registeredResult;

  @override
  Future<Result<PhotoReference?>> lastRegisteredPhoto(String taxId) async =>
      lastPhotoResult;

  @override
  Future<Result<ContingencySample>> sample(String taxId, String id) async {
    samples.add(id);
    return sampleResult ?? Success(hardSample());
  }

  @override
  Future<Result<PaperReadingResult>> read(
    String taxId,
    PhotoReference photo, {
    String? sampleId,
  }) async {
    reads.add(photo);
    readSamples.add(sampleId);
    return readResult;
  }

  @override
  Future<Result<ContingencySignature>> startSignature(
    ContingencyRequest request,
  ) async {
    signatures.add(request);
    return signatureResult;
  }

  @override
  Future<Result<ContingencyRegistered>> confirmWithPin(
    String signatureId,
    String pin,
  ) async {
    pins.add(pin);
    return confirmResult;
  }
}
