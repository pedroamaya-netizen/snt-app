// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoicing_access_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio del acceso a la facturacion.

@ProviderFor(invoicingAccessRepository)
final invoicingAccessRepositoryProvider = InvoicingAccessRepositoryProvider._();

/// Repositorio del acceso a la facturacion.

final class InvoicingAccessRepositoryProvider
    extends
        $FunctionalProvider<
          InvoicingAccessRepository,
          InvoicingAccessRepository,
          InvoicingAccessRepository
        >
    with $Provider<InvoicingAccessRepository> {
  /// Repositorio del acceso a la facturacion.
  InvoicingAccessRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicingAccessRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingAccessRepositoryHash();

  @$internal
  @override
  $ProviderElement<InvoicingAccessRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoicingAccessRepository create(Ref ref) {
    return invoicingAccessRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoicingAccessRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoicingAccessRepository>(value),
    );
  }
}

String _$invoicingAccessRepositoryHash() =>
    r'b26d1783459033f5286215b0c286dd03aa9d0535';

/// El acceso de la persona a la facturacion de la empresa con la que entro,
/// o `null` si el core no lo publica.
///
/// - Se pide una vez por cuenta (`keepAlive`) y se vuelve a pedir si cambia
///   la cuenta o la sesion (un cambio de empresa no pasa por «sin sesion»).
/// - Sin reintento automatico: un fallo deja la app sin restricciones (ver
///   [invoicingCan]) y el core valida cada accion de todos modos.

@ProviderFor(InvoicingAccessNotifier)
final invoicingAccessProvider = InvoicingAccessNotifierProvider._();

/// El acceso de la persona a la facturacion de la empresa con la que entro,
/// o `null` si el core no lo publica.
///
/// - Se pide una vez por cuenta (`keepAlive`) y se vuelve a pedir si cambia
///   la cuenta o la sesion (un cambio de empresa no pasa por «sin sesion»).
/// - Sin reintento automatico: un fallo deja la app sin restricciones (ver
///   [invoicingCan]) y el core valida cada accion de todos modos.
final class InvoicingAccessNotifierProvider
    extends $AsyncNotifierProvider<InvoicingAccessNotifier, InvoicingAccess?> {
  /// El acceso de la persona a la facturacion de la empresa con la que entro,
  /// o `null` si el core no lo publica.
  ///
  /// - Se pide una vez por cuenta (`keepAlive`) y se vuelve a pedir si cambia
  ///   la cuenta o la sesion (un cambio de empresa no pasa por «sin sesion»).
  /// - Sin reintento automatico: un fallo deja la app sin restricciones (ver
  ///   [invoicingCan]) y el core valida cada accion de todos modos.
  InvoicingAccessNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'invoicingAccessProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingAccessNotifierHash();

  @$internal
  @override
  InvoicingAccessNotifier create() => InvoicingAccessNotifier();
}

String _$invoicingAccessNotifierHash() =>
    r'2e9ee35faeaa94a0d18f7cfc5918c015453d4086';

/// El acceso de la persona a la facturacion de la empresa con la que entro,
/// o `null` si el core no lo publica.
///
/// - Se pide una vez por cuenta (`keepAlive`) y se vuelve a pedir si cambia
///   la cuenta o la sesion (un cambio de empresa no pasa por «sin sesion»).
/// - Sin reintento automatico: un fallo deja la app sin restricciones (ver
///   [invoicingCan]) y el core valida cada accion de todos modos.

abstract class _$InvoicingAccessNotifier
    extends $AsyncNotifier<InvoicingAccess?> {
  FutureOr<InvoicingAccess?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<InvoicingAccess?>, InvoicingAccess?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InvoicingAccess?>, InvoicingAccess?>,
              AsyncValue<InvoicingAccess?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// `true` si la persona puede [permission] en la facturacion de la empresa.
///
/// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
/// Por eso, sin dato (cargando, con error o con un core que no publica el
/// acceso) **no se restringe**: igual que la web, un boton que el core
/// rechazaria se explica con su mensaje; esconder de mas deja a una persona
/// sin poder trabajar por un fallo de red.

@ProviderFor(invoicingCan)
final invoicingCanProvider = InvoicingCanFamily._();

/// `true` si la persona puede [permission] en la facturacion de la empresa.
///
/// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
/// Por eso, sin dato (cargando, con error o con un core que no publica el
/// acceso) **no se restringe**: igual que la web, un boton que el core
/// rechazaria se explica con su mensaje; esconder de mas deja a una persona
/// sin poder trabajar por un fallo de red.

final class InvoicingCanProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `true` si la persona puede [permission] en la facturacion de la empresa.
  ///
  /// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
  /// Por eso, sin dato (cargando, con error o con un core que no publica el
  /// acceso) **no se restringe**: igual que la web, un boton que el core
  /// rechazaria se explica con su mensaje; esconder de mas deja a una persona
  /// sin poder trabajar por un fallo de red.
  InvoicingCanProvider._({
    required InvoicingCanFamily super.from,
    required InvoicingPermission super.argument,
  }) : super(
         retry: null,
         name: r'invoicingCanProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$invoicingCanHash();

  @override
  String toString() {
    return r'invoicingCanProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as InvoicingPermission;
    return invoicingCan(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is InvoicingCanProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$invoicingCanHash() => r'1365bfeeb63e3405962feb8285eb2f470313452f';

/// `true` si la persona puede [permission] en la facturacion de la empresa.
///
/// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
/// Por eso, sin dato (cargando, con error o con un core que no publica el
/// acceso) **no se restringe**: igual que la web, un boton que el core
/// rechazaria se explica con su mensaje; esconder de mas deja a una persona
/// sin poder trabajar por un fallo de red.

final class InvoicingCanFamily extends $Family
    with $FunctionalFamilyOverride<bool, InvoicingPermission> {
  InvoicingCanFamily._()
    : super(
        retry: null,
        name: r'invoicingCanProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `true` si la persona puede [permission] en la facturacion de la empresa.
  ///
  /// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
  /// Por eso, sin dato (cargando, con error o con un core que no publica el
  /// acceso) **no se restringe**: igual que la web, un boton que el core
  /// rechazaria se explica con su mensaje; esconder de mas deja a una persona
  /// sin poder trabajar por un fallo de red.

  InvoicingCanProvider call(InvoicingPermission permission) =>
      InvoicingCanProvider._(argument: permission, from: this);

  @override
  String toString() => r'invoicingCanProvider';
}
