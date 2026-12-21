import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_home.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

part 'invoicing_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Mensaje cuando el perfil personal no tiene identidad de sesion.
const unknownTaxIdMessage =
    'No pudimos identificar tu RIF. Vuelve a iniciar sesión.';

// Los campos son todos final: la igualdad por valor es segura.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// La cuenta con la que se factura: su RIF (sin guiones) y su nombre.
class InvoicingAccount {
  /// Crea la cuenta.
  const InvoicingAccount({required this.taxId, required this.name});

  /// RIF sin guiones y en mayusculas.
  final String taxId;

  /// Nombre del titular de la sesion; vacio si no se conoce.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is InvoicingAccount && other.taxId == taxId && other.name == name;

  @override
  int get hashCode => Object.hash(taxId, name);
}

/// La cuenta de facturacion del perfil activo, o `null` si el perfil personal
/// no tiene identidad de sesion.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// no pasa por `unauthenticated`. No lanza: Riverpod 3 envuelve lo que lanza
/// un provider al leerlo desde otro; quien la necesita usa
/// [requireInvoicingAccount].
@riverpod
InvoicingAccount? invoicingAccount(Ref ref) {
  final profile = ref.watch(activeProfileProvider);
  final identity = ref.watch(sessionTaxpayerProvider);
  final rawTaxId = switch (profile) {
    PersonalProfile() => identity?.rif,
    CompanyProfileSelection(:final rif) => rif,
  };
  if (rawTaxId == null) return null;
  return InvoicingAccount(
    taxId: rawRif(rawTaxId),
    name: identity?.displayName ?? '',
  );
}

/// La cuenta de facturacion, o `FailureException` con
/// [unknownTaxIdMessage] si no se la puede identificar.
InvoicingAccount requireInvoicingAccount(Ref ref) {
  final account = ref.watch(invoicingAccountProvider);
  if (account == null) {
    throw const FailureException(
      ValidationFailure(message: unknownTaxIdMessage),
    );
  }
  return account;
}

/// El inicio de la facturacion del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// (`signin-switch`) no pasa por `unauthenticated`, asi que sin observar
/// `sessionTaxpayerProvider` se quedaria con los documentos del RIF anterior.
///
/// Carga en paralelo el modulo (de la lectura compartida, ver
/// `InvoicingModuleCache`), los emitidos, los recibidos y el estado de
/// las retenciones. Esta ultima es secundaria: un RIF que no es agente de
/// retencion recibe 422, y cualquier fallo suyo deja el mapa vacio en vez de
/// romper la pantalla.
@Riverpod(retry: _noAutoRetry)
class InvoicingHomeNotifier extends _$InvoicingHomeNotifier {
  /// Carga el inicio del perfil activo.
  @override
  Future<InvoicingHome> build() async {
    final account = requireInvoicingAccount(ref);
    final repository = ref.watch(fiscalDocumentsRepositoryProvider);
    final modules = ref.watch(invoicingModuleCacheProvider);
    final taxId = account.taxId;

    final (module, issued, received, withholding) = await (
      modules.read(),
      repository.documents(direction: DocumentDirection.issued),
      repository.documents(direction: DocumentDirection.received),
      ref.watch(withholdingRepositoryProvider).documentStates(),
    ).wait;

    final issuedAll = _valueOrThrow(issued);
    return InvoicingHome(
      taxId: taxId,
      holderName: account.name,
      module: _valueOrThrow(module),
      issued: [
        for (final d in issuedAll)
          if (d.type != FiscalDocumentType.proforma) d,
      ],
      proformas: [
        for (final d in issuedAll)
          if (d.type == FiscalDocumentType.proforma) d,
      ],
      received: _valueOrThrow(received),
      withholding: switch (withholding) {
        Success(:final value) => {
          for (final state in value) state.documentId: state.status,
        },
        Error() => const <String, WithholdingStatus>{},
      },
    );
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}
