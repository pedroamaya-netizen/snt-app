import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

/// Que dato de contacto se cambia.
///
/// Los dos telefonos son solo moviles y piden un codigo por SMS al numero
/// nuevo. El principal es el destino de los SMS de la cuenta; el secundario
/// se ofrece desde el 2026-11-16 (decision de Ezequiel) y no lo cambia.
enum ContactKind {
  /// Correo de la cuenta.
  email,

  /// Telefono principal (`TELEFONO_1`), solo movil.
  phone,

  /// Telefono secundario (`TELEFONO_2`), solo movil.
  secondaryPhone,
}

/// Contacto vigente de la cuenta, tal como lo ve el servicio de cambio
/// (`GET /api/user/contact/me`).
final class AccountContact {
  /// Crea el contacto.
  const AccountContact({this.email, this.primaryPhone, this.secondaryPhone});

  /// Correo, o `null` si no tiene.
  final String? email;

  /// Telefono principal normalizado por el backend (`+58414...` o un fijo),
  /// o `null` si no tiene.
  final String? primaryPhone;

  /// Telefono secundario normalizado (`+58414...`), o `null` si no tiene.
  final String? secondaryPhone;
}

/// Desde cuando se puede volver a cambiar cada dato
/// (`GET /api/user/contact-change/availability`).
///
/// Cada dato tiene su ventana de 48 h: cambiar el correo no espera al
/// telefono, pero un cambio de domicilio abre la de todos. **Es
/// orientativa**: el guardado vuelve a comprobarla y responde 409 si otra
/// escritura la abrio entre tanto.
final class ContactChangeAvailability {
  /// Crea la disponibilidad con la hora de reintento de cada dato cerrado.
  const ContactChangeAvailability(this._retryAt);

  /// Sin ninguna ventana. Es lo que se supone si la consulta falla: el
  /// guardado tiene la ultima palabra.
  static const open = ContactChangeAvailability({});

  final Map<ContactKind, DateTime> _retryAt;

  /// Desde cuando se puede cambiar [kind], o `null` si ya se puede.
  DateTime? retryAt(ContactKind kind) => _retryAt[kind];
}

/// [instant] en hora de Caracas como `17/11/2026 a las 12:13`, el formato del
/// 409 de auth-service ("...a partir del {0} a las {1}").
///
/// Venezuela esta en UTC-4 todo el año, asi que no hace falta una base de
/// zonas: la hora no depende de la zona del telefono. Los minutos se
/// redondean hacia arriba, como hace el servidor, para no prometer un minuto
/// en el que todavia se rechaza.
String caracasDateTime(DateTime instant) {
  final utc = instant.toUtc();
  final ceiled = utc.second == 0 && utc.millisecond == 0 && utc.microsecond == 0
      ? utc
      : DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute + 1);
  final local = ceiled.subtract(const Duration(hours: 4));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} a las '
      '${two(local.hour)}:${two(local.minute)}';
}

/// [phone] en formato nacional, solo digitos: `+58414...`, `58414...`,
/// `414...` (sin el 0) y `0414-...` dan `0414...`. Un fijo queda en sus
/// digitos.
String nationalPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('58')) {
    return '0${digits.substring(2)}';
  }
  if (digits.length == 10 && digits.startsWith('4')) return '0$digits';
  return digits;
}

/// Resultado de pedir el codigo para el dato nuevo.
sealed class ContactCodeRequest {
  const ContactCodeRequest();
}

/// Se envio el codigo al dato nuevo.
final class ContactCodeSent extends ContactCodeRequest {
  /// Crea el envio.
  const ContactCodeSent({
    required this.verificationId,
    required this.maskedDestination,
    this.expiresAt,
  });

  /// Identificador que el guardado manda junto con el codigo.
  final String verificationId;

  /// Destino enmascarado, para mostrar a donde llego.
  final String maskedDestination;

  /// Vencimiento del codigo, si el servidor lo informo.
  final DateTime? expiresAt;
}

/// El dato ya es el actual: no se envio nada.
///
/// En el telefono significa que el numero **ya es el destino de los SMS**,
/// que no siempre es el principal que se muestra.
final class ContactUnchanged extends ContactCodeRequest {
  /// Crea el resultado.
  const ContactUnchanged();
}

/// Que hacer con un rechazo conocido del servicio de cambio.
enum ContactChangeRejection {
  /// Codigo incorrecto o mal escrito: se reintenta con el mismo envio.
  retryCode,

  /// El codigo ya no sirve (vencido, de otro dato, agotado, gastado): hay
  /// que pedir otro.
  newCode,

  /// El servicio de verificacion no respondio: se reintenta el guardado.
  retrySave,

  /// Sin salida desde esta pantalla: ventana de 48 h, dato de otro
  /// contribuyente, cuenta sin direccion.
  stop,

  /// El dato o la cuenta no sirven (formato, dominio desechable, rol).
  invalid,
}

/// Respuesta de una llamada de cambio de contacto.
///
/// No es un [Result]: ademas del exito y del fallo generico, distingue el
/// rechazo conocido, que trae el texto del servidor y que hacer con el.
sealed class ContactChangeReply<T> {
  const ContactChangeReply();
}

/// La llamada salio bien.
final class ContactChangeOk<T> extends ContactChangeReply<T> {
  /// Crea el exito.
  const ContactChangeOk(this.value);

  /// Lo que devolvio.
  final T value;
}

/// El servidor rechazo la llamada por un motivo conocido.
final class ContactChangeRejected<T> extends ContactChangeReply<T> {
  /// Crea el rechazo.
  const ContactChangeRejected(this.reason, this.message);

  /// Que hacer.
  final ContactChangeRejection reason;

  /// Texto del servidor, listo para mostrar.
  final String message;
}

/// Fallo no reconocido: red, servidor sin texto, contrato cambiado.
final class ContactChangeFailed<T> extends ContactChangeReply<T> {
  /// Crea el fallo.
  const ContactChangeFailed(this.failure);

  /// El fallo traducido.
  final Failure failure;
}

/// Cambio del correo y de los telefonos de quien inicio sesion, con un
/// codigo al dato nuevo (auth-service).
///
/// Es Dart puro y **nunca lanza**.
///
/// | Metodo | Path |
/// |---|---|
/// | [contact] | `GET /api/user/contact/me` |
/// | [availability] | `GET /api/user/contact-change/availability` |
/// | [requestCode] | `POST /api/user/contact-change/otp` |
/// | [save] | `PUT /api/user/contact-change/email`, `.../primary-phone` o `.../secondary-phone` |
abstract interface class ContactChangeRepository {
  /// Contacto vigente de la cuenta.
  Future<Result<AccountContact>> contact();

  /// Que datos estan en su ventana de 48 h y hasta cuando.
  Future<Result<ContactChangeAvailability>> availability();

  /// Envia un codigo a [value], el dato nuevo.
  Future<ContactChangeReply<ContactCodeRequest>> requestCode(
    ContactKind kind,
    String value,
  );

  /// Guarda [value] con el codigo recibido.
  ///
  /// [verificationId] y [code] van nulos solo en el telefono que ya es
  /// destino de los SMS: el backend lo acepta sin codigo.
  Future<ContactChangeReply<void>> save(
    ContactKind kind,
    String value, {
    String? verificationId,
    String? code,
  });
}
