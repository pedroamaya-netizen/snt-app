import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'certificate_enrollment_provider.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// El alta del certificado con la revision de cada registro (fe de vida,
/// datos solicitados, revocacion): `GET /api/invoicing/certificate`.
///
/// La pantalla del certificado la invalida despues de cada accion.
@Riverpod(retry: _noAutoRetry)
Future<CertificateEnrollment> certificateEnrollment(Ref ref) async {
  requireInvoicingAccount(ref);
  final repository = ref.watch(fiscalDocumentsRepositoryProvider);
  return switch (await repository.certificate()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}
