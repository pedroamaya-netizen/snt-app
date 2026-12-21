import 'package:flutter/foundation.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/dtos/registration_dtos.dart';
import 'package:seniat/features/onboarding/data/dtos/saren_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

// DTOs de `onboarding/legal` de auth-service. Escritos a mano, como los de
// SAREN: llevan listas y mapas anidados, y freezed 3.2.5 no compila con
// campos de coleccion (ver CLAUDE.md).

/// Cuerpo de `identification-company`: la cuenta del portal de la empresa.
@immutable
class LegalCompanyCredentialsDto {
  /// Crea el cuerpo.
  const LegalCompanyCredentialsDto({
    required this.username,
    required this.password,
  });

  /// Usuario del portal de la empresa.
  final String username;

  /// Clave. Viaja solo sobre https y no se guarda.
  final String password;

  /// Serializa.
  Map<String, dynamic> toJson() => {'username': username, 'password': password};
}

/// Respuesta de `identification-company`.
@immutable
class LegalIdentificationDto {
  /// Crea el DTO.
  const LegalIdentificationDto({
    required this.legalSessionToken,
    required this.rif,
    required this.razonSocial,
    this.expiresAt,
    this.personas = const [],
    this.vinculadas,
  });

  /// Deserializa desde JSON.
  factory LegalIdentificationDto.fromJson(Map<String, dynamic> json) =>
      LegalIdentificationDto(
        legalSessionToken: json['legalSessionToken'] as String,
        rif: json['rif'] as String,
        razonSocial: json['razonSocial'] as String,
        expiresAt: json['expiresAt'] as String?,
        personas: [
          for (final person in json['personas'] as List<dynamic>? ?? const [])
            SarenPersonDto.fromJson(person as Map<String, dynamic>),
        ],
        vinculadas: switch (json['vinculadas']) {
          final List<dynamic> rows => [
            for (final row in rows)
              LinkedPersonDto.fromJson(row as Map<String, dynamic>),
          ],
          _ => null,
        },
      );

  /// Token de 30 minutos para vincular y activar.
  final String legalSessionToken;

  /// RIF crudo.
  final String rif;

  /// Razon social.
  final String razonSocial;

  /// ISO-8601.
  final String? expiresAt;

  /// Las personas de SAREN, con el mismo formato que `/api/saren/companies`.
  final List<SarenPersonDto> personas;

  /// Relaciones vigentes de la base nueva (backend `aea250aa`). `null` si la
  /// base nueva no respondio o el ambiente todavia no lo manda.
  final List<LinkedPersonDto>? vinculadas;
}

/// Una fila de `vinculadas` en `identification-company`.
@immutable
class LinkedPersonDto {
  /// Crea el DTO.
  const LinkedPersonDto({
    this.nombre,
    this.apellido,
    this.codigoRelacion,
    this.tipoRelacion,
    this.tipoDocumento,
    this.documento,
    this.authorized = false,
  });

  /// Deserializa desde JSON.
  factory LinkedPersonDto.fromJson(Map<String, dynamic> json) =>
      LinkedPersonDto(
        nombre: json['nombre'] as String?,
        apellido: json['apellido'] as String?,
        codigoRelacion: json['codigoRelacion'] as String?,
        tipoRelacion: json['tipoRelacion'] as String?,
        tipoDocumento: json['tipoDocumento'] as String?,
        documento: json['documento'] as String?,
        authorized: json['authorized'] as bool? ?? false,
      );

  /// Nombres.
  final String? nombre;

  /// Apellidos.
  final String? apellido;

  /// Cargo, `01` a `09`.
  final String? codigoRelacion;

  /// Nombre del cargo (`REPRESENTANTE LEGAL`).
  final String? tipoRelacion;

  /// Letra del documento (`V`).
  final String? tipoDocumento;

  /// Numero del documento, sin letra (`12345678`).
  final String? documento;

  /// `AUTORIZADO = 'S'`.
  final bool authorized;
}

/// Cuerpo de `activate-company`.
@immutable
class LegalTokenDto {
  /// Crea el cuerpo.
  const LegalTokenDto({required this.legalSessionToken});

  /// Token de la empresa.
  final String legalSessionToken;

  /// Serializa.
  Map<String, dynamic> toJson() => {'legalSessionToken': legalSessionToken};
}

/// Cuerpo de `unregistered/identification-company`.
///
/// Los nombres van en mayusculas, como los guarda el padron. La direccion
/// tiene la misma forma que la del canal asistido sin `fiscal` (siempre lo
/// es), y por eso sale de [FiscalAddressRequestDto].
@immutable
class NewCompanyRequestDto {
  /// Crea el cuerpo a partir de los campos ya armados.
  const NewCompanyRequestDto({required this.fields});

  /// Arma el cuerpo desde la solicitud del formulario.
  factory NewCompanyRequestDto.fromApplication(NewCompanyApplication app) {
    String up(String value) => value.trim().toUpperCase();
    final address =
        FiscalAddressRequestDto.from(
            address: app.address,
            phone: '',
            email: '',
          ).fields
          ..remove('fiscal')
          ..remove('referencia')
          ..remove('telefonoPrincipal')
          ..remove('correo');
    return NewCompanyRequestDto(
      fields: {
        'rif': app.rif.trim().toUpperCase(),
        'razonSocial': up(app.legalName),
        if (app.tradeName.trim().isNotEmpty)
          'nombreComercial': up(app.tradeName),
        'correo': app.email.trim(),
        'tipoSociedad': app.societyType?.code,
        'claseEmpresa': app.companyClass?.code,
        'registroMercantil': {
          'oficinaRegistro': app.registryOffice?.code,
          'numero': app.registryNumber.trim(),
          'tomo': app.registryVolume.trim(),
          'folio': app.registryFolio.trim(),
          'protocolo': up(app.registryProtocol),
          'fechaConstitucion': _date(app.incorporationDate),
        },
        'direccionFiscal': address,
        'actividadEconomica': {
          'ciiu': app.activity?.code,
          'identificacion': up(app.activityIdentification),
          'actividadPrincipal': up(app.mainActivity),
          'sector': app.sector?.wireValue,
        },
      },
    );
  }

  /// Campos del cuerpo.
  final Map<String, Object?> fields;

  /// Serializa.
  Map<String, dynamic> toJson() => Map<String, dynamic>.of(fields);

  /// `AAAA-MM-DD`, sin hora ni zona.
  static String? _date(DateTime? value) {
    if (value == null) return null;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}';
  }
}

/// Respuesta del 202 de la inscripcion y de la consulta de su estado.
@immutable
class InscriptionStatusDto {
  /// Crea el DTO.
  const InscriptionStatusDto({
    required this.legalSessionToken,
    required this.rif,
    required this.estado,
    this.expiresAt,
    this.razonSocial,
    this.mensaje,
  });

  /// Deserializa desde JSON.
  factory InscriptionStatusDto.fromJson(Map<String, dynamic> json) =>
      InscriptionStatusDto(
        legalSessionToken: json['legalSessionToken'] as String,
        rif: json['rif'] as String,
        estado: json['estado'] as String,
        expiresAt: json['expiresAt'] as String?,
        razonSocial: json['razonSocial'] as String?,
        mensaje: json['mensaje'] as String?,
      );

  /// Token de la inscripcion; con `COMPLETADA` sirve para vincular.
  final String legalSessionToken;

  /// RIF crudo enviado.
  final String rif;

  /// `EN_PROCESO`, `COMPLETADA` o `RECHAZADA`.
  final String estado;

  /// ISO-8601; solo con `COMPLETADA`.
  final String? expiresAt;

  /// Solo con `COMPLETADA`.
  final String? razonSocial;

  /// Motivo; solo con `RECHAZADA`.
  final String? mensaje;
}

/// Cuerpo de `join-person`.
@immutable
///
/// Es tambien el cuerpo de `person-status`, que pide los mismos tres campos.
class JoinPersonRequestDto {
  /// Crea el cuerpo.
  const JoinPersonRequestDto({
    required this.legalSessionToken,
    required this.identificationCode,
    required this.identificationSerial,
  });

  /// Token de la empresa.
  final String legalSessionToken;

  /// `CI` o `P`.
  final String identificationCode;

  /// `V-17855550`.
  final String identificationSerial;

  /// Serializa.
  Map<String, dynamic> toJson() => {
    'legalSessionToken': legalSessionToken,
    'identificationCode': identificationCode,
    'identificationSerial': identificationSerial,
  };
}

/// Respuesta de `join-person`.
@immutable
class JoinPersonResponseDto {
  /// Crea el DTO.
  const JoinPersonResponseDto({
    required this.session,
    required this.companyRif,
    required this.relationType,
  });

  /// Deserializa desde JSON.
  factory JoinPersonResponseDto.fromJson(Map<String, dynamic> json) =>
      JoinPersonResponseDto(
        session: OnboardingSessionDto.fromJson(
          json['session'] as Map<String, dynamic>,
        ),
        companyRif: json['companyRif'] as String,
        relationType: json['relationType'] as String,
      );

  /// Exactamente la respuesta de abrir la sesion del onboarding natural.
  final OnboardingSessionDto session;

  /// RIF crudo de la empresa.
  final String companyRif;

  /// Codigo de `RELACION_R_C`.
  final String relationType;
}

/// Respuesta 200 de `POST /api/onboarding/legal/person-status`.
///
/// Solo se lee `nextStep`: `linked` es cualquier relacion vigente, en la base
/// nueva o en el padron, aprobada o no, y el acceso lo decide la consulta
/// del vinculo despues del login.
@immutable
class CompanyPersonStatusDto {
  /// Crea el DTO.
  const CompanyPersonStatusDto({required this.nextStep});

  /// Deserializa desde JSON. Estricto: sin `nextStep` lanza, y el
  /// repositorio lo vuelve un error de contrato.
  factory CompanyPersonStatusDto.fromJson(Map<String, dynamic> json) =>
      CompanyPersonStatusDto(nextStep: json['nextStep'] as String);

  /// `NEW_PERSON`, `OPEN_PROCESS` o `SIGN_IN`.
  final String nextStep;
}

/// Respuesta 200 de `GET /api/onboarding/legal/company-activation/{rif}`.
@immutable
class CompanyActivationStatusDto {
  /// Crea el DTO.
  const CompanyActivationStatusDto({
    required this.taxpayerId,
    required this.companyActivated,
  });

  /// Deserializa desde JSON. Estricto: un campo que falta o cambia de tipo
  /// lanza, y el repositorio lo vuelve un error de contrato.
  factory CompanyActivationStatusDto.fromJson(Map<String, dynamic> json) =>
      CompanyActivationStatusDto(
        taxpayerId: (json['taxpayerId'] as num).toInt(),
        companyActivated: json['companyActivated'] as bool,
      );

  /// `ID_CONTRIBUYENTE` de la base nueva. La app no lo usa.
  final int taxpayerId;

  /// `ACTIVO_CONTRIBUYENTE = 'S'`.
  final bool companyActivated;
}

/// Respuesta de `activate-company`.
@immutable
class ActivateCompanyResponseDto {
  /// Crea el DTO.
  const ActivateCompanyResponseDto({
    required this.companyRif,
    required this.companyActivated,
    required this.linkedPersons,
  });

  /// Deserializa desde JSON.
  factory ActivateCompanyResponseDto.fromJson(Map<String, dynamic> json) =>
      ActivateCompanyResponseDto(
        companyRif: json['companyRif'] as String,
        companyActivated: json['companyActivated'] as bool,
        linkedPersons: (json['linkedPersons'] as num).toInt(),
      );

  /// RIF crudo.
  final String companyRif;

  /// Siempre `true` en un 200.
  final bool companyActivated;

  /// Personas vinculadas comprobadas.
  final int linkedPersons;
}
