import 'package:flutter/foundation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/dtos/registration_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/username_check.dart';

/// Cuerpos y respuestas de `/api/onboarding/process/new-person`.
///
/// Escritos a mano: las respuestas son chicas, los errores traen campos
/// propios y el cliente REST las recibe crudas (ver `NewPersonApi`).

/// Cuerpo de abrir el proceso.
Map<String, dynamic> openProcessBody({
  required String serial,
  String? captchaToken,
}) => {
  'identificationCode': 'CI',
  'identificationSerial': serial,
  'captchaToken': ?captchaToken,
};

/// Cuerpo de la certificacion del SAIME. `operation` es obligatorio desde
/// `a88b08b6` (develop, 2026-11-13): una persona nueva es `REGISTRATION`, que
/// el backend le pasa a BCS como `REGISTRO`.
Map<String, dynamic> certificationBody({
  required String serial,
  required String referenceCode,
}) => {
  'identificationCode': 'CI',
  'identificationSerial': serial,
  'referenceCode': referenceCode,
  'operation': 'REGISTRATION',
};

/// Cuerpo con solo el token del proceso.
Map<String, dynamic> sessionTokenBody(String sessionToken) => {
  'sessionToken': sessionToken,
};

/// Cuerpo del registro: `sessionToken`, `nacionalidad` y `direccionFiscal`.
///
/// El correo y el telefono **no** viajan: el servidor usa los verificados e
/// ignora `telefonoSecundario`. Para una cedula `V` la nacionalidad se ignora
/// y el servidor pone `VE`; para `E` es obligatoria.
Map<String, dynamic> registrationBody({
  required String sessionToken,
  required FiscalAddress address,
  String? nationalityCode,
  PersonalData? personalData,
}) {
  final fields = FiscalAddressRequestDto.from(
    address: address,
    phone: '',
    email: '',
  ).toJson()..removeWhere((key, _) => key == 'correo');
  return {
    'sessionToken': sessionToken,
    'nacionalidad': nationalityCode ?? 'VE',
    'direccionFiscal': {
      ...fields,
      'telefonoPrincipal': '',
      'telefonoSecundario': '',
    },
    ...?switch (personalData) {
      null => null,
      final data => personalDataFields(data),
    },
  };
}

/// Los siete datos personales opcionales de `registration`. Los segundos
/// nombre y apellido vacios no viajan; `civilState` es un entero JSON.
Map<String, dynamic> personalDataFields(PersonalData data) {
  String? optional(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  String two(int value) => value.toString().padLeft(2, '0');
  final birth = data.birthDate;
  return {
    'firstName': data.firstName.trim(),
    'secondName': ?optional(data.secondName),
    'firstSurname': data.firstSurname.trim(),
    'secondSurname': ?optional(data.secondSurname),
    'birthDate': '${birth.year}-${two(birth.month)}-${two(birth.day)}',
    'gender': data.sex.code,
    'civilState': data.maritalStatus.code,
  };
}

/// Cuerpo de la disponibilidad del usuario.
Map<String, dynamic> usernameAvailabilityBody({
  required String sessionToken,
  required String username,
}) => {'sessionToken': sessionToken, 'username': username};

/// Respuesta 200 de la disponibilidad del usuario:
/// `{available, reason, suggestions}`.
@immutable
class UsernameAvailabilityDto {
  /// Crea el DTO.
  const UsernameAvailabilityDto({
    required this.available,
    this.reason,
    this.suggestions = const [],
  });

  /// Lee el JSON.
  factory UsernameAvailabilityDto.fromJson(Map<String, dynamic> json) =>
      UsernameAvailabilityDto(
        available: json['available'] as bool,
        reason: json['reason'] as String?,
        suggestions: _suggestionsOf(json['suggestions']),
      );

  /// `true` si esta libre.
  final bool available;

  /// `TAKEN`, `CONTAINS_DOCUMENT` o `INVALID_FORMAT`; `null` si esta libre.
  final String? reason;

  /// Usuarios libres que propone el servidor.
  final List<String> suggestions;

  /// El resultado. Lanza si [reason] no es uno de los del contrato: sin saber
  /// por que, no se le puede decir a la persona que su usuario no sirve.
  UsernameCheck toEntity() {
    if (available) return const UsernameFree();
    return UsernameRejected(
      switch (reason) {
        'TAKEN' => UsernameRejection.taken,
        'CONTAINS_DOCUMENT' => UsernameRejection.containsDocument,
        'INVALID_FORMAT' => UsernameRejection.invalid,
        _ => throw FormatException('reason desconocido: $reason'),
      },
      suggestions: suggestions,
    );
  }
}

/// Los textos no vacios de una lista de propuestas.
List<String> _suggestionsOf(Object? value) => [
  if (value is List)
    for (final item in value)
      if (item is String && item.isNotEmpty) item,
];

/// Cuerpo del cierre. La clave no se imprime nunca.
Map<String, dynamic> completionBody({
  required String sessionToken,
  required String password,
  required String username,
}) => {
  'sessionToken': sessionToken,
  'username': username,
  'password': password,
  'passwordConfirmation': password,
};

/// Respuesta 200 de abrir.
@immutable
class NewPersonOpenDto {
  /// Crea el DTO.
  const NewPersonOpenDto({
    required this.sessionToken,
    required this.referenceCode,
    this.expiresAt,
  });

  /// Lee el JSON. Sin token o referencia no hay proceso que seguir.
  factory NewPersonOpenDto.fromJson(Map<String, dynamic> json) =>
      NewPersonOpenDto(
        sessionToken: json['sessionToken'] as String,
        referenceCode: json['referenceCode'] as String,
        expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      );

  /// Token del proceso.
  final String sessionToken;

  /// Referencia de la certificacion.
  final String referenceCode;

  /// Vencimiento.
  final DateTime? expiresAt;
}

/// Respuesta 200 del cierre.
@immutable
class NewPersonCompletionDto {
  /// Crea el DTO.
  const NewPersonCompletionDto({
    required this.token,
    required this.rif,
    this.username,
  });

  /// Lee el JSON.
  factory NewPersonCompletionDto.fromJson(Map<String, dynamic> json) =>
      NewPersonCompletionDto(
        token: json['token'] as String,
        rif: json['rif'] as String,
        username: json['username'] as String?,
      );

  /// JWT de la cuenta nueva.
  final String token;

  /// RIF asignado.
  final String rif;

  /// Usuario de la cuenta tal como quedo guardado (en minusculas): es el del
  /// siguiente `signin`. Lo manda `feat/username-instead-of-rif`; se tolera
  /// ausente y entonces el router usa el que eligio la persona.
  final String? username;
}

/// Cuerpo de error del servicio: `message`, `status` y, en el 409 de "RIF
/// sin cuenta", `rif` y `nextAction: SIGNUP`.
@immutable
class NewPersonErrorDto {
  /// Crea el DTO.
  const NewPersonErrorDto({
    this.message,
    this.rif,
    this.nextAction,
    this.code,
    this.suggestions = const [],
  });

  /// Lee el cuerpo, o `null` si no es un objeto JSON.
  static NewPersonErrorDto? tryFrom(Object? data) {
    if (data is! Map) return null;
    String? text(String key) {
      final value = data[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return NewPersonErrorDto(
      message: text('message'),
      rif: text('rif'),
      nextAction: text('nextAction'),
      code: text('code'),
      suggestions: _suggestionsOf(data['suggestions']),
    );
  }

  /// Texto para mostrar.
  final String? message;

  /// RIF asignado sin cuenta.
  final String? rif;

  /// `COMPLETE` cuando el RIF no tiene cuenta: se crea con `completion` y la
  /// clave. Antes del 2026-11-11 era `SIGNUP`; se acepta igual, pero la app
  /// ya no llama a `/api/auth/signup`.
  final String? nextAction;

  /// Codigo estable del error.
  final String? code;

  /// Usuarios libres que propone el servidor junto a [usernameTaken].
  final List<String> suggestions;

  /// `true` si el usuario elegido ya existe.
  bool get usernameTaken => code == 'ONBOARDING_NEW_PERSON_USERNAME_TAKEN';

  /// `true` si el usuario elegido no cumple las reglas.
  bool get usernameInvalid => code == 'ONBOARDING_NEW_PERSON_USERNAME_INVALID';

  /// `true` si es el 409 estructurado de "RIF sin cuenta".
  bool get rifWithoutAccount =>
      (nextAction == 'COMPLETE' || nextAction == 'SIGNUP') && rif != null;
}
