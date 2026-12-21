import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';

part 'auth_dtos.freezed.dart';
part 'auth_dtos.g.dart';

/// Cuerpo de `POST /api/auth/signin`.
///
/// Ojo con los nombres: el token de captcha que en `POST /api/captcha` es
/// `token` aca es `captchaToken`. No es un error de transcripcion, es asi en
/// el backend.
@freezed
abstract class SignInRequestDto with _$SignInRequestDto {
  /// Crea el request. `explicitToJson`: [device] viaja como objeto.
  @JsonSerializable(explicitToJson: true)
  const factory SignInRequestDto({
    /// Usuario: el RIF (`V123456789`) o el del portal SENIAT. **No es un
    /// correo**. El backend lo pasa a minusculas.
    required String user,

    /// Clave en texto plano. Viaja solo sobre https.
    required String password,

    /// UUID del captcha, ya verificado con `POST /api/captcha`. Opcional
    /// desde el captcha por riesgo (2026-11-23): solo viaja cuando el backend
    /// lo pidio. Sin el, no se manda la clave.
    @JsonKey(includeIfNull: false) String? captchaToken,

    /// Canal de la sesion, que el backend guarda en el JWT. Siempre es el de
    /// la app: va por defecto para que ningun login pueda salir sin el.
    @Default(SignInRequestDto.mobileChannel) String channel,

    /// El telefono (auth-service, 2026-11-25): lo que se ve en «Dispositivos
    /// y sesiones» y lo que dispara el aviso de dispositivo nuevo. Opcional:
    /// sin el, la sesion sale como dispositivo desconocido.
    @JsonKey(includeIfNull: false) SignInDeviceDto? device,
  }) = _SignInRequestDto;

  /// Deserializa desde JSON.
  factory SignInRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SignInRequestDtoFromJson(json);

  /// Canal de esta app. Los otros son `WEB_CONTRIBUYENTE` y `WEB_FUNCIONARIO`.
  static const mobileChannel = 'MOBILE';
}

/// `device` del `signin`. Los campos llegan limpios y recortados
/// (`DeviceIdentity.of`): un 400 por el dispositivo impediria entrar.
@freezed
abstract class SignInDeviceDto with _$SignInDeviceDto {
  /// Crea el DTO.
  const factory SignInDeviceDto({
    /// «iPhone 16 Pro», «Galaxy S23». Hasta 100 caracteres.
    required String name,

    /// «iOS 18», «Android 15». Hasta 50 caracteres.
    required String os,

    /// Version de la app. Hasta 20 caracteres.
    @JsonKey(includeIfNull: false) String? appVersion,
  }) = _SignInDeviceDto;

  /// Deserializa desde JSON.
  factory SignInDeviceDto.fromJson(Map<String, dynamic> json) =>
      _$SignInDeviceDtoFromJson(json);
}

/// Respuesta de `POST /api/auth/signin`.
///
/// Un token opaco, sin datos del usuario y sin renovacion: vence tras 30
/// minutos sin actividad o a las 8 horas. Para saber quien entro hay que
/// llamar despues a `GET /api/auth/me`. Es tambien la respuesta de
/// `signin-switch` y `signin-back`.
@freezed
abstract class SignInResponseDto with _$SignInResponseDto {
  /// Crea el DTO.
  const factory SignInResponseDto({
    /// Token de sesion opaco, de unos 43 caracteres. No se decodifica.
    required String token,
  }) = _SignInResponseDto;

  /// Deserializa desde JSON.
  factory SignInResponseDto.fromJson(Map<String, dynamic> json) =>
      _$SignInResponseDtoFromJson(json);
}

/// Respuesta de `GET /api/auth/session/active`.
///
/// `active` dice si el usuario tiene una sesion viva en el canal consultado.
/// Un usuario que no existe tambien responde `false`: el backend no distingue
/// los dos casos para no revelar que cuentas existen.
@freezed
abstract class SessionActiveResponseDto with _$SessionActiveResponseDto {
  /// Crea el DTO.
  const factory SessionActiveResponseDto({
    /// `true` si un `signin` en ese canal cerraria una sesion abierta.
    required bool active,
  }) = _SessionActiveResponseDto;

  /// Deserializa desde JSON.
  factory SessionActiveResponseDto.fromJson(Map<String, dynamic> json) =>
      _$SessionActiveResponseDtoFromJson(json);
}

/// Respuesta de `GET /api/auth/me`.
///
/// Ademas de `userId`, `username` y `roles`, trae la identidad del
/// contribuyente: RIF, nombre, personalidad, tipo y si es agente de
/// retencion. Solo se modela lo que la app usa; el resto de los campos se
/// ignora.
///
/// **Escrito a mano y no con freezed**: `roles` es una coleccion, y freezed
/// 3.2.5 genera para ese caso un constructor que no compila (ver la seccion de
/// trampas de CLAUDE.md).
@immutable
class MeResponseDto {
  /// Crea el DTO.
  const MeResponseDto({
    required this.userId,
    required this.username,
    required this.roles,
    this.userRif,
    this.nombreCompleto,
    this.personalidad,
    this.tipoContribuyente,
    this.indAgenteRet,
    this.empresas = const [],
    this.origen,
    this.origenUsername,
    this.onboarding = true,
    this.documentoIdentidad,
  });

  /// Deserializa desde JSON.
  ///
  /// `roles` se recorre elemento por elemento en vez de castear la lista
  /// entera: un `as List<String>` sobre la `List<dynamic>` que devuelve
  /// `jsonDecode` lanza en runtime aunque los elementos sean todos strings.
  factory MeResponseDto.fromJson(Map<String, dynamic> json) => MeResponseDto(
    userId: (json['userId'] as num).toInt(),
    username: json['username'] as String,
    roles: (json['roles'] as List<dynamic>? ?? const [])
        .map((role) => role.toString())
        .toList(growable: false),
    userRif: _text(json['userRif']),
    nombreCompleto: _text(json['nombreCompleto']),
    personalidad: _text(json['personalidad']),
    tipoContribuyente: _text(json['tipoContribuyente']),
    indAgenteRet: _text(json['indAgenteRet']),
    empresas: [
      for (final item in json['empresas'] as List<dynamic>? ?? const [])
        if (item is Map<String, dynamic>) EmpresaDto.fromJson(item),
    ],
    origen: switch (json['origen']) {
      final num value => value.toInt(),
      _ => null,
    },
    origenUsername: _text(json['origenUsername']),
    // Solo un `false` explicito pide el onboarding: si el campo falta —un
    // ambiente con el auth-service anterior al 2026-10-05— no se encierra a
    // nadie en el flujo por un despliegue atrasado.
    onboarding: json['onboarding'] != false,
    // `_text` y no un cast: todavia no se sabe si llega como texto o como
    // numero.
    documentoIdentidad: _text(json['documentoIdentidad']),
  );

  /// Lee un campo de texto opcional.
  ///
  /// El backend a veces manda la **cadena** `"null"` en vez del valor `null`
  /// (pasa con `emailUsuario`). Se trata igual que la ausencia.
  static String? _text(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
  }

  /// Identificador numerico del usuario.
  final int userId;

  /// Nombre de usuario (claim `sub`).
  final String username;

  /// Roles crudos, tal como los nombra el backend.
  final List<String> roles;

  /// RIF del contribuyente, sin guiones.
  final String? userRif;

  /// Nombre completo o razon social.
  final String? nombreCompleto;

  /// Codigo de personalidad (`1` natural venezolana, `3` juridica...).
  final String? personalidad;

  /// Codigo de tipo de contribuyente (`00` ordinario, `10` especial...).
  final String? tipoContribuyente;

  /// `S` si es agente de retencion.
  final String? indAgenteRet;

  /// Relaciones con otros contribuyentes (claim `empresas`).
  ///
  /// En un token de `signin-switch` siguen siendo las del usuario de
  /// **origen**, para poder saltar a otra empresa sin volver primero.
  final List<EmpresaDto> empresas;

  /// `userId` del usuario que hizo el switch. Solo viene en un token de
  /// `signin-switch`.
  final int? origen;

  /// `username` del usuario que hizo el switch. Solo viene en un token de
  /// `signin-switch`.
  final String? origenUsername;

  /// `true` si el documento del contribuyente ya tiene una verificacion facial
  /// de SAIME con resultado `VERIFIED` (`SC_VERIFICACIONES_T`).
  ///
  /// Es lo que el backend llama "onboarding": `false` significa que el
  /// usuario todavia no hizo el flujo de activacion. En un token de
  /// `signin-switch` es el estado del RIF de la **empresa**. Con el token
  /// opaco `/me` lo lee de la base en cada llamada.
  final bool onboarding;

  /// Numero del documento de identidad de la persona, sin la letra.
  ///
  /// Lo pidio la app el 2026-10-21 para comparar la cedula del panel de una
  /// empresa con la cuenta que entra: el RIF no siempre la contiene. Puede no
  /// venir (backend todavia no lo desplego) y viaja tal cual llegue.
  final String? documentoIdentidad;
}

/// Una fila del claim `empresas` de `GET /api/auth/me`.
///
/// Escrita a mano para leer con `MeResponseDto._text`, que trata la cadena
/// `"null"` como ausencia.
@immutable
class EmpresaDto {
  /// Crea el DTO.
  const EmpresaDto({
    this.razonSocial,
    this.tipoRelacion,
    this.rifRelacion,
    this.relacionRazonSocial,
  });

  /// Deserializa desde JSON.
  factory EmpresaDto.fromJson(Map<String, dynamic> json) => EmpresaDto(
    razonSocial: MeResponseDto._text(json['razonSocial']),
    tipoRelacion: MeResponseDto._text(json['tipoRelacion']),
    rifRelacion: MeResponseDto._text(json['rifRelacion']),
    relacionRazonSocial: MeResponseDto._text(json['relacionRazonSocial']),
  );

  /// Nombre del usuario de origen. No se usa: es el propio usuario.
  final String? razonSocial;

  /// Tipo de relacion ("DIRECTIVO", "SOCIO"...).
  final String? tipoRelacion;

  /// RIF del otro contribuyente. Es el que acepta `signin-switch`.
  final String? rifRelacion;

  /// Nombre o razon social del otro contribuyente.
  final String? relacionRazonSocial;
}

/// Cuerpo de `POST /api/auth/signin/switch`.
@freezed
abstract class SwitchSessionRequestDto with _$SwitchSessionRequestDto {
  /// Crea el request.
  const factory SwitchSessionRequestDto({
    /// RIF de la empresa, sin guiones y en mayusculas (`J401084400`).
    required String rif,
  }) = _SwitchSessionRequestDto;

  /// Deserializa desde JSON.
  factory SwitchSessionRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SwitchSessionRequestDtoFromJson(json);
}

/// Conversion de [MeResponseDto] al modelo de negocio.
///
/// El mapeo DTO -> entity vive en `data`, nunca en la UI ni en un notifier.
extension MeResponseDtoMapper on MeResponseDto {
  /// Devuelve la entity equivalente.
  ///
  /// Los roles que esta app no conoce se mapean a [UserRole.unknown] en vez de
  /// lanzar: un rol nuevo del lado del servidor no puede dejar sin entrar a
  /// alguien cuyo token es valido.
  User toEntity() => User(
    id: userId,
    username: username,
    roles: roles.map(UserRole.fromName).toList(growable: false),
    taxpayer: TaxpayerIdentity.tryParse(
      rif: userRif,
      displayName: nombreCompleto,
      personhoodCode: personalidad,
      regimeCode: tipoContribuyente,
      withholdingFlag: indAgenteRet,
    ),
    links: SessionLinks(
      companies: SessionCompany.fromRelations([
        for (final empresa in empresas)
          (
            rif: empresa.rifRelacion,
            legalName: empresa.relacionRazonSocial,
            relation: empresa.tipoRelacion,
          ),
      ]),
      origin: origen != null && origenUsername != null
          ? SessionOrigin(username: origenUsername!)
          : null,
    ),
    hasCompletedOnboarding: onboarding,
    idNumber: _digitsOf(documentoIdentidad),
  );

  /// Solo los digitos de [value], o `null` si no tiene ninguno o viene
  /// enmascarado.
  ///
  /// El formato no esta confirmado: asi da igual si llega con la letra, con
  /// puntos o como numero. Desde el token opaco `/me` lo enmascara
  /// (`V-****7106`): los digitos visibles no son la cedula, y tomarlos haria
  /// fallar cada comparacion. Sin el dato, quien lo usa saca la cedula del
  /// RIF, que no viene enmascarado.
  static String? _digitsOf(String? value) {
    if (value == null || value.contains('*')) return null;
    final digits = value.replaceAll(RegExp('[^0-9]'), '');
    return digits.isEmpty ? null : digits;
  }
}

/// Conversion de [SignInResponseDto] a las credenciales de sesion.
extension SignInResponseDtoMapper on SignInResponseDto {
  /// Devuelve los tokens de sesion.
  AuthTokens toTokens() => AuthTokens(accessToken: token);
}
