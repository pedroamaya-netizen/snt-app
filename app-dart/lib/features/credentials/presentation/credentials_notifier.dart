import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/credentials_providers.dart';

part 'credentials_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Comprobante de RIF del perfil activo.
@Riverpod(retry: _noAutoRetry)
class TaxIdReceiptNotifier extends _$TaxIdReceiptNotifier {
  /// Carga el comprobante del perfil activo.
  @override
  Future<TaxIdReceipt> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(credentialsRepositoryProvider);

    return switch (await repository.taxIdReceipt(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
