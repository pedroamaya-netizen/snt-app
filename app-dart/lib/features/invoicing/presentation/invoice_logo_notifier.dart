import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/data/invoice_logo_repository_impl.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'invoice_logo_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio del logo del contribuyente.
@Riverpod(keepAlive: true)
InvoiceLogoRepository invoiceLogoRepository(Ref ref) =>
    InvoiceLogoRepositoryImpl(ref.watch(invoicingDioProvider));

/// El logo del contribuyente (Personalizacion, 11/12), guardado en memoria
/// mientras dure la sesion de la cuenta: el core lo sirve con `no-store` y
/// cada PDF lo necesita.
///
/// - Observa la cuenta y la sesion: otra identidad pide el suyo.
/// - Solo lo pide si el modulo dice `tieneLogo`; si el modulo no lo dice o
///   no se pudo leer, lo pide igual y un 404 es «sin logo».
/// - Sin reintento automatico: la pantalla ofrece «Reintentar».
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class InvoiceLogoNotifier extends _$InvoiceLogoNotifier {
  /// Pide el logo, o `null` si no hay.
  @override
  Future<InvoiceLogo?> build() async {
    ref
      ..watch(invoicingAccountProvider)
      ..watch(sessionUsernameProvider);
    final module = await ref.watch(invoicingModuleCacheProvider).read();
    if (module case Success(:final value) when value.hasLogo == false) {
      return null;
    }
    final result = await ref.watch(invoiceLogoRepositoryProvider).logo();
    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Vuelve a pedir el logo («Reintentar»).
  void reload() => ref.invalidateSelf();

  /// Carga o reemplaza el logo con [bytes]. Lo revisa antes de subirlo
  /// ([logoFileProblem]) y, si el core lo acepta, queda como el actual.
  Future<Result<InvoiceLogo>> upload(Uint8List bytes) async {
    final problem = logoFileProblem(bytes);
    if (problem != null) {
      return Error(ValidationFailure(message: problem));
    }
    final result = await ref.read(invoiceLogoRepositoryProvider).upload(bytes);
    if (result case Success(:final value) when ref.mounted) {
      state = AsyncData(value);
      ref.read(invoicingModuleCacheProvider).invalidate();
    }
    return result;
  }

  /// Quita el logo: los documentos vuelven a salir solo con el del SENIAT.
  Future<Result<void>> remove() async {
    final result = await ref.read(invoiceLogoRepositoryProvider).delete();
    if (result is Success<void> && ref.mounted) {
      state = const AsyncData(null);
      ref.read(invoicingModuleCacheProvider).invalidate();
    }
    return result;
  }
}

/// El logo que va en el PDF de [document]: el de la cuenta, solo si el
/// documento es propio (los recibidos salen sin el). Si no se pudo leer, el
/// PDF sale como siempre, sin logo.
Future<Uint8List?> issuerLogoFor(Ref ref, FiscalDocument document) async {
  final account = ref.read(invoicingAccountProvider);
  if (account == null ||
      !isOwnDocumentIssuer(document.issuer.taxId, account.taxId)) {
    return null;
  }
  try {
    return (await ref.read(invoiceLogoProvider.future))?.bytes;
  } on Object {
    return null;
  }
}

/// El PDF que se descarga de un documento, con el logo de la cuenta si es
/// propio ([issuerLogoFor]).
@Riverpod(keepAlive: true)
InvoicePdfBuilder invoicePdfBuilder(Ref ref) =>
    (document) async => buildInvoicePdf(
      document,
      issuerLogo: await issuerLogoFor(ref, document),
    );
