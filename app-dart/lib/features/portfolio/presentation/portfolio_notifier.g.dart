// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'portfolio_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La Cartelera del perfil activo: por pagar y pagadas.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil recarga la
/// lista. Es lo que se quiere: la v10 prohibe que una obligacion empresarial
/// aparezca en el espacio personal, ni siquiera por un frame.
///
/// Sin `keepAlive`: la respuesta es `no-store`, y la guia pide volver a
/// consultar al abrir la pantalla.

@ProviderFor(BillboardNotifier)
final billboardProvider = BillboardNotifierProvider._();

/// La Cartelera del perfil activo: por pagar y pagadas.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil recarga la
/// lista. Es lo que se quiere: la v10 prohibe que una obligacion empresarial
/// aparezca en el espacio personal, ni siquiera por un frame.
///
/// Sin `keepAlive`: la respuesta es `no-store`, y la guia pide volver a
/// consultar al abrir la pantalla.
final class BillboardNotifierProvider
    extends $AsyncNotifierProvider<BillboardNotifier, TaxBillboard> {
  /// La Cartelera del perfil activo: por pagar y pagadas.
  ///
  /// **Observa `activeProfileProvider`**, asi que cambiar de perfil recarga la
  /// lista. Es lo que se quiere: la v10 prohibe que una obligacion empresarial
  /// aparezca en el espacio personal, ni siquiera por un frame.
  ///
  /// Sin `keepAlive`: la respuesta es `no-store`, y la guia pide volver a
  /// consultar al abrir la pantalla.
  BillboardNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'billboardProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$billboardNotifierHash();

  @$internal
  @override
  BillboardNotifier create() => BillboardNotifier();
}

String _$billboardNotifierHash() => r'2a8dad57e3f1b4336be3825d135e611744978fa3';

/// La Cartelera del perfil activo: por pagar y pagadas.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil recarga la
/// lista. Es lo que se quiere: la v10 prohibe que una obligacion empresarial
/// aparezca en el espacio personal, ni siquiera por un frame.
///
/// Sin `keepAlive`: la respuesta es `no-store`, y la guia pide volver a
/// consultar al abrir la pantalla.

abstract class _$BillboardNotifier extends $AsyncNotifier<TaxBillboard> {
  FutureOr<TaxBillboard> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TaxBillboard>, TaxBillboard>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TaxBillboard>, TaxBillboard>,
              AsyncValue<TaxBillboard>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Calendario del perfil activo: la pestaña Calendario.
///
/// Aparte de [BillboardNotifier] porque son dos fuentes: la Cartelera mira
/// 30 dias para atras y para adelante (`/api/obligaciones/cartelera`) y el
/// Calendario lo que vence de hoy a 12 meses (`/api/obligaciones/calendario`).

@ProviderFor(ObligationScheduleNotifier)
final obligationScheduleProvider = ObligationScheduleNotifierProvider._();

/// Calendario del perfil activo: la pestaña Calendario.
///
/// Aparte de [BillboardNotifier] porque son dos fuentes: la Cartelera mira
/// 30 dias para atras y para adelante (`/api/obligaciones/cartelera`) y el
/// Calendario lo que vence de hoy a 12 meses (`/api/obligaciones/calendario`).
final class ObligationScheduleNotifierProvider
    extends
        $AsyncNotifierProvider<ObligationScheduleNotifier, ObligationSchedule> {
  /// Calendario del perfil activo: la pestaña Calendario.
  ///
  /// Aparte de [BillboardNotifier] porque son dos fuentes: la Cartelera mira
  /// 30 dias para atras y para adelante (`/api/obligaciones/cartelera`) y el
  /// Calendario lo que vence de hoy a 12 meses (`/api/obligaciones/calendario`).
  ObligationScheduleNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'obligationScheduleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$obligationScheduleNotifierHash();

  @$internal
  @override
  ObligationScheduleNotifier create() => ObligationScheduleNotifier();
}

String _$obligationScheduleNotifierHash() =>
    r'583b5dc4605f93452515c3e9f1bb0b33b23a57cb';

/// Calendario del perfil activo: la pestaña Calendario.
///
/// Aparte de [BillboardNotifier] porque son dos fuentes: la Cartelera mira
/// 30 dias para atras y para adelante (`/api/obligaciones/cartelera`) y el
/// Calendario lo que vence de hoy a 12 meses (`/api/obligaciones/calendario`).

abstract class _$ObligationScheduleNotifier
    extends $AsyncNotifier<ObligationSchedule> {
  FutureOr<ObligationSchedule> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ObligationSchedule>, ObligationSchedule>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ObligationSchedule>, ObligationSchedule>,
              AsyncValue<ObligationSchedule>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Cartelera Fiscal del perfil activo.
///
/// Es un provider aparte y no un campo del anterior porque son dos pantallas
/// distintas: quien abre la Cartelera no necesariamente entra a Mi Cartelera
/// Fiscal, y cargar los requerimientos y sus soportes para todo el que mira la
/// lista de obligaciones seria trabajo tirado.

@ProviderFor(TaxPortfolioNotifier)
final taxPortfolioProvider = TaxPortfolioNotifierProvider._();

/// Cartelera Fiscal del perfil activo.
///
/// Es un provider aparte y no un campo del anterior porque son dos pantallas
/// distintas: quien abre la Cartelera no necesariamente entra a Mi Cartelera
/// Fiscal, y cargar los requerimientos y sus soportes para todo el que mira la
/// lista de obligaciones seria trabajo tirado.
final class TaxPortfolioNotifierProvider
    extends $AsyncNotifierProvider<TaxPortfolioNotifier, TaxPortfolio> {
  /// Cartelera Fiscal del perfil activo.
  ///
  /// Es un provider aparte y no un campo del anterior porque son dos pantallas
  /// distintas: quien abre la Cartelera no necesariamente entra a Mi Cartelera
  /// Fiscal, y cargar los requerimientos y sus soportes para todo el que mira la
  /// lista de obligaciones seria trabajo tirado.
  TaxPortfolioNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'taxPortfolioProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxPortfolioNotifierHash();

  @$internal
  @override
  TaxPortfolioNotifier create() => TaxPortfolioNotifier();
}

String _$taxPortfolioNotifierHash() =>
    r'5bf8d13c5b02e855c7bf62855c1f7b1669c9ef95';

/// Cartelera Fiscal del perfil activo.
///
/// Es un provider aparte y no un campo del anterior porque son dos pantallas
/// distintas: quien abre la Cartelera no necesariamente entra a Mi Cartelera
/// Fiscal, y cargar los requerimientos y sus soportes para todo el que mira la
/// lista de obligaciones seria trabajo tirado.

abstract class _$TaxPortfolioNotifier extends $AsyncNotifier<TaxPortfolio> {
  FutureOr<TaxPortfolio> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TaxPortfolio>, TaxPortfolio>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TaxPortfolio>, TaxPortfolio>,
              AsyncValue<TaxPortfolio>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
