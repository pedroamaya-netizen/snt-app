// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'certificate_enrollment_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El alta del certificado con la revision de cada registro (fe de vida,
/// datos solicitados, revocacion): `GET /api/invoicing/certificate`.
///
/// La pantalla del certificado la invalida despues de cada accion.

@ProviderFor(certificateEnrollment)
final certificateEnrollmentProvider = CertificateEnrollmentProvider._();

/// El alta del certificado con la revision de cada registro (fe de vida,
/// datos solicitados, revocacion): `GET /api/invoicing/certificate`.
///
/// La pantalla del certificado la invalida despues de cada accion.

final class CertificateEnrollmentProvider
    extends
        $FunctionalProvider<
          AsyncValue<CertificateEnrollment>,
          CertificateEnrollment,
          FutureOr<CertificateEnrollment>
        >
    with
        $FutureModifier<CertificateEnrollment>,
        $FutureProvider<CertificateEnrollment> {
  /// El alta del certificado con la revision de cada registro (fe de vida,
  /// datos solicitados, revocacion): `GET /api/invoicing/certificate`.
  ///
  /// La pantalla del certificado la invalida despues de cada accion.
  CertificateEnrollmentProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'certificateEnrollmentProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$certificateEnrollmentHash();

  @$internal
  @override
  $FutureProviderElement<CertificateEnrollment> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CertificateEnrollment> create(Ref ref) {
    return certificateEnrollment(ref);
  }
}

String _$certificateEnrollmentHash() =>
    r'4922cc7b6d50ef2e78e6324a2bb1abbbaff1e255';
