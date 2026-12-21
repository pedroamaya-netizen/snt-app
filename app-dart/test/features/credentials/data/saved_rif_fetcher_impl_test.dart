import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/credentials/data/tax_id_receipt_codec.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/credentials_providers.dart';

class _MockCredentialsRepository extends Mock
    implements CredentialsRepository {}

void main() {
  const receipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.natural,
    holderName: 'MARIANA SALAS',
    taxId: 'V-12345678-3',
    canUpdate: true,
    receiptNumber: '000123',
  );

  test('serializa el comprobante que entrega el repositorio', () async {
    final repo = _MockCredentialsRepository();
    when(
      () => repo.taxIdReceipt(const PersonalProfile()),
    ).thenAnswer((_) async => const Success(receipt));

    final container = ProviderContainer(
      overrides: [credentialsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final fetch = container.read(credentialsSavedRifFetcherProvider);
    final result = await fetch(const PersonalProfile());

    expect(result, isA<Success<Map<String, Object?>>>());
    expect(
      (result as Success<Map<String, Object?>>).value,
      TaxIdReceiptCodec.toJson(receipt),
    );
  });
}
