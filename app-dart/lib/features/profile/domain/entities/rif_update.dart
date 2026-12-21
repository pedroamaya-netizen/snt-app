import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

part 'rif_update.freezed.dart';

/// Los datos que el asistente "Actualizar RIF" puede cambiar.
///
/// Solo el domicilio: el correo y el telefono se cambian desde Editar
/// perfil, con un codigo al dato nuevo (auth-service).
enum RifUpdateField {
  /// Ubicacion del domicilio fiscal.
  address,
}

/// Como quedo la escritura de un dato.
@immutable
sealed class WriteOutcome {
  /// Constructor base.
  const WriteOutcome();
}

/// Todavia no se escribio.
final class WritePending extends WriteOutcome {
  /// Crea el estado.
  const WritePending();

  @override
  bool operator ==(Object other) => other is WritePending;

  @override
  int get hashCode => (WritePending).hashCode;
}

/// El padron lo acepto.
final class WriteSaved extends WriteOutcome {
  /// Crea el estado.
  const WriteSaved();

  @override
  bool operator ==(Object other) => other is WriteSaved;

  @override
  int get hashCode => (WriteSaved).hashCode;
}

/// El padron lo rechazo, o no se pudo llegar.
final class WriteFailed extends WriteOutcome {
  /// Crea el estado con el mensaje del `Failure`.
  const WriteFailed(this.message);

  /// Que mostrar.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is WriteFailed && other.message == message;

  @override
  int get hashCode => message.hashCode;
}

/// Lo que el asistente va a pedir y como salio cada escritura.
///
/// Un dato `null` es "no se pide".
@freezed
abstract class RifUpdate with _$RifUpdate {
  /// Crea el estado.
  const factory RifUpdate({
    /// Domicilio nuevo.
    FiscalAddress? address,

    /// Escritura del domicilio.
    @Default(WritePending()) WriteOutcome addressOutcome,

    /// `true` mientras se escribe.
    @Default(false) bool isSubmitting,
  }) = _RifUpdate;

  const RifUpdate._();

  /// Los datos pedidos, en orden de escritura.
  List<RifUpdateField> get requested => [
    if (address != null) RifUpdateField.address,
  ];

  /// Como salio la escritura de [field].
  WriteOutcome outcomeOf(RifUpdateField field) => switch (field) {
    RifUpdateField.address => addressOutcome,
  };

  /// `true` si se pidio algo y todo quedo guardado.
  bool get isComplete =>
      requested.isNotEmpty &&
      requested.every((field) => outcomeOf(field) is WriteSaved);

  /// `true` si alguna escritura fallo.
  bool get hasFailure =>
      requested.any((field) => outcomeOf(field) is WriteFailed);
}
