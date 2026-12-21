import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Facturas de contingencia: emitidas en papel y registradas con una foto.
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)` con mensaje en
/// español. Los fallos con datos extra (`PIN_INVALIDO`, `PIN_BLOQUEADO`,
/// `CONTINGENCIA_DUPLICADA`) los llevan en `Failure.cause` como
/// `ContingencyErrorDetail`.
///
/// **La foto no entra por aqui**: solo su [PhotoReference].
abstract interface class ContingencyRepository {
  /// Las contingencias registradas por [taxId], la ultima primero.
  Future<Result<List<FiscalDocument>>> registered(String taxId);

  /// La foto de la ultima contingencia registrada por [taxId], o `null` si
  /// no hay. Solo la usa la demo («Una que ya registré»).
  Future<Result<PhotoReference?>> lastRegisteredPhoto(String taxId);

  /// Una foto de ejemplo (`clara` o `dificil`) con su lectura. Solo demo.
  Future<Result<ContingencySample>> sample(String taxId, String id);

  /// La lectura de la foto [photo] (sin sus bytes). Con [sampleId] el mock
  /// responde la lectura de esa muestra.
  Future<Result<PaperReadingResult>> read(
    String taxId,
    PhotoReference photo, {
    String? sampleId,
  });

  /// Abre la firma de [request]: valida y devuelve el resumen que espera la
  /// clave. No crea nada todavia.
  Future<Result<ContingencySignature>> startSignature(
    ContingencyRequest request,
  );

  /// Confirma la firma [signatureId] con la clave [pin]: registra la factura.
  Future<Result<ContingencyRegistered>> confirmWithPin(
    String signatureId,
    String pin,
  );
}
