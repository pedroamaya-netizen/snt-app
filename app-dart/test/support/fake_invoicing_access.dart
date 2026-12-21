import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_repository.dart';

/// El acceso a la facturacion de una persona, para las pruebas.
InvoicingAccess accessOf({
  Set<InvoicingPermission> permissions = const {},
  InvoicingAccessStatus status = InvoicingAccessStatus.active,
  String? roleCode,
  String? representativeName,
}) => InvoicingAccess(
  taxId: 'J000000011',
  companyName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  status: status,
  roleCode: roleCode,
  representativeName: representativeName,
  permissions: permissions,
);

/// Un [InvoicingAccessRepository] que responde lo que se le dice.
class FakeInvoicingAccessRepository implements InvoicingAccessRepository {
  /// Crea el repositorio con el [access] que ve la persona.
  FakeInvoicingAccessRepository(this.access, {this.requestResult});

  /// El acceso que responde `myAccess` (`null`: el core no lo publica).
  InvoicingAccess? access;

  /// Lo que responde `requestAgain`.
  Result<InvoicingAccess>? requestResult;

  /// Cuantas veces se pidio el acceso.
  int reads = 0;

  /// Cuantas veces se volvio a pedir acceso.
  int requests = 0;

  @override
  Future<Result<InvoicingAccess?>> myAccess() async {
    reads++;
    return Success(access);
  }

  @override
  Future<Result<InvoicingAccess>> requestAgain() async {
    requests++;
    return requestResult ??
        const Error(UnknownFailure(message: 'Sin respuesta de prueba.'));
  }
}
