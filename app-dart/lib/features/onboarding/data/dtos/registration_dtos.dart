import 'package:flutter/foundation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_codes.dart';

/// Cuerpo de `POST /api/v1/inscripciones/{id}/direcciones`.
///
/// Los codigos geograficos son los de los catalogos del padron, que ya
/// respetan los anchos de `T_DIRECCION_CONTRIBUYENTE` (estado, municipio y
/// parroquia de dos, ciudad de tres). Los nombres van en mayusculas, como los
/// guarda el padron.
@immutable
class FiscalAddressRequestDto {
  /// Crea el cuerpo a partir de los campos ya armados.
  const FiscalAddressRequestDto({required this.fields});

  /// Arma el cuerpo desde el domicilio del formulario.
  factory FiscalAddressRequestDto.from({
    required FiscalAddress address,
    required String phone,
    required String email,
  }) {
    return FiscalAddressRequestDto(
      fields: {
        ...padronAddressFields(address),
        'telefonoPrincipal': phone.trim(),
        'correo': email.trim(),
      },
    );
  }

  /// Campos del cuerpo.
  final Map<String, Object?> fields;

  /// Serializa.
  Map<String, dynamic> toJson() => Map<String, dynamic>.of(fields);
}
