import 'package:seniat/features/recovery/domain/entities/recovery_document.dart';

/// Reglas de la recuperacion que no dependen del servidor.

/// El documento en mayusculas y sin espacios, guiones ni puntos.
String normalizeDocument(String input) =>
    input.toUpperCase().replaceAll(RegExp(r'[\s.\-]'), '');

final _cedula = RegExp(r'^[VE]\d{6,8}$');
final _rif = RegExp(r'^[VEJGPC]\d{9}$');

/// `true` si el documento tiene la forma que acepta el padron.
///
/// La cedula lleva su letra `V` o `E`: el servidor la exige, porque los
/// mismos digitos pueden ser de una V y de una E distintas.
bool isValidDocument(RecoveryDocument document) {
  final number = normalizeDocument(document.number);
  return switch (document.type) {
    RecoveryDocumentType.cedula => _cedula.hasMatch(number),
    RecoveryDocumentType.rif => _rif.hasMatch(number),
  };
}

/// Lo que viaja en `documentNumber`.
///
/// Los dos van con su letra y sin guiones ni puntos: la cedula como
/// `V26848693` y el RIF como `V270796725`. Desde core-backend 3b56aeca
/// (2026-10-29) una cedula sin letra se rechaza con "La cédula debe comenzar
/// con V o E..."; el DTO rechaza el guion (`[A-Za-z0-9]{1,10}`).
String wireDocumentNumber(RecoveryDocument document) =>
    normalizeDocument(document.number);

/// `true` si es el RIF de una empresa, un organismo o un consejo comunal.
///
/// El padron solo tiene preguntas para las personalidades 1, 2 y 4, asi que a
/// estos documentos la recuperacion no les sirve. Es una regla general por la
/// letra: no revela nada de un RIF concreto. Las sucesiones no se distinguen
/// asi y reciben el rechazo del servidor.
bool isCompanyDocument(RecoveryDocument document) =>
    document.type == RecoveryDocumentType.rif &&
    RegExp('^[JGC]').hasMatch(normalizeDocument(document.number));

/// Nombre enmascarado antes de validar el rostro (`nombreOculto` de
/// SeniatApp 2): las dos primeras letras de cada nombre y el resto en puntos.
String maskName(String fullName) =>
    fullName.trim().split(RegExp(r'\s+')).map(_maskWord).join(' ');

/// Una palabra con sus dos primeras letras y al menos tres puntos.
String _maskWord(String word) {
  if (word.length <= 2) return word;
  final hidden = word.length - 2;
  return '${word.substring(0, 2)}${'•' * (hidden < 3 ? 3 : hidden)}';
}

/// RIF enmascarado (`rifOculto` de SeniatApp 2): los tres primeros y los dos
/// ultimos caracteres.
String maskRif(String rif) {
  final clean = normalizeDocument(rif);
  if (clean.length < 6) return clean;
  return '${clean.substring(0, 3)}•••••${clean.substring(clean.length - 2)}';
}

/// Cedula con el grupo del medio oculto: `V-22.•••.222`.
String maskIdNumber(String letter, String number) {
  final digits = number.replaceAll(RegExp(r'\D'), '');
  final grouped = digits.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  final groups = grouped.split('.');
  if (groups.length < 3) return '$letter-$grouped';
  return '$letter-${groups.first}.•••.${groups.last}';
}

final _venezuelanMobile = RegExp(r'^\+58(\d{3})(\d{3})(\d{4})$');

/// El destino del codigo para leerlo: un celular E.164 como
/// `+58 414-123-4567`. Cualquier otra cosa se muestra tal cual.
String displayDestination(String raw) {
  final match = _venezuelanMobile.firstMatch(raw.trim());
  if (match == null) return raw;
  return '+58 ${match[1]}-${match[2]}-${match[3]}';
}
