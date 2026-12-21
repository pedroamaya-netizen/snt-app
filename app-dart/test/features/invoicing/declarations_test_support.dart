import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/declarations_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Repositorio de declaraciones que responde lo que se le configure y apunta
/// cada presentacion en [calls].
class FakeDeclarations implements DeclarationsRepository {
  /// Lo que responde la consulta del IVA.
  VatDeclarationState? current;

  /// Lo que responde la consulta de la forma 35.
  WithholdingDeclarationState? currentWithholdings;

  /// Lo que responde la consulta de las opciones de renta.
  List<IslrReturnOption>? islrOptions;

  /// Lo que responde iniciar la renta (la primera se repite).
  final List<Result<IslrReturnDraft>> islrDrafts = [];

  /// Lo que responde guardar la renta, una por llamada.
  final List<Result<IslrReturnDraft>> islrSaves = [];

  /// Lo que responde la consulta del DPP.
  DppDeclarationState? currentDpp;

  /// Lo que responde el calculo del DPP.
  DppCalculation? dppResult;

  /// Lo que responde la consulta del IGTF.
  IgtfDeclarationState? currentIgtf;

  /// Respuestas de las presentaciones, una por llamada y en orden.
  final answers = <Result<VatDeclaration>>[];

  /// Las presentaciones recibidas.
  final calls = <Map<String, Object?>>[];

  @override
  Future<Result<VatDeclarationState?>> vat(String period) async =>
      Success(current);

  @override
  Future<Result<VatDeclaration>> presentVat({
    required String period,
    required int amountCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'period': period,
      'amountCents': amountCents,
      'substitute': substitute,
      'authorization': authorization,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }

  @override
  Future<Result<List<IslrReturnOption>?>> islrReturnOptions() async =>
      Success(islrOptions);

  @override
  Future<Result<IslrReturnDraft>> startIslrReturn({
    required int year,
    required IslrReturnForm form,
  }) async {
    calls.add({'start': true, 'year': year, 'form': form});
    return islrDrafts.first;
  }

  @override
  Future<Result<IslrReturnDraft>> saveIslrReturn({
    required String draftId,
    required Map<String, int> valuesCents,
  }) async {
    calls.add({'save': true, 'draftId': draftId, 'values': valuesCents});
    return islrSaves.removeAt(0);
  }

  @override
  Future<Result<VatDeclaration>> presentIslrReturn({
    required String draftId,
    required int totalCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'present': true,
      'draftId': draftId,
      'totalCents': totalCents,
      'authorization': authorization,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }

  @override
  Future<Result<DppDeclarationState?>> dpp(String period) async =>
      Success(currentDpp);

  @override
  Future<Result<DppCalculation>> calculateDpp({
    required String period,
    required int employees,
    int? declaredSalariesCents,
  }) async {
    calls.add({
      'calc': true,
      'employees': employees,
      'salaries': declaredSalariesCents,
    });
    return Success(dppResult!);
  }

  @override
  Future<Result<VatDeclaration>> presentDpp({
    required String period,
    required int employees,
    required int? declaredSalariesCents,
    required int taxCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'period': period,
      'employees': employees,
      'salaries': declaredSalariesCents,
      'taxCents': taxCents,
      'authorization': authorization,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }

  @override
  Future<Result<IgtfDeclarationState?>> igtf(
    String period,
    Fortnight fortnight,
  ) async => Success(currentIgtf);

  @override
  Future<Result<VatDeclaration>> presentIgtf({
    required String period,
    required Fortnight fortnight,
    required int operations,
    required int taxCents,
    required bool supplement,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'period': period,
      'fortnight': fortnight,
      'operations': operations,
      'taxCents': taxCents,
      'supplement': supplement,
      'authorization': authorization,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }

  @override
  Future<Result<WithholdingDeclarationState?>> withholdings(
    String period,
    Fortnight fortnight,
  ) async => Success(currentWithholdings);

  @override
  Future<Result<VatDeclaration>> presentWithholdings({
    required String period,
    required Fortnight fortnight,
    required int voucherCount,
    required int withheldCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'period': period,
      'fortnight': fortnight,
      'voucherCount': voucherCount,
      'withheldCents': withheldCents,
      'substitute': substitute,
      'authorization': authorization,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }
}
