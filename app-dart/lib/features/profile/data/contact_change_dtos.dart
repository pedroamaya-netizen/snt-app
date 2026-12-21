/// DTO de `/api/user/contact-change/*` y `/api/user/contact/me`
/// (auth-service), con los nombres del backend.
library;

/// Cuerpo de `POST /api/user/contact-change/otp`.
class ContactChangeOtpRequestDto {
  /// Crea el cuerpo.
  const ContactChangeOtpRequestDto({
    required this.channel,
    required this.destination,
  });

  /// `EMAIL` o `SMS`.
  final String channel;

  /// El dato nuevo, al que va el codigo.
  final String destination;

  /// Serializa al JSON del backend.
  Map<String, dynamic> toJson() => {
    'channel': channel,
    'destination': destination,
  };
}

/// Respuesta de `POST /api/user/contact-change/otp`.
///
/// Con `result` = `UNCHANGED` solo viene `result`.
class ContactChangeOtpResponseDto {
  /// Crea la respuesta.
  const ContactChangeOtpResponseDto({
    required this.result,
    this.verificationId,
    this.channel,
    this.maskedDestination,
    this.expiresAt,
    this.attemptsLeft,
  });

  /// Lee el JSON del backend.
  factory ContactChangeOtpResponseDto.fromJson(Map<String, dynamic> json) =>
      ContactChangeOtpResponseDto(
        result: json['result'] as String,
        // Llega como texto ("3401"); se acepta un numero por las dudas.
        verificationId: json['verificationId']?.toString(),
        channel: json['channel'] as String?,
        maskedDestination: json['maskedDestination'] as String?,
        expiresAt: json['expiresAt'] as String?,
        attemptsLeft: (json['attemptsLeft'] as num?)?.toInt(),
      );

  /// `SENT` o `UNCHANGED`.
  final String result;

  /// Lo que el guardado manda junto con el codigo.
  final String? verificationId;

  /// Canal por el que salio.
  final String? channel;

  /// Destino enmascarado.
  final String? maskedDestination;

  /// Vencimiento, ISO 8601.
  final String? expiresAt;

  /// Intentos que admite el codigo.
  final int? attemptsLeft;
}

/// Cuerpo de `PUT /api/user/contact-change/email`.
class ChangeEmailRequestDto {
  /// Crea el cuerpo.
  const ChangeEmailRequestDto({
    required this.email,
    required this.verificationId,
    required this.code,
  });

  /// Correo nuevo.
  final String email;

  /// El de `otp`.
  final String verificationId;

  /// Los seis digitos que llegaron.
  final String code;

  /// Serializa al JSON del backend.
  Map<String, dynamic> toJson() => {
    'email': email,
    'verificationId': verificationId,
    'code': code,
  };
}

/// Cuerpo de `PUT /api/user/contact-change/primary-phone` y de
/// `.../secondary-phone`, que son iguales.
///
/// Sin [verificationId] ni [code] cuando el movil ya es el destino de los
/// SMS: esas claves no se mandan.
class ChangePhoneRequestDto {
  /// Crea el cuerpo.
  const ChangePhoneRequestDto({
    required this.phone,
    this.verificationId,
    this.code,
  });

  /// Movil nuevo, solo digitos.
  final String phone;

  /// El de `otp`.
  final String? verificationId;

  /// Los seis digitos que llegaron.
  final String? code;

  /// Serializa al JSON del backend, sin las claves nulas.
  Map<String, dynamic> toJson() => {
    'phone': phone,
    'verificationId': ?verificationId,
    'code': ?code,
  };
}

/// Un dato de `GET /api/user/contact-change/availability`.
class FieldAvailabilityDto {
  /// Crea el dato.
  const FieldAvailabilityDto({required this.editable, this.retryAvailableAt});

  /// Lee el JSON del backend. Sin `editable` se lo da por abierto: la
  /// consulta es orientativa y el guardado vuelve a comprobar.
  factory FieldAvailabilityDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const FieldAvailabilityDto(editable: true);
    }
    return FieldAvailabilityDto(
      editable: json['editable'] as bool? ?? true,
      retryAvailableAt: json['retryAvailableAt'] as String?,
    );
  }

  /// Si se puede cambiar ahora.
  final bool editable;

  /// ISO 8601 con la zona de Caracas (`2026-11-15T12:12:00-04:00`). Solo
  /// viene con [editable] en `false`.
  final String? retryAvailableAt;

  /// El instante de reintento, o `null` si esta abierto o la fecha no se
  /// puede leer.
  DateTime? get retryAt =>
      editable ? null : DateTime.tryParse(retryAvailableAt ?? '');
}

/// Respuesta de `GET /api/user/contact-change/availability`. Las tres
/// claves siempre vienen.
class ContactChangeAvailabilityDto {
  /// Crea la respuesta.
  const ContactChangeAvailabilityDto({
    required this.email,
    required this.primaryPhone,
    required this.secondaryPhone,
  });

  /// Lee el JSON del backend.
  factory ContactChangeAvailabilityDto.fromJson(Map<String, dynamic> json) =>
      ContactChangeAvailabilityDto(
        email: FieldAvailabilityDto.fromJson(json['email']),
        primaryPhone: FieldAvailabilityDto.fromJson(json['primaryPhone']),
        secondaryPhone: FieldAvailabilityDto.fromJson(json['secondaryPhone']),
      );

  /// Correo.
  final FieldAvailabilityDto email;

  /// Telefono principal.
  final FieldAvailabilityDto primaryPhone;

  /// Telefono secundario.
  final FieldAvailabilityDto secondaryPhone;
}

/// Respuesta de `GET /api/user/contact/me`.
class AccountContactDto {
  /// Crea la respuesta.
  const AccountContactDto({this.email, this.primaryPhone, this.secondaryPhone});

  /// Lee el JSON del backend.
  factory AccountContactDto.fromJson(Map<String, dynamic> json) =>
      AccountContactDto(
        email: json['email'] as String?,
        primaryPhone: json['primaryPhone'] as String?,
        secondaryPhone: json['secondaryPhone'] as String?,
      );

  /// Correo.
  final String? email;

  /// Telefono principal, destino de los SMS.
  final String? primaryPhone;

  /// Telefono secundario (`TELEFONO_2`), de la misma direccion que el
  /// principal.
  final String? secondaryPhone;
}
