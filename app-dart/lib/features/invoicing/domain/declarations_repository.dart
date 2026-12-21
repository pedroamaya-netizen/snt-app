import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Declaraciones del contribuyente de la sesion (el RIF sale del token).
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)` con el `detail` y el
/// `codigo` del core.
abstract interface class DeclarationsRepository {
  /// Lo que el core dice de la declaracion de IVA del mes [period]
  /// (`AAAAMM`). `null` si el core todavia no publica este servicio: la app
  /// oculta la presentacion.
  Future<Result<VatDeclarationState?>> vat(String period);

  /// Presenta la declaracion de IVA de [period] con el total a pagar
  /// [amountCents] que el contribuyente vio y firmo. Con [substitute] es una
  /// sustitutiva de la vigente. [authorization] es la firma del telefono
  /// sobre `vatDeclarationSigningIntent` o la clave del certificado.
  /// [idempotencyKey] va en `Idempotency-Key`: un reintento con la misma
  /// devuelve la misma declaracion.
  Future<Result<VatDeclaration>> presentVat({
    required String period,
    required int amountCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Lo que el core dice de la forma 35 (retenciones de IVA) de la
  /// [fortnight] del mes [period]. Solo agentes: si no lo es, `Error` con
  /// codigo `NO_ES_AGENTE_RETENCION`. `null` si el core todavia no publica
  /// este servicio.
  Future<Result<WithholdingDeclarationState?>> withholdings(
    String period,
    Fortnight fortnight,
  );

  /// Presenta la forma 35 de la [fortnight] de [period] con los
  /// [voucherCount] comprobantes y lo retenido [withheldCents] que el agente
  /// vio y firmo. Lo demas, como en [presentVat].
  Future<Result<VatDeclaration>> presentWithholdings({
    required String period,
    required Fortnight fortnight,
    required int voucherCount,
    required int withheldCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Lo que el core dice de la forma 99021 (IGTF) de la [fortnight] del mes
  /// [period]: renglones, impuesto y estado. Si la cuenta no percibe IGTF,
  /// `Error` con codigo `NO_PERCIBE_IGTF`. `null` si el core todavia no
  /// publica este servicio.
  Future<Result<IgtfDeclarationState?>> igtf(
    String period,
    Fortnight fortnight,
  );

  /// Lo que el core dice de la declaracion DPP (forma 99019) del mes
  /// [period]. `null` si el core todavia no publica este servicio.
  Future<Result<DppDeclarationState?>> dpp(String period);

  /// El calculo del core del aporte DPP de [period] para [employees]
  /// empleados y, si se dan, [declaredSalariesCents] de sueldos.
  Future<Result<DppCalculation>> calculateDpp({
    required String period,
    required int employees,
    int? declaredSalariesCents,
  });

  /// Presenta la forma 99019 de [period] con los [employees] empleados, los
  /// [declaredSalariesCents] (o `null`) y el impuesto [taxCents] que se
  /// vieron y firmaron. Lo demas, como en [presentVat].
  Future<Result<VatDeclaration>> presentDpp({
    required String period,
    required int employees,
    required int? declaredSalariesCents,
    required int taxCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Las declaraciones de renta (ISLR) que el core ofrece: por ejercicio y
  /// forma. `null` si el core todavia no publica este servicio.
  Future<Result<List<IslrReturnOption>?>> islrReturnOptions();

  /// Inicia (o retoma) la declaracion [form] del ejercicio [year] y devuelve
  /// el borrador con todo calculado por el core.
  Future<Result<IslrReturnDraft>> startIslrReturn({
    required int year,
    required IslrReturnForm form,
  });

  /// Guarda las casillas escritas de [draftId] (`numero → centimos`) y
  /// devuelve el borrador recalculado por el core.
  Future<Result<IslrReturnDraft>> saveIslrReturn({
    required String draftId,
    required Map<String, int> valuesCents,
  });

  /// Presenta el borrador [draftId] con el [totalCents] a pagar que se vio y
  /// firmo. Lo demas, como en [presentVat].
  Future<Result<VatDeclaration>> presentIslrReturn({
    required String draftId,
    required int totalCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Presenta la forma 99021 de la [fortnight] de [period] con las
  /// [operations] operaciones y el impuesto [taxCents] que se vieron y
  /// firmaron. Con [supplement] es una complementaria. Lo demas, como en
  /// [presentVat].
  Future<Result<VatDeclaration>> presentIgtf({
    required String period,
    required Fortnight fortnight,
    required int operations,
    required int taxCents,
    required bool supplement,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });
}
