// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'certificate_request_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de la solicitud del certificado por QR.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).

@ProviderFor(certificateRequestRepository)
final certificateRequestRepositoryProvider =
    CertificateRequestRepositoryProvider._();

/// Repositorio de la solicitud del certificado por QR.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).

final class CertificateRequestRepositoryProvider
    extends
        $FunctionalProvider<
          CertificateRequestRepository,
          CertificateRequestRepository,
          CertificateRequestRepository
        >
    with $Provider<CertificateRequestRepository> {
  /// Repositorio de la solicitud del certificado por QR.
  ///
  /// Usa el cliente compartido del facturador ([invoicingDioProvider]).
  CertificateRequestRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'certificateRequestRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$certificateRequestRepositoryHash();

  @$internal
  @override
  $ProviderElement<CertificateRequestRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CertificateRequestRepository create(Ref ref) {
    return certificateRequestRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CertificateRequestRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CertificateRequestRepository>(value),
    );
  }
}

String _$certificateRequestRepositoryHash() =>
    r'cf7463a5ce08ba085bee32361a08736937169b76';

/// La solicitud que abrio el QR, y el alta del certificado desde la app.
///
/// Es la parte movil del certificado del Figma de facturacion: la web
/// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
/// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
/// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
/// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).

@ProviderFor(CertificateRequestFlow)
final certificateRequestFlowProvider = CertificateRequestFlowFamily._();

/// La solicitud que abrio el QR, y el alta del certificado desde la app.
///
/// Es la parte movil del certificado del Figma de facturacion: la web
/// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
/// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
/// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
/// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).
final class CertificateRequestFlowProvider
    extends
        $AsyncNotifierProvider<CertificateRequestFlow, CertificateAppRequest> {
  /// La solicitud que abrio el QR, y el alta del certificado desde la app.
  ///
  /// Es la parte movil del certificado del Figma de facturacion: la web
  /// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
  /// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
  /// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
  /// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).
  CertificateRequestFlowProvider._({
    required CertificateRequestFlowFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'certificateRequestFlowProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$certificateRequestFlowHash();

  @override
  String toString() {
    return r'certificateRequestFlowProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CertificateRequestFlow create() => CertificateRequestFlow();

  @override
  bool operator ==(Object other) {
    return other is CertificateRequestFlowProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$certificateRequestFlowHash() =>
    r'58bb3b80a9b0d1148ebbdacceab2bb4d83bb7e10';

/// La solicitud que abrio el QR, y el alta del certificado desde la app.
///
/// Es la parte movil del certificado del Figma de facturacion: la web
/// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
/// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
/// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
/// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).

final class CertificateRequestFlowFamily extends $Family
    with
        $ClassFamilyOverride<
          CertificateRequestFlow,
          AsyncValue<CertificateAppRequest>,
          CertificateAppRequest,
          FutureOr<CertificateAppRequest>,
          String
        > {
  CertificateRequestFlowFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'certificateRequestFlowProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La solicitud que abrio el QR, y el alta del certificado desde la app.
  ///
  /// Es la parte movil del certificado del Figma de facturacion: la web
  /// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
  /// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
  /// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
  /// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).

  CertificateRequestFlowProvider call(String requestId) =>
      CertificateRequestFlowProvider._(argument: requestId, from: this);

  @override
  String toString() => r'certificateRequestFlowProvider';
}

/// La solicitud que abrio el QR, y el alta del certificado desde la app.
///
/// Es la parte movil del certificado del Figma de facturacion: la web
/// muestra el QR (nodo 6297:595), la app pide la cedula y la clave
/// (6297:768 y 6297:990, con las reglas de `ReglasPin` del core) y, al
/// enviarlos, la web pasa sola a "en revision" (6297:1226). La fe de vida con
/// la SDK de Apacuana queda fuera por ahora (decision del 18-nov).

abstract class _$CertificateRequestFlow
    extends $AsyncNotifier<CertificateAppRequest> {
  late final _$args = ref.$arg as String;
  String get requestId => _$args;

  FutureOr<CertificateAppRequest> build(String requestId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<CertificateAppRequest>, CertificateAppRequest>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<CertificateAppRequest>,
                CertificateAppRequest
              >,
              AsyncValue<CertificateAppRequest>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
