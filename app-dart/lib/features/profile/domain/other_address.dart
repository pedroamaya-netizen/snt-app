import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

/// Tipo de una direccion que no es el domicilio fiscal (B-30, tax-payer del
/// 2026-11-30).
///
/// Son los que el backend deja crear, reemplazar y borrar. El domicilio
/// fiscal (`00`) se edita solo desde Actualizar RIF, y una fila de otro tipo
/// (`06`, `90`...) se muestra pero no se toca. A la persona natural se le
/// ofrecen los seis, igual que a la empresa (decision de Ezequiel,
/// 2026-12-02).
enum OtherAddressType {
  /// `01`.
  mainEstablishment('01', 'Casa matriz o establecimiento principal'),

  /// `02`.
  commercialBranch('02', 'Sucursal comercial'),

  /// `03`.
  warehouse('03', 'Bodega, almacenamiento o depósito'),

  /// `04`.
  independentBusiness('04', 'Negocio independiente'),

  /// `05`.
  industrialPlant('05', 'Planta industrial o fábrica'),

  /// `91`.
  physicalNotification('91', 'Dirección de notificación física');

  const OtherAddressType(this.code, this.label);

  /// Codigo del catalogo `tipos-direccion` (`addressTypeCode`).
  final String code;

  /// Nombre para mostrar, en oracion. El padron lo manda en mayusculas.
  final String label;

  /// El tipo con [code], o `null` si la app no lo administra.
  static OtherAddressType? fromCode(String? code) {
    for (final type in values) {
      if (type.code == code?.trim()) return type;
    }
    return null;
  }
}

/// Una direccion del contribuyente que no es su domicilio fiscal.
@immutable
class OtherAddress {
  /// Crea la direccion.
  const OtherAddress({
    required this.id,
    required this.type,
    required this.label,
    required this.address,
  });

  /// Identificador de la fila en el padron. Es la clave en la lista y en
  /// las escrituras.
  final int id;

  /// Su tipo, o `null` si es de uno que la app no administra.
  final OtherAddressType? type;

  /// Lo que la identifica en la lista: el tipo, numerado si se repite
  /// («Sucursal comercial 2»). El padron no guarda etiquetas.
  final String label;

  /// La ubicacion, con los codigos del formulario del domicilio.
  final FiscalAddress address;

  /// `true` si se puede editar y eliminar desde la app.
  bool get isManaged => type != null;

  @override
  bool operator ==(Object other) =>
      other is OtherAddress &&
      other.id == id &&
      other.type == type &&
      other.label == label &&
      other.address == address;

  @override
  int get hashCode => Object.hash(id, type, label, address);
}

/// Por que el servidor rechazo una escritura, y que hacer con eso.
enum OtherAddressRejection {
  /// Ya hay otra direccion con la misma ubicacion completa. Se muestra el
  /// texto y se corrige el formulario.
  duplicated,

  /// La direccion ya no existe (la borro otro canal): hay que refrescar la
  /// lista.
  notFound,

  /// Es el domicilio fiscal: se cambia desde Actualizar RIF.
  fiscalProtected,

  /// Es de un tipo que la app no administra: solo se muestra.
  typeNotManaged,

  /// El tipo no esta en la tabla. No deberia pasar: la app solo ofrece los
  /// de [OtherAddressType].
  typeInvalid,
}

/// Respuesta de una escritura de otra direccion.
///
/// No es un `Result`: ademas del exito y del fallo generico distingue el
/// rechazo conocido, como `ContactChangeReply`. Asi las pantallas deciden
/// con [OtherAddressRejection] y no con los `code` del backend.
sealed class OtherAddressReply {
  const OtherAddressReply();
}

/// La escritura salio bien.
final class OtherAddressDone extends OtherAddressReply {
  /// Crea el exito.
  const OtherAddressDone();
}

/// El servidor la rechazo por un motivo conocido.
final class OtherAddressRejected extends OtherAddressReply {
  /// Crea el rechazo.
  const OtherAddressRejected(this.reason, this.message);

  /// Que hacer.
  final OtherAddressRejection reason;

  /// Texto para mostrar.
  final String message;
}

/// Fallo no reconocido: red, permisos, servidor, contrato cambiado.
final class OtherAddressFailed extends OtherAddressReply {
  /// Crea el fallo.
  const OtherAddressFailed(this.failure);

  /// El fallo traducido.
  final Failure failure;
}
