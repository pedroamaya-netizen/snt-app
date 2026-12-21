import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

part 'saime_dtos.freezed.dart';
part 'saime_dtos.g.dart';

/// Cuerpo de `POST /api/saime/verifications`.
///
/// Solo estos dos campos son configurables. `biographicData`,
/// `identificationCountryCode` y `referenceCode` existen en el contrato pero el
/// backend los marca de solo lectura: manda siempre `"Basic"`, `"VEN"` y `null`
/// e ignora lo que se le envie.
@freezed
abstract class StartFaceVerificationRequestDto
    with _$StartFaceVerificationRequestDto {
  /// Crea el request.
  const factory StartFaceVerificationRequestDto({
    /// Tipo de documento: `CI` o `P`.
    required String identificationCode,

    /// Documento con el patron `^[A-Z]-\d+$`, por ejemplo `V-13615115`.
    required String identificationSerial,
  }) = _StartFaceVerificationRequestDto;

  /// Deserializa desde JSON.
  factory StartFaceVerificationRequestDto.fromJson(Map<String, dynamic> json) =>
      _$StartFaceVerificationRequestDtoFromJson(json);
}

/// Transaccion de verificacion facial, tal como la devuelve SAIME.
///
/// La devuelven **los dos** endpoints: el que la crea y el que la consulta. En
/// la creacion `status` viene en `PENDING` y `result` en `null`.
///
/// Esta escrito a mano y no con freezed por la misma razon de siempre en este
/// repo: casi todos sus campos son opcionales y el `fromJson` tiene que
/// tolerar que falten, cosa que se lee mejor explicita. Ver la seccion de
/// trampas de CLAUDE.md.
@immutable
class SaimeTransactionDto {
  /// Crea el DTO.
  const SaimeTransactionDto({
    required this.code,
    this.url,
    this.status,
    this.result,
    this.attempts,
    this.biographicData,
  });

  /// Deserializa desde JSON.
  ///
  /// Solo `code` es indispensable: sin el no hay transaccion que usar. El
  /// resto se tolera ausente, porque el contrato ya demostro cambiar —la
  /// documentacion de este mismo servicio no coincidia con lo desplegado— y un
  /// campo nuevo o faltante no deberia tumbar una prueba de vida a medio hacer.
  factory SaimeTransactionDto.fromJson(Map<String, dynamic> json) {
    // En debug permite correlacionar lo que emitio SAIME con la apertura del
    // SDK sin interrumpir el recorrido de la persona.
    debugLog('identity.backend', 'respuesta SAIME cruda: ${jsonEncode(json)}');

    return SaimeTransactionDto(
      code: json['code'] as String,
      url: json['url'] as String?,
      status: json['status'] as String?,
      result: json['result']?.toString(),
      attempts: (json['attempts'] as num?)?.toInt(),
      biographicData: SaimeBiographicDataDto.tryFromJson(
        json['biographicData'],
      ),
    );
  }

  /// Identificador de la transaccion. Es lo que recibe el SDK de BCS.
  final String code;

  /// Direccion web de la experiencia de SAIME.
  ///
  /// La app **no la usa**: la captura la hace el SDK nativo a partir de [code].
  /// Se mapea igual para no perderla si alguna vez hace falta un camino web.
  final String? url;

  /// Estado crudo. Empieza en `PENDING`.
  final String? status;

  /// Detalle del desenlace, cuando SAIME lo informa.
  final String? result;

  /// Intentos consumidos.
  final int? attempts;

  /// Datos biograficos que SAIME informa al cerrar una verificacion.
  ///
  /// `null` si no vinieron o no eran un objeto. Hoy el puente del backend no
  /// los reenvia: ver `docs/backend-api.md`.
  final SaimeBiographicDataDto? biographicData;
}

/// Conversion de [SaimeTransactionDto] al modelo de negocio.
extension SaimeTransactionDtoMapper on SaimeTransactionDto {
  /// Devuelve la entity equivalente.
  FaceVerification toEntity() => FaceVerification(
    code: code,
    status: FaceVerificationStatus.fromName(status),
    result: FaceVerificationResult.fromName(result),
    rawStatus: status ?? '',
    rawResult: result ?? '',
    attempts: attempts ?? 0,
    identity: biographicData?.toEntity(),
  );
}

/// Bloque `biographicData` de una transaccion de SAIME.
///
/// Escrito a mano y tolerante por la misma razon que [SaimeTransactionDto]:
/// un bloque ausente, `"None"` o con un campo de otro tipo no puede tumbar
/// una prueba de vida que ya salio aprobada. Lo que no se entiende queda en
/// `null` y la persona lo completa en "Confirma tus datos".
@immutable
class SaimeBiographicDataDto {
  /// Crea el DTO.
  const SaimeBiographicDataDto({
    this.firstName,
    this.secondName,
    this.firstSurname,
    this.secondSurname,
    this.gender,
    this.birthDate,
    this.civilState,
  });

  /// Lee el bloque, o devuelve `null` si no es un objeto JSON.
  static SaimeBiographicDataDto? tryFromJson(Object? json) {
    if (json is! Map) return null;

    String? text(String key) {
      final value = json[key];
      if (value is! String) return null;
      return _emptyMarkers.contains(value.trim().toLowerCase()) ? null : value;
    }

    return SaimeBiographicDataDto(
      firstName: text('firstName'),
      secondName: text('secondName'),
      firstSurname: text('firstSurname'),
      secondSurname: text('secondSurname'),
      gender: text('gender'),
      birthDate: text('birthDate'),
      civilState: text('civilState'),
    );
  }

  /// Primer nombre.
  final String? firstName;

  /// Segundo nombre.
  final String? secondName;

  /// Primer apellido.
  final String? firstSurname;

  /// Segundo apellido.
  final String? secondSurname;

  /// `Male` o `Female`.
  final String? gender;

  /// Fecha `yyyy-MM-dd`. Puede venir imposible: la documentacion de SAIME
  /// trae `1980-02-30`.
  final String? birthDate;

  /// `Single`, `Married`, `Widowed` o `Divorced`.
  final String? civilState;
}

/// Conversion de [SaimeBiographicDataDto] al modelo de negocio.
extension SaimeBiographicDataDtoMapper on SaimeBiographicDataDto {
  /// Devuelve la identidad, o `null` si SAIME no informo nada utilizable.
  SaimeIdentity? toEntity() {
    final identity = SaimeIdentity(
      givenNames: _joinNames([firstName, secondName]),
      surnames: _joinNames([firstSurname, secondSurname]),
      birthDate: _strictDate(birthDate),
      sex: _sexOf(gender),
      maritalStatusCode: _maritalStatusOf(civilState),
    );
    return identity == const SaimeIdentity() ? null : identity;
  }
}

/// Lo que un proveedor escribe cuando no tiene el dato. Ya se vio `"None"`
/// en el lugar del bloque entero; en un segundo nombre o apellido, que mucha
/// gente no tiene, terminaria en el padron como `PEDRO NONE`.
const _emptyMarkers = {'', 'none', 'null', 'n/a', 'na', '-'};

String? _joinNames(List<String?> parts) {
  final joined = parts
      .map((part) => part?.trim() ?? '')
      .where((part) => part.isNotEmpty)
      .join(' ')
      .toUpperCase();
  return joined.isEmpty ? null : joined;
}

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// `yyyy-MM-dd` que ademas exista. `DateTime.parse('1980-02-30')` devuelve
/// el 1 de marzo sin avisar; aca eso es `null`.
DateTime? _strictDate(String? value) {
  final match = _isoDate.firstMatch(value?.trim() ?? '');
  if (match == null) return null;

  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  final exists = date.year == year && date.month == month && date.day == day;
  return exists ? date : null;
}

/// Mayusculas y solo letras: el proveedor ya demostro cambiar el formato de
/// sus enumerados entre ambientes.
String _key(String? value) =>
    (value ?? '').toUpperCase().replaceAll(RegExp('[^A-Z]'), '');

Sex? _sexOf(String? gender) => switch (_key(gender)) {
  'MALE' || 'MASCULINO' => Sex.male,
  'FEMALE' || 'FEMENINO' => Sex.female,
  _ => null,
};

/// Codigo del catalogo `estados-civiles` (verificado en dev el 2026-10-15).
String? _maritalStatusOf(String? civilState) => switch (_key(civilState)) {
  'SINGLE' || 'SOLTERO' || 'SOLTERA' => '1',
  'MARRIED' || 'CASADO' || 'CASADA' => '2',
  'WIDOWED' || 'VIUDO' || 'VIUDA' => '3',
  'DIVORCED' || 'DIVORCIADO' || 'DIVORCIADA' => '4',
  _ => null,
};
