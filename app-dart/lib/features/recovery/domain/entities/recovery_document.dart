import 'package:freezed_annotation/freezed_annotation.dart';

part 'recovery_document.freezed.dart';

/// Tipo de documento con el que se identifica el contribuyente.
enum RecoveryDocumentType {
  /// Cedula de identidad.
  cedula('1'),

  /// Registro de Informacion Fiscal.
  rif('2');

  const RecoveryDocumentType(this.code);

  /// Codigo que espera `documentType` en el backend.
  final String code;
}

/// Documento con el que empieza la recuperacion.
@freezed
abstract class RecoveryDocument with _$RecoveryDocument {
  /// Crea el documento.
  const factory RecoveryDocument({
    required RecoveryDocumentType type,
    required String number,
  }) = _RecoveryDocument;
}
