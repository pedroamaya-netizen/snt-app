// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'certificate_revoker_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La revocacion ante el ente certificador que usa esta build: el SDK de
/// Apacuana en la DEMO (`dev` con `APACUANA_LIVENESS=sdk`); si no,
/// [UnavailableCertificateRevoker].

@ProviderFor(certificateRevoker)
final certificateRevokerProvider = CertificateRevokerProvider._();

/// La revocacion ante el ente certificador que usa esta build: el SDK de
/// Apacuana en la DEMO (`dev` con `APACUANA_LIVENESS=sdk`); si no,
/// [UnavailableCertificateRevoker].

final class CertificateRevokerProvider
    extends
        $FunctionalProvider<
          CertificateRevoker,
          CertificateRevoker,
          CertificateRevoker
        >
    with $Provider<CertificateRevoker> {
  /// La revocacion ante el ente certificador que usa esta build: el SDK de
  /// Apacuana en la DEMO (`dev` con `APACUANA_LIVENESS=sdk`); si no,
  /// [UnavailableCertificateRevoker].
  CertificateRevokerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'certificateRevokerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$certificateRevokerHash();

  @$internal
  @override
  $ProviderElement<CertificateRevoker> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CertificateRevoker create(Ref ref) {
    return certificateRevoker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CertificateRevoker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CertificateRevoker>(value),
    );
  }
}

String _$certificateRevokerHash() =>
    r'f4bd2765169002ed880f065a6719120aa3e1e3bc';
